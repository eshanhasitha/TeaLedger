using Microsoft.EntityFrameworkCore;
using System.Data;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Collections;
using TeaLedger.API.DTOs.Passbook;
using TeaLedger.API.Models;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Validation;

namespace TeaLedger.API.Services;

public class WeightVerificationService
{
    private readonly ApplicationDbContext _db;

    private readonly IActivityLogService _activityLog;

    private readonly INotificationService? _notifications;

    private readonly ILogger<WeightVerificationService>? _logger;

    public WeightVerificationService(
        ApplicationDbContext db,
        IActivityLogService activityLog,
        INotificationService? notifications = null,
        ILogger<WeightVerificationService>? logger = null)
    {
        _db = db;
        _activityLog = activityLog;
        _notifications = notifications;
        _logger = logger;
    }

    public static decimal CalculateFinalWeight(
        decimal grossWeight,
        decimal waterReduction,
        decimal bagWeight,
        decimal otherReduction)
    {
        if (grossWeight <= 0)
            throw new ArgumentException(
                "Gross weight must be greater than zero.");

        if (waterReduction < 0 ||
            bagWeight < 0 ||
            otherReduction < 0)
        {
            throw new ArgumentException(
                "Weight reductions cannot be negative.");
        }

        var totalReduction =
            waterReduction + bagWeight + otherReduction;

        if (totalReduction >= grossWeight)
        {
            throw new ArgumentException(
                "Final weight must be greater than zero.");
        }

        var finalWeight = decimal.Round(
            grossWeight - totalReduction,
            3,
            MidpointRounding.AwayFromZero);

        if (finalWeight <= 0m)
        {
            throw new ArgumentException(
                "Final weight must be greater than zero.");
        }

        return finalWeight;
    }

    public async Task<PassbookEntryDto?> VerifyAsync(
        Guid collectorUserId,
        Guid collectionId,
        VerifyWeightDto input,
        CancellationToken ct)
    {
        var collector = await _db.Collectors
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId, ct);

        if (collector == null)
            throw new UnauthorizedAccessException(
                "Collector profile not found.");

        var collection = await _db.Collections
            .Include(x => x.Farmer)
            .SingleOrDefaultAsync(
                x => x.Id == collectionId &&
                     x.CollectorId == collector.Id, ct);

        if (collection == null)
            return null;

        var existingVerification = await _db.WeightVerifications
            .AsNoTracking()
            .SingleOrDefaultAsync(x => x.CollectionId == collectionId, ct);

        if (existingVerification is not null)
        {
            if (existingVerification.GrossWeight != input.GrossWeight ||
                existingVerification.WaterReduction != input.WaterReduction ||
                existingVerification.BagWeight != input.BagWeight ||
                existingVerification.OtherReduction != input.OtherReduction)
            {
                throw new InvalidOperationException(
                    "This collection was already verified with different weights.");
            }

            var existingPassbook = await _db.PassbookEntries
                .AsNoTracking()
                .SingleOrDefaultAsync(x => x.CollectionId == collectionId, ct);

            if (existingPassbook is null)
            {
                throw new InvalidOperationException(
                    "The verified collection has no passbook entry and needs recovery.");
            }

            return new PassbookEntryDto
            {
                Id = existingPassbook.Id,
                CollectionId = existingPassbook.CollectionId,
                GrossWeight = existingPassbook.GrossWeight,
                TotalReduction = existingPassbook.TotalReduction,
                FinalWeight = existingPassbook.FinalWeight,
                PricePerKg = collection.PricePerKg,
                TotalAmount = collection.TotalAmount,
                RecordedAt = existingPassbook.RecordedAt
            };
        }

        if (collection.Status != CollectionStatus.Pending)
            throw new InvalidOperationException(
                "Only pending collections can be verified.");

        FinancialValidation.ValidatePositiveQuantity(
            input.GrossWeight, nameof(input.GrossWeight), 1_000_000m);
        FinancialValidation.ValidateQuantity(
            input.WaterReduction, nameof(input.WaterReduction), 1_000_000m);
        FinancialValidation.ValidateQuantity(
            input.BagWeight, nameof(input.BagWeight), 1_000_000m);
        FinancialValidation.ValidateQuantity(
            input.OtherReduction, nameof(input.OtherReduction), 1_000_000m);

        var finalWeight = CalculateFinalWeight(
            input.GrossWeight,
            input.WaterReduction,
            input.BagWeight,
            input.OtherReduction);

        var totalReduction =
            input.WaterReduction +
            input.BagWeight +
            input.OtherReduction;

        var now = DateTime.UtcNow;

