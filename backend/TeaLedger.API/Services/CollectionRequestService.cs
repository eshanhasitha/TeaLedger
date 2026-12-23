using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.CollectionRequests;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;

namespace TeaLedger.API.Services;

public class CollectionRequestService
{
    private readonly ApplicationDbContext _db;
    private readonly INotificationService _notifications;

    public CollectionRequestService(
        ApplicationDbContext db,
        INotificationService notifications)
    {
        _db = db;
        _notifications = notifications;
    }

    
    public async Task<CollectionRequestDto> CreateAsync(
        Guid farmerUserId,
        CreateCollectionRequestDto input,
        CancellationToken ct)
    {
        if (input.EstimatedQuantityKg < 0.01m ||
            input.EstimatedQuantityKg > 10000)
        {
            throw new ArgumentException(
                "Estimated quantity must be between " +
                "0.01 and 10,000 kg.");
        }

        if (input.NumberOfBags.HasValue &&
            (input.NumberOfBags.Value < 1 ||
            input.NumberOfBags.Value > 1000))
        {
            throw new ArgumentException(
                "Number of bags must be between 1 and 1000.");
        }

        var farmer = await _db.Farmers
            .Include(x => x.User)
            .Include(x => x.Collector)
                .ThenInclude(x => x!.User)
            .SingleOrDefaultAsync(
                x => x.UserId == farmerUserId,
                ct);

        if (farmer == null ||
            !farmer.IsActive ||
            !farmer.User.IsActive)
        {
            throw new InvalidOperationException(
                "Active farmer profile was not found.");
        }

        if (farmer.CollectorId == null ||
            farmer.Collector == null ||
            !farmer.Collector.User.IsActive)
        {
            throw new InvalidOperationException(
                "No active collector is assigned to this farmer.");
        }

        var hasActiveRequest = await _db.CollectionRequests
            .AnyAsync(x =>
                x.FarmerId == farmer.Id &&
                (x.Status == CollectionRequestStatus.Pending ||
                x.Status == CollectionRequestStatus.Accepted),
                ct);

        if (hasActiveRequest)
        {
            throw new InvalidOperationException(
                "An active tea-ready request already exists.");
        }

        var request = new CollectionRequest
        {
            Id = Guid.NewGuid(),
            FarmerId = farmer.Id,

            EstimatedQuantityKg =
                input.EstimatedQuantityKg,

            NumberOfBags = input.NumberOfBags,

            Status = CollectionRequestStatus.Pending,

            RequestedAt = DateTime.UtcNow
        };

        _db.CollectionRequests.Add(request);

        await _db.SaveChangesAsync(ct);

        var bagDescription = request.NumberOfBags.HasValue
            ? $" in {request.NumberOfBags.Value} bags"
            : string.Empty;

        await _notifications.NotifyAsync(
            farmer.Collector.UserId,

            "New tea-ready request",

            $"{farmer.User.FullName} reported " +
            $"{request.EstimatedQuantityKg} kg of tea leaves" +
            $"{bagDescription} ready for collection.",

            "CollectionRequest",

            request.Id,

            ct);

        return Map(request, farmer);
    }

    
    public async Task<IReadOnlyList<CollectionRequestDto>>
        GetFarmerRequestsAsync(
            Guid farmerUserId,
            CancellationToken ct)
    {
        return await _db.CollectionRequests
            .AsNoTracking()
            .Where(x => x.Farmer.UserId == farmerUserId)
            .OrderByDescending(x => x.RequestedAt)
            .ThenByDescending(x => x.Id)
            .Select(x => new CollectionRequestDto
            {
                Id = x.Id,

                FarmerId = x.FarmerId,

                FarmerName = x.Farmer.User.FullName,

                FarmerCode = x.Farmer.FarmerCode,
                EstimatedQuantityKg = x.EstimatedQuantityKg,
                NumberOfBags = x.NumberOfBags,

                Status = x.Status,

                RequestedAt = x.RequestedAt,

                RespondedAt = x.RespondedAt,

                CollectorNote = x.CollectorNote,

                AcceptedByCollectorId =
                    x.AcceptedByCollectorId,

                AcceptedByCollectorName =
                    x.AcceptedByCollectorName,

                AcceptedAt = x.AcceptedAt ??
                    (x.Status == CollectionRequestStatus.Accepted
                        ? x.RespondedAt
                        : null),

                CollectionId =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                    x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.Id
                        : (Guid?)null,

                CollectedAt =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                    x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.CollectedAt
                        : (DateTime?)null,

                FinalWeightKg =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                    x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.FinalWeight
                        : (decimal?)null
            })
            .ToListAsync(ct);
    }


