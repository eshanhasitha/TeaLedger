using System.Data;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Deductions;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using TeaLedger.API.Validation;

namespace TeaLedger.API.Services;

public sealed class DeductionService : IDeductionService
{
    private readonly ApplicationDbContext _db;

    public DeductionService(ApplicationDbContext db)
    {
        _db = db;
    }

    public static decimal CalculateAmount(
        decimal quantity,
        decimal unitPrice)
    {
        if (quantity <= 0)
            throw new ArgumentException(
                "Quantity must be greater than zero.");
        FinancialValidation.ValidateQuantity(
            quantity, nameof(quantity), 100_000_000m);

        if (unitPrice <= 0)
            throw new ArgumentException(
                "Unit price must be greater than zero.");
        FinancialValidation.ValidateAmount(
            unitPrice, nameof(unitPrice), 100_000_000m);

        var amount = decimal.Round(
            quantity * unitPrice,
            2,
            MidpointRounding.AwayFromZero);

        FinancialValidation.ValidatePositiveAmount(
            amount, nameof(amount));

        return amount;
    }

    private static DateTime StartUtc(DateOnly date) =>
        new(date.Year, date.Month, date.Day, 0, 0, 0,
            DateTimeKind.Utc);

    private static DateTime EndExclusiveUtc(DateOnly date) =>
        StartUtc(date.AddDays(1));

    private static void ValidateRange(
        DateOnly? from,
        DateOnly? to)
    {
        if (from.HasValue && to.HasValue && from > to)
            throw new ArgumentException(
                "From date cannot be after To date.");
    }

    private async Task<Guid> GetCollectorIdAsync(
        Guid collectorUserId,
        CancellationToken ct)
    {
        var id = await _db.Collectors
            .Where(x => x.UserId == collectorUserId)
            .Select(x => (Guid?)x.Id)
            .SingleOrDefaultAsync(ct);

        return id ?? throw new UnauthorizedAccessException(
            "Collector profile not found.");
    }