        var collectionYear = collection.CollectedAt.Year;
        var collectionMonth = collection.CollectedAt.Month;

        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                IsolationLevel.Serializable, ct);

        await _db.Database.ExecuteSqlInterpolatedAsync(
            $"SELECT \"Id\" FROM \"Farmers\" WHERE \"Id\" = {collection.FarmerId} FOR UPDATE",
            ct);

        // Reload after acquiring the farmer lock so concurrent verifications
        // and settlement finalization are observed before financial writes.
        await _db.Entry(collection).ReloadAsync(ct);

        var retryVerification = await _db.WeightVerifications
            .AsNoTracking()
            .SingleOrDefaultAsync(x => x.CollectionId == collectionId, ct);
        if (retryVerification is not null)
        {
            if (retryVerification.GrossWeight != input.GrossWeight ||
                retryVerification.WaterReduction != input.WaterReduction ||
                retryVerification.BagWeight != input.BagWeight ||
                retryVerification.OtherReduction != input.OtherReduction)
            {
                throw new InvalidOperationException(
                    "This collection was already verified with different weights.");
            }

            var retryPassbook = await _db.PassbookEntries
                .AsNoTracking()
                .SingleOrDefaultAsync(x => x.CollectionId == collectionId, ct);
            if (retryPassbook is null)
            {
                throw new InvalidOperationException(
                    "The verified collection has no passbook entry and needs recovery.");
            }

            await transaction.CommitAsync(ct);
            return new PassbookEntryDto
            {
                Id = retryPassbook.Id,
                CollectionId = retryPassbook.CollectionId,
                GrossWeight = retryPassbook.GrossWeight,
                TotalReduction = retryPassbook.TotalReduction,
                FinalWeight = retryPassbook.FinalWeight,
                PricePerKg = collection.PricePerKg,
                TotalAmount = collection.TotalAmount,
                RecordedAt = retryPassbook.RecordedAt
            };
        }

        var hasSettlement = await _db.Settlements
            .AnyAsync(x =>
                x.FarmerId == collection.FarmerId &&
                x.Year == collectionYear &&
                x.Month == collectionMonth &&
                x.Status != SettlementStatus.Cancelled,
                ct);
        if (hasSettlement)
        {
            throw new InvalidOperationException(
                "This collection month already has a settlement. Backdated verification is blocked to protect the settlement.");
        }

        var applicablePrice = await _db.TeaPrices
            .Where(x =>
                x.CollectorId == collector.Id &&
                x.Year == collectionYear &&
                x.Month == collectionMonth &&
                x.EffectiveFrom <= collection.CollectedAt)
            .OrderByDescending(x => x.EffectiveFrom)
            .FirstOrDefaultAsync(ct);

        var totalAmount = applicablePrice is null
            ? 0m
            : TeaPriceService.CalculateAmount(
                finalWeight,
                applicablePrice.PricePerKg);

        collection.GrossWeight = input.GrossWeight;
        collection.WaterReduction = input.WaterReduction;
        collection.BagWeight = input.BagWeight;
        collection.OtherReduction = input.OtherReduction;
        collection.FinalWeight = finalWeight;
        collection.Status = CollectionStatus.Collected;
        collection.PricePerKg = applicablePrice?.PricePerKg ?? 0m;
        collection.TotalAmount = totalAmount;
        collection.UpdatedAt = now;

        var verification = new WeightVerification
        {
            Id = Guid.NewGuid(),
            CollectionId = collection.Id,
            VerifiedByCollectorId = collector.Id,
            GrossWeight = input.GrossWeight,
            WaterReduction = input.WaterReduction,
            BagWeight = input.BagWeight,
            OtherReduction = input.OtherReduction,
            FinalWeight = finalWeight,
            VerifiedAt = now
        };

        
        var passbookEntry = new PassbookEntry
        {
            Id = Guid.NewGuid(),
            FarmerId = collection.FarmerId,
            CollectionId = collection.Id,
            GrossWeight = input.GrossWeight,
            TotalReduction = totalReduction,
            FinalWeight = finalWeight,
            RecordedAt = now
        };

        _db.WeightVerifications.Add(verification);
        _db.PassbookEntries.Add(passbookEntry);

        // If the applicable monthly price already exists, create the
        // earning ledger entry in this same transaction.
        // If no price exists, TeaPriceService will create it when a
        // price is subsequently configured.
        if (applicablePrice is not null && totalAmount > 0m)
        {
            var earningEntry = new FinancialLedgerEntry
            {
                Id = Guid.NewGuid(),
                FarmerId = collection.FarmerId,
                CollectionId = collection.Id,
                TransactionType =
                    FinancialTransactionType.CollectionEarning,
                Direction = FinancialDirection.Credit,
                Amount = totalAmount,
                Description = "Verified tea collection earning",
                Reference = collection.Id.ToString(),
                OccurredAt = collection.CollectedAt,
                CreatedAt = now
            };

            _db.FinancialLedgerEntries.Add(earningEntry);
        }

        await _db.SaveChangesAsync(ct);

        await _activityLog.RecordAsync(
            collectorUserId,
            "CollectionWeightVerified",
            nameof(Collection),
            collection.Id,
            $"FinalWeight={finalWeight}; " +
            $"MonthlyPriceAvailable={applicablePrice is not null}; " +
            $"TotalAmount={totalAmount}",
            ct);

        await transaction.CommitAsync(ct);

        try
        {
            if (_notifications is not null)
            {
                var collectionDate = collection.CollectedAt
                    .ToUniversalTime()
                    .AddHours(5.5)
                    .ToString(
                        "dd/MM",
                        System.Globalization.CultureInfo.InvariantCulture);

                var formattedWeight = finalWeight.ToString(
                    "0.###",
                    System.Globalization.CultureInfo.InvariantCulture);

                await _notifications.NotifyAsync(
                    collection.Farmer.UserId,
                    "Collection recorded",
                    $"{collectionDate} · Final weight " +
                    $"{formattedWeight} kg added to your passbook.",
                    "Collection",
                    collection.Id,
                    ct);
            }
        }
        catch (Exception ex)
        {
            _logger?.LogError(
                ex,
                "Collection {CollectionId} was verified, " +
                "but farmer notification failed.",
                collection.Id);
        }

        return new PassbookEntryDto
        {
            Id = passbookEntry.Id,
            CollectionId = passbookEntry.CollectionId,
            GrossWeight = passbookEntry.GrossWeight,
            TotalReduction = passbookEntry.TotalReduction,
            FinalWeight = passbookEntry.FinalWeight,
            PricePerKg = collection.PricePerKg,
            TotalAmount = collection.TotalAmount,
            RecordedAt = passbookEntry.RecordedAt
        };

    }
}
