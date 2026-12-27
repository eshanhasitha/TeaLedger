using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Collections;
using TeaLedger.API.DTOs.Passbook;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;

namespace TeaLedger.API.Services;

public class CollectionService : ICollectionService
{

    private readonly ApplicationDbContext _db;
    private readonly INotificationService _notifications;
    private readonly ILogger<CollectionService> _logger;

    public CollectionService(
        ApplicationDbContext db,
        INotificationService notifications,
        ILogger<CollectionService> logger)
    {
        _db = db;
        _notifications = notifications;
        _logger = logger;
    }


    public async Task<CollectionDto> CreateAsync(
        Guid collectorUserId,
        CreateCollectionDto input,
        CancellationToken ct)
    {
        var collector = await _db.Collectors
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId,
                ct)
            ?? throw new UnauthorizedAccessException(
                "Collector profile not found.");

        var request = await _db.CollectionRequests
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .SingleOrDefaultAsync(
                x => x.Id == input.RequestId &&
                    x.Farmer.CollectorId == collector.Id,
                ct)
            ?? throw new InvalidOperationException(
                "Request was not found for this collector.");

        if (request.Status != CollectionRequestStatus.Accepted)
        {
            throw new InvalidOperationException(
                "Only accepted requests can be collected.");
        }

        if (!request.Farmer.IsActive ||
            !request.Farmer.User.IsActive)
        {
            throw new InvalidOperationException(
                "Farmer account is inactive.");
        }

        var alreadyExists = await _db.Collections
            .AnyAsync(x => x.RequestId == request.Id, ct);

        if (alreadyExists)
        {
            throw new InvalidOperationException(
                "A collection already exists for this request.");
        }

        var now = DateTime.UtcNow;
        var collectedAt = input.CollectedAt?.ToUniversalTime() ?? now;

        var collection = new Collection
        {
            Id = Guid.NewGuid(),
            RequestId = request.Id,
            FarmerId = request.FarmerId,
            CollectorId = collector.Id,

            GrossWeight = 0,
            WaterReduction = 0,
            BagWeight = 0,
            OtherReduction = 0,
            FinalWeight = 0,

            PricePerKg = 0,
            TotalAmount = 0,

            Status = CollectionStatus.Pending,
            CollectedAt = collectedAt,
            CreatedAt = now,
            UpdatedAt = now
        };

        await using var transaction =
            await _db.Database.BeginTransactionAsync(ct);

        _db.Collections.Add(collection);

        request.Status = CollectionRequestStatus.Collected;
        request.RespondedAt = now;