    private static IQueryable<Deduction> BaseQuery(
        ApplicationDbContext db)
    {
        return db.Deductions
            .AsNoTracking()
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User);
    }

    private static IQueryable<Deduction> ApplyFilters(
        IQueryable<Deduction> query,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to)
    {
        if (category.HasValue)
            query = query.Where(x => x.Category == category.Value);

        if (from.HasValue)
        {
            var start = StartUtc(from.Value);
            query = query.Where(x => x.OccurredAt >= start);
        }

        if (to.HasValue)
        {
            var end = EndExclusiveUtc(to.Value);
            query = query.Where(x => x.OccurredAt < end);
        }

        return query;
    }

    private static DeductionDto Map(Deduction x) => new()
    {
        Id = x.Id,
        FarmerId = x.FarmerId,
        FarmerName = x.Farmer.User.FullName,
        FarmerCode = x.Farmer.FarmerCode,
        CollectorId = x.CollectorId,
        Category = x.Category.ToString(),
        Description = x.Description,
        Quantity = x.Quantity,
        Unit = x.Unit,
        UnitPrice = x.UnitPrice,
        Amount = x.Amount,
        OccurredAt = x.OccurredAt,
        Notes = x.Notes,
        CreatedAt = x.CreatedAt
    };

    public async Task<DeductionCreateResult> CreateAsync(
        Guid collectorUserId,
        Guid farmerId,
        CreateDeductionDto input,
        Guid idempotencyKey,
        CancellationToken ct)
    {
        if (!Enum.IsDefined(input.Category))
            throw new ArgumentException(
                "Invalid deduction category.");

        if (string.IsNullOrWhiteSpace(input.Description))
            throw new ArgumentException(
                "Description is required.");

        if (string.IsNullOrWhiteSpace(input.Unit))
            throw new ArgumentException(
                "Unit is required.");

        FinancialValidation.ValidatePositiveQuantity(
            input.Quantity,
            nameof(input.Quantity),
            100_000_000m);
        FinancialValidation.ValidatePositiveAmount(
            input.UnitPrice,
            nameof(input.UnitPrice),
            100_000_000m);

        var amount = CalculateAmount(
            input.Quantity,
            input.UnitPrice);

        var requestTime = DateTime.UtcNow;
        var occurredAt = input.OccurredAt?.ToUniversalTime() ?? requestTime;

        if (occurredAt > requestTime.AddMinutes(5))
            throw new ArgumentException(
                "Deduction date cannot be in the future.");

        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var canonical = JsonSerializer.Serialize(new
        {
            FarmerId = farmerId,
            Category = (int)input.Category,
            Description = input.Description.Trim(),
            input.Quantity,
            Unit = input.Unit.Trim(),
            input.UnitPrice,
            OccurredAt = occurredAt,
            Notes = string.IsNullOrWhiteSpace(input.Notes) ? null : input.Notes.Trim()
        });
        var requestHash = Convert.ToHexString(
            SHA256.HashData(Encoding.UTF8.GetBytes(canonical)));

        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                IsolationLevel.Serializable, ct);

        // Acquire the common serialization lock before reading settlement state.
        await _db.Database.ExecuteSqlInterpolatedAsync(
            $"SELECT \"Id\" FROM \"Farmers\" WHERE \"Id\" = {farmerId} FOR UPDATE", ct);

        var farmer = await _db.Farmers
            .Include(x => x.User)
            .SingleOrDefaultAsync(
                x => x.Id == farmerId &&
                     x.CollectorId == collectorId,
                ct);

        if (farmer is null)
            throw new InvalidOperationException(
                "Farmer is not assigned to this collector.");

        var existing = await _db.Deductions
            .Include(x => x.Farmer).ThenInclude(x => x.User)
            .SingleOrDefaultAsync(x => x.CollectorId == collectorId &&
                x.IdempotencyKey == idempotencyKey, ct);
        if (existing is not null)
        {
            if (!string.Equals(existing.RequestHash, requestHash, StringComparison.Ordinal))
                throw new InvalidOperationException("IDEMPOTENCY_KEY_REUSED: This key was already used with a different request.");
            _db.Entry(existing).State = EntityState.Detached;
            // Controller distinguishes a replay from a newly created record.
            // Set through scoped HttpContext is deliberately avoided in services;
            // the result is identified by existing ID via a response wrapper instead.
            await transaction.CommitAsync(ct);
            return new DeductionCreateResult(Map(existing), true);
        }

        var year = occurredAt.Year;
        var month = occurredAt.Month;
        var lockedSettlement = await _db.Settlements.AnyAsync(x =>
            x.FarmerId == farmerId && x.Year == year && x.Month == month &&
            x.Status == SettlementStatus.Paid, ct);
        if (lockedSettlement)
            throw new InvalidOperationException($"SETTLEMENT_PERIOD_LOCKED:{year}:{month}");

        if (!farmer.IsActive || !farmer.User.IsActive)
            throw new InvalidOperationException(
                "Cannot record a deduction for an inactive farmer.");

        var now = DateTime.UtcNow;

        var deduction = new Deduction
        {
            Id = Guid.NewGuid(),
            FarmerId = farmer.Id,
            CollectorId = collectorId,
            Category = input.Category,
            Description = input.Description.Trim(),
            Quantity = input.Quantity,
            Unit = input.Unit.Trim(),
            UnitPrice = input.UnitPrice,
            Amount = amount,
            OccurredAt = occurredAt,
            CreatedByUserId = collectorUserId,
            IdempotencyKey = idempotencyKey,
            RequestHash = requestHash,
            Notes = string.IsNullOrWhiteSpace(input.Notes)
                ? null
                : input.Notes.Trim(),
            CreatedAt = now
        };

        var ledgerEntry = new FinancialLedgerEntry
        {
            Id = Guid.NewGuid(),
            FarmerId = farmer.Id,
            CollectionId = null,
            DeductionId = deduction.Id,
            TransactionType = FinancialTransactionType.Deduction,
            Direction = FinancialDirection.Debit,
            Amount = amount,
            Description = $"Deduction: {input.Category} - {input.Description.Trim()}",
            Reference = deduction.Id.ToString(),
            OccurredAt = occurredAt,
            CreatedAt = now
        };

        var audit = new ActivityLog
        {
            Id = Guid.NewGuid(),
            ActorUserId = collectorUserId,
            Action = "DeductionCreated",
            EntityType = "Deduction",
            EntityId = deduction.Id,
            Details =
                $"FarmerId={farmer.Id}; " +
                $"CollectorId={collectorId}; " +
                $"Category={input.Category}; " +
                $"Quantity={input.Quantity} {input.Unit}; " +
                $"Amount={amount}",
            OccurredAt = now
        };

        _db.Deductions.Add(deduction);
        _db.FinancialLedgerEntries.Add(ledgerEntry);
        _db.ActivityLogs.Add(audit);

        await _db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);

        deduction.Farmer = farmer;

        return new DeductionCreateResult(Map(deduction), false);
    }

    public async Task<IReadOnlyList<DeductionDto>> GetCollectorAsync(
        Guid collectorUserId,
        Guid? farmerId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct)
    {
        ValidateRange(from, to);

        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var query = BaseQuery(_db)
            .Where(x => x.CollectorId == collectorId);

        if (farmerId.HasValue)
            query = query.Where(x => x.FarmerId == farmerId.Value);

        var rows = await ApplyFilters(
                query, category, from, to)
            .OrderByDescending(x => x.OccurredAt)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<IReadOnlyList<DeductionDto>> GetFarmerAsync(
        Guid farmerUserId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct)
    {
        ValidateRange(from, to);

        var query = BaseQuery(_db)
            .Where(x => x.Farmer.UserId == farmerUserId);

        var rows = await ApplyFilters(
                query, category, from, to)
            .OrderByDescending(x => x.OccurredAt)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<IReadOnlyList<DeductionDto>> GetAdminAsync(
        Guid? farmerId,
        Guid? collectorId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct)
    {
        ValidateRange(from, to);

        var query = BaseQuery(_db);

        if (farmerId.HasValue)
            query = query.Where(x => x.FarmerId == farmerId.Value);

        if (collectorId.HasValue)
            query = query.Where(x => x.CollectorId == collectorId.Value);

        var rows = await ApplyFilters(
                query, category, from, to)
            .OrderByDescending(x => x.OccurredAt)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<DeductionSummaryDto> GetAdminSummaryAsync(
        DateOnly from,
        DateOnly to,
        CancellationToken ct)
    {
        if (from > to)
            throw new ArgumentException(
                "From date cannot be after To date.");

        var start = StartUtc(from);
        var end = EndExclusiveUtc(to);

        var rows = await _db.Deductions
            .AsNoTracking()
            .Where(x =>
                x.OccurredAt >= start &&
                x.OccurredAt < end)
            .GroupBy(x => x.Category)
            .Select(g => new DeductionCategorySummaryDto
            {
                Category = g.Key.ToString(),
                Count = g.Count(),
                TotalAmount = g.Sum(x => x.Amount)
            })
            .ToListAsync(ct);

        return new DeductionSummaryDto
        {
            From = start,
            To = end.AddTicks(-1),
            DeductionCount = rows.Sum(x => x.Count),
            TotalAmount = rows.Sum(x => x.TotalAmount),
            Categories = rows.OrderBy(x => x.Category).ToList()
        };
    }
}