    public async Task<IReadOnlyList<CollectionRequestDto>>
    GetCollectorRequestsAsync(
        Guid collectorUserId,
        CollectionRequestStatus? status,
        CancellationToken ct,
        bool todayOnly = false)
    {
        var collector = await _db.Collectors
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId,
                ct);

        if (collector == null)
        {
            throw new UnauthorizedAccessException(
                "Collector profile not found.");
        }

        // Sri Lanka Standard Time: UTC +05:30.
        var offset = TimeSpan.FromMinutes(330);

        var sriLankaToday = DateTime.UtcNow
            .Add(offset)
            .Date;

        var startUtc = DateTime.SpecifyKind(
            sriLankaToday.Subtract(offset),
            DateTimeKind.Utc);

        var endUtc = startUtc.AddDays(1);

        var query = _db.CollectionRequests
            .AsNoTracking()
            .Where(x =>
                x.Farmer.CollectorId == collector.Id);

        if (status.HasValue)
        {
            query = query.Where(
                x => x.Status == status.Value);
        }

        if (todayOnly)
        {
            query = query.Where(x =>

                // Include unfinished requests.
                (
                    (x.Status == CollectionRequestStatus.Pending ||
                    x.Status == CollectionRequestStatus.Accepted) &&
                    x.RequestedAt < endUtc
                )

                ||

                // Collections completed today.
                (
                    x.Status == CollectionRequestStatus.Collected &&
                    x.Collection != null &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                    x.Collection.Status == CollectionStatus.Synced) &&
                    x.Collection.CollectedAt >= startUtc &&
                    x.Collection.CollectedAt < endUtc
                )

                ||

                // Unsuccessful collection attempts today.
                (
                    x.Status == CollectionRequestStatus.NotCollected &&
                    x.RespondedAt >= startUtc &&
                    x.RespondedAt < endUtc
                )
            );
        }

        return await query
            .OrderBy(x => x.RequestedAt)
            .ThenBy(x => x.Id)
            .Select(x => new CollectionRequestDto
            {
                Id = x.Id,

                FarmerId = x.FarmerId,

                FarmerName = x.Farmer.User.FullName,

                FarmerCode = x.Farmer.FarmerCode,
                EstimatedQuantityKg = x.EstimatedQuantityKg,
                NumberOfBags = x.NumberOfBags,
                Status = x.Status,

                RequestedAt = x.RequestedAt,

                RespondedAt = x.RespondedAt,

                CollectorNote = x.CollectorNote,

                AcceptedByCollectorId = x.AcceptedByCollectorId,

                AcceptedByCollectorName = x.AcceptedByCollectorName,

                AcceptedAt = x.AcceptedAt ??
                    (x.Status == CollectionRequestStatus.Accepted
                        ? x.RespondedAt
                        : null),

                CollectionId =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                     x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.Id
                        : (Guid?)null,

                CollectedAt =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                     x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.CollectedAt
                        : (DateTime?)null,

                FinalWeightKg =
                    x.Collection != null &&
                    x.Status == CollectionRequestStatus.Collected &&
                    (x.Collection.Status == CollectionStatus.Collected ||
                     x.Collection.Status == CollectionStatus.Synced)
                        ? x.Collection.FinalWeight
                        : (decimal?)null

            })
            .ToListAsync(ct);
}

    
    public async Task<CollectionRequestDto?> DecideAsync(
        Guid collectorUserId,
        Guid requestId,
        DecideCollectionRequestDto input,
        CancellationToken ct)
    {
        var collector = await _db.Collectors
            .Include(x => x.User)
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId,
                ct);

        if (collector == null ||
            !collector.User.IsActive)
        {
            throw new UnauthorizedAccessException(
                "Active collector profile not found.");
        }

        var request = await _db.CollectionRequests
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .SingleOrDefaultAsync(
                x => x.Id == requestId &&
                    x.Farmer.CollectorId == collector.Id,
                ct);

        if (request == null)
            return null;

        if (request.Status != CollectionRequestStatus.Pending)
        {
            throw new InvalidOperationException(
                "Only pending requests can be decided.");
        }

        var newStatus =
            input.Decision.Trim().ToLowerInvariant() switch
            {
                "accept" =>
                    CollectionRequestStatus.Accepted,

                "reject" =>
                    CollectionRequestStatus.Rejected,

                "not-collected" =>
                    CollectionRequestStatus.NotCollected,

                _ => throw new ArgumentException(
                    "Decision must be accept, reject, " +
                    "or not-collected.")
            };

        var now = DateTime.UtcNow;

        request.Status = newStatus;

        request.CollectorNote = input.Note?.Trim();

        request.RespondedAt = now;

        if (newStatus == CollectionRequestStatus.Accepted)
        {
            request.AcceptedByCollectorId = collector.Id;

            request.AcceptedByCollectorName =
                collector.User.FullName;

            request.AcceptedAt = now;
        }

        await _db.SaveChangesAsync(ct);

        await _notifications.NotifyAsync(
            request.Farmer.UserId,

            "Tea collection request updated",

            $"Your request was " +
            $"{request.Status.ToString().ToLowerInvariant()}.",

            "CollectionRequest",

            request.Id,

            ct);

        return Map(request, request.Farmer);
    }


    public async Task<IReadOnlyList<CollectionRequestDto>>
        GetAllForAdminAsync(
            CollectionRequestStatus? status,
            CancellationToken ct)
    {
        var query = _db.CollectionRequests
            .AsNoTracking()
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .AsQueryable();

        if (status.HasValue)
            query = query.Where(x => x.Status == status.Value);

        return await query
            .OrderByDescending(x => x.RequestedAt)
            .Select(x => new CollectionRequestDto
            {
                Id = x.Id,
                FarmerId = x.FarmerId,
                FarmerName = x.Farmer.User.FullName,
                FarmerCode = x.Farmer.FarmerCode,
                EstimatedQuantityKg = x.EstimatedQuantityKg,
                NumberOfBags = x.NumberOfBags,
                Status = x.Status,
                RequestedAt = x.RequestedAt,
                RespondedAt = x.RespondedAt,
                CollectorNote = x.CollectorNote
            })
            .ToListAsync(ct);
    }

    
    
    private static CollectionRequestDto Map(
        CollectionRequest request,
        Farmer farmer)
    {
        var collection = request.Collection;

        var isCompleted =
            request.Status == CollectionRequestStatus.Collected &&
            collection != null &&
            (collection.Status == CollectionStatus.Collected ||
            collection.Status == CollectionStatus.Synced);

        return new CollectionRequestDto
        {
            Id = request.Id,

            FarmerId = farmer.Id,

            FarmerName = farmer.User.FullName,

            FarmerCode = farmer.FarmerCode,

            EstimatedQuantityKg =
                request.EstimatedQuantityKg,

            NumberOfBags = request.NumberOfBags,

            Status = request.Status,

            RequestedAt = request.RequestedAt,

            RespondedAt = request.RespondedAt,

            CollectorNote = request.CollectorNote,

            AcceptedByCollectorId =
                request.AcceptedByCollectorId,

            AcceptedByCollectorName =
                request.AcceptedByCollectorName,

            AcceptedAt = request.AcceptedAt,

            CollectionId =
                isCompleted ? collection!.Id : null,

            CollectedAt =
                isCompleted ? collection!.CollectedAt : null,

            FinalWeightKg =
                isCompleted ? collection!.FinalWeight : null
        };
    }

}