        await _db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);

        // The collection is already committed.
        // A notification failure must not make the API report
        // that collection creation failed.
        try
        {
            await _notifications.NotifyAsync(
                request.Farmer.UserId,
                "Tea collected",
                "Your tea has been collected. " +
                "Weight verification is pending.",
                "Collection",
                collection.Id,
                ct);
        }
        catch (Exception ex)
        {
            _logger.LogError(
                ex,
                "Collection {CollectionId} was created, " +
                "but farmer notification failed.",
                collection.Id);
        }

        return Map(collection, request.Farmer);
    }

    public async Task<IReadOnlyList<CollectionDto>> FarmerHistoryAsync(Guid farmerUserId, DateTime? from, DateTime? to, CancellationToken ct)
    {
        var query = _db.Collections.AsNoTracking().Include(x => x.Farmer).ThenInclude(x => x.User)
            .Where(x => x.Farmer.UserId == farmerUserId);
        if (from.HasValue) query = query.Where(x => x.CollectedAt >= from.Value.ToUniversalTime());
        if (to.HasValue) { var end = to.Value.ToUniversalTime().AddDays(1); query = query.Where(x => x.CollectedAt < end); }
        var collections = await query.OrderByDescending(x => x.CollectedAt).ToListAsync(ct);
        return collections.Select(ToDto).ToList();
    }

    public async Task<CollectionDto?> GetFarmerCollectionAsync(
        Guid collectionId,
        Guid farmerUserId,
        CancellationToken ct)
    {
        var collection = await _db.Collections
            .AsNoTracking()
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .Include(x => x.WeightVerification)
            .Include(x => x.PassbookEntry)
            .SingleOrDefaultAsync(
                x => x.Id == collectionId &&
                    x.Farmer.UserId == farmerUserId,
                ct);

        if (collection is null)
        {
            return null;
        }

        var result = Map(collection, collection.Farmer);

        result.HasWeightVerification =
            collection.WeightVerification is not null;

        result.IsPostedToPassbook =
            collection.PassbookEntry is not null;

        if (collection.CollectorId.HasValue)
        {
            result.CollectorName = await _db.Collectors
                .AsNoTracking()
                .Where(x => x.Id == collection.CollectorId.Value)
                .Select(x => x.User.FullName)
                .SingleOrDefaultAsync(ct);
        }

        return result;
    }

    public async Task<IReadOnlyList<CollectionDto>> PendingVerificationAsync(
        Guid collectorUserId,
        CancellationToken ct)
    {
        var collector = await _db.Collectors
            .AsNoTracking()
            .SingleOrDefaultAsync(x => x.UserId == collectorUserId, ct)
            ?? throw new UnauthorizedAccessException(
                "Collector profile not found.");

        var collections = await _db.Collections
            .AsNoTracking()
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .Where(x => x.CollectorId == collector.Id &&
                        x.Status == CollectionStatus.Pending &&
                        x.WeightVerification == null)
            .OrderBy(x => x.CollectedAt)
            .ToListAsync(ct);

        return collections.Select(ToDto).ToList();
    }

    public async Task<IReadOnlyList<CollectionDto>> AdminListAsync(DateTime? from, DateTime? to, Guid? farmerId, CancellationToken ct)
    {
        var query = _db.Collections.AsNoTracking().Include(x => x.Farmer).ThenInclude(x => x.User).AsQueryable();
        if (from.HasValue) query = query.Where(x => x.CollectedAt >= from.Value.ToUniversalTime());
        if (to.HasValue) { var end = to.Value.ToUniversalTime().AddDays(1); query = query.Where(x => x.CollectedAt < end); }
        if (farmerId.HasValue) query = query.Where(x => x.FarmerId == farmerId.Value);
        var collections = await query.OrderByDescending(x => x.CollectedAt).ToListAsync(ct);
        return collections.Select(ToDto).ToList();
    }

    private static CollectionDto ToDto(Collection x) => new()
    {
        Id = x.Id, FarmerId = x.FarmerId, FarmerName = x.Farmer.User.FullName,
        FarmerCode = x.Farmer.FarmerCode, RequestId = x.RequestId, CollectorId = x.CollectorId,
        GrossWeight = x.GrossWeight, WaterReduction = x.WaterReduction,
        BagWeight = x.BagWeight, OtherReduction = x.OtherReduction, FinalWeight = x.FinalWeight,
        PricePerKg = x.PricePerKg, TotalAmount = x.TotalAmount, Status = x.Status, CollectedAt = x.CollectedAt
    };

    public async Task<IReadOnlyList<PassbookEntryDto>>
        PassbookAsync(
            Guid farmerUserId,
            DateTime? from,
            DateTime? to,
            CancellationToken ct)
    {
        var query = _db.PassbookEntries
            .AsNoTracking()
            .Where(x => x.Farmer.UserId == farmerUserId);

        if (from.HasValue)
        {
            query = query.Where(
                x => x.RecordedAt >= from.Value.ToUniversalTime());
        }

        if (to.HasValue)
        {
            var end = to.Value.ToUniversalTime().AddDays(1);
            query = query.Where(x => x.RecordedAt < end);
        }

        return await query
            .OrderByDescending(x => x.RecordedAt)
            .Select(x => new PassbookEntryDto
            {
                Id = x.Id,
                CollectionId = x.CollectionId,
                GrossWeight = x.GrossWeight,
                TotalReduction = x.TotalReduction,
                FinalWeight = x.FinalWeight,
                PricePerKg = x.Collection.PricePerKg,
                TotalAmount = x.Collection.TotalAmount,
                RecordedAt = x.RecordedAt
            })
            .ToListAsync(ct);
    }

    private static CollectionDto Map(Collection collection, Farmer farmer) => ToDto(collection);
}
