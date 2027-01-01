
using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Collections;
using TeaLedger.API.DTOs.Sync;
using TeaLedger.API.Models;

namespace TeaLedger.API.Services;

public class OfflineCollectionSyncService
{
    private readonly ApplicationDbContext _db;
    private readonly ILogger<OfflineCollectionSyncService> _logger;
    private readonly WeightVerificationService _weightVerification;

    public OfflineCollectionSyncService(
        ApplicationDbContext db,
        ILogger<OfflineCollectionSyncService> logger,
        WeightVerificationService weightVerification)
    {
        _db = db;
        _logger = logger;
        _weightVerification = weightVerification;
    }

    public async Task<SyncCollectionsResponse> SyncAsync(
        Guid collectorUserId,
        SyncCollectionsRequest input,
        CancellationToken ct)
    {
        var collector = await _db.Collectors
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId,
                ct);

        if (collector is null)
        {
            throw new UnauthorizedAccessException(
                "Collector profile not found.");
        }

        var response = new SyncCollectionsResponse
        {
            Total = input.Collections.Count
        };

        // Prevent duplicate operation IDs inside the same batch.
        var duplicateIds = input.Collections
            .GroupBy(x => x.ClientOperationId)
            .Where(x => x.Count() > 1)
            .Select(x => x.Key)
            .ToHashSet();

        foreach (var item in input.Collections)
        {
            ct.ThrowIfCancellationRequested();

            if (item.ClientOperationId == Guid.Empty ||
                item.RequestId == Guid.Empty)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    "Operation ID and request ID are required.");

                continue;
            }

            if (duplicateIds.Contains(item.ClientOperationId))
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    "Duplicate operation ID in this batch.");

                continue;
            }

            if (item.CollectedAt == default ||
                item.CollectedAt > DateTime.UtcNow.AddMinutes(10))
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    "Invalid collection date.");

                continue;
            }

            var collectedAt = NormalizeCollectedAt(item.CollectedAt);

            var existingOperation = await _db.OfflineCollectionSyncs
                .AsNoTracking()
                .SingleOrDefaultAsync(
                    x => x.CollectorUserId == collectorUserId &&
                         x.ClientOperationId == item.ClientOperationId,
                    ct);

            if (existingOperation is not null)
            {
                if (existingOperation.RequestId != item.RequestId)
                {
                    AddResult(
                        response,
                        item,
                        OfflineSyncStatus.Conflict,
                        existingOperation.CollectionId,
                        "This operation ID was already used for another request.");

                    continue;
                }

                var payloadMismatch =
                    existingOperation.ClientCollectedAt != collectedAt ||
                    (existingOperation.PayloadCaptured &&
                     (existingOperation.GrossWeight != item.GrossWeight ||
                      existingOperation.WaterReduction != item.WaterReduction ||
                      existingOperation.BagWeight != item.BagWeight ||
                      existingOperation.OtherReduction != item.OtherReduction));

                if (payloadMismatch)
                {
                    AddResult(
                        response,
                        item,
                        OfflineSyncStatus.Conflict,
                        existingOperation.CollectionId,
                        "This operation ID was already used with different collection date or measurements.");

                    continue;
                }

                if (!existingOperation.PayloadCaptured)
                {
                    if (existingOperation.CollectionId.HasValue)
                    {
                        var legacyVerification = await _db.WeightVerifications
                            .AsNoTracking()
                            .SingleOrDefaultAsync(
                                x => x.CollectionId == existingOperation.CollectionId.Value,
                                ct);
                        if (legacyVerification is not null &&
                            (legacyVerification.GrossWeight != item.GrossWeight ||
                             legacyVerification.WaterReduction != item.WaterReduction ||
                             legacyVerification.BagWeight != item.BagWeight ||
                             legacyVerification.OtherReduction != item.OtherReduction))
                        {
                            AddResult(
                                response,
                                item,
                                OfflineSyncStatus.Conflict,
                                existingOperation.CollectionId,
                                "This collection was already verified with different weights.");
                            continue;
                        }
                    }

                    var legacyRecord = await _db.OfflineCollectionSyncs
                        .SingleAsync(x => x.Id == existingOperation.Id, ct);
                    legacyRecord.GrossWeight = item.GrossWeight;
                    legacyRecord.WaterReduction = item.WaterReduction;
                    legacyRecord.BagWeight = item.BagWeight;
                    legacyRecord.OtherReduction = item.OtherReduction;
                    legacyRecord.PayloadCaptured = true;
                    await _db.SaveChangesAsync(ct);
                }

                if (existingOperation.Status == OfflineSyncStatus.Synced &&
                    existingOperation.CollectionId.HasValue)
                {
                    await CompleteVerificationAsync(
                        collectorUserId,
                        response,
                        item,
                        existingOperation.CollectionId.Value,
                        ct,
                        previouslySynced: true);
                }
                else
                {
                    AddResult(
                        response,
                        item,
                        existingOperation.Status,
                        existingOperation.CollectionId,
                        existingOperation.ErrorMessage,
                        previouslySynced:
                            existingOperation.Status == OfflineSyncStatus.Synced);
                }

                continue;
            }

            try
            {
                _ = WeightVerificationService.CalculateFinalWeight(
                    item.GrossWeight,
                    item.WaterReduction,
                    item.BagWeight,
                    item.OtherReduction);
            }
            catch (ArgumentException ex)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    ex.Message);
                continue;
            }

            var request = await _db.CollectionRequests
                .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
                .SingleOrDefaultAsync(
                    x => x.Id == item.RequestId &&
                         x.Farmer.CollectorId == collector.Id,
                    ct);

            if (request is null)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    "Request not found or not assigned to this collector.");

                continue;
            }

            if (!request.Farmer.IsActive ||
                !request.Farmer.User.IsActive)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Rejected,
                    null,
                    "Farmer account is inactive.");

                continue;
            }

            if (request.Status != CollectionRequestStatus.Accepted)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Conflict,
                    null,
                    $"Request is currently {request.Status}; only Accepted requests can be synced.");

                continue;
            }

            var monthAlreadySettled = await _db.Settlements
                .AnyAsync(x =>
                    x.FarmerId == request.FarmerId &&
                    x.Year == collectedAt.Year &&
                    x.Month == collectedAt.Month &&
                    x.Status != SettlementStatus.Cancelled,
                    ct);
            if (monthAlreadySettled)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Conflict,
                    null,
                    "This collection month already has a settlement. Backdated collection sync is blocked.");
                continue;
            }

            var collectionAlreadyExists = await _db.Collections
                .AnyAsync(
                    x => x.RequestId == request.Id,
                    ct);

            if (collectionAlreadyExists)
            {
                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Conflict,
                    null,
                    "A collection already exists for this request.");

                continue;
            }

            var now = DateTime.UtcNow;

            var collection = new Collection
            {
                Id = Guid.NewGuid(),
                RequestId = request.Id,
                FarmerId = request.FarmerId,
                CollectorId = collector.Id,

                // Weight verification is handled by the existing workflow.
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

            var syncRecord = new OfflineCollectionSync
            {
                Id = Guid.NewGuid(),
                ClientOperationId = item.ClientOperationId,
                CollectorUserId = collectorUserId,
                RequestId = request.Id,
                CollectionId = collection.Id,
                Status = OfflineSyncStatus.Synced,
                ClientCollectedAt = collectedAt,
                GrossWeight = item.GrossWeight,
                WaterReduction = item.WaterReduction,
                BagWeight = item.BagWeight,
                OtherReduction = item.OtherReduction,
                PayloadCaptured = true,
                ReceivedAt = now,
                SyncedAt = now
            };

            request.Status = CollectionRequestStatus.Collected;
            request.RespondedAt = now;

            _db.Collections.Add(collection);
            _db.OfflineCollectionSyncs.Add(syncRecord);

            try
            {
                // EF Core wraps this SaveChanges in a database transaction
                // for relational providers. Both records are committed together.
                await _db.SaveChangesAsync(ct);
            }
            catch (DbUpdateException ex)
            {
                _logger.LogWarning(
                    ex,
                    "Offline collection sync failed for operation {OperationId}",
                    item.ClientOperationId);

                // Clear pending tracked changes before processing the next item.
                _db.ChangeTracker.Clear();

                var concurrentlyProcessed = await _db.OfflineCollectionSyncs
                    .AsNoTracking()
                    .SingleOrDefaultAsync(
                        x => x.CollectorUserId == collectorUserId &&
                             x.ClientOperationId == item.ClientOperationId,
                        ct);

                if (concurrentlyProcessed is not null &&
                    concurrentlyProcessed.RequestId == item.RequestId &&
                    concurrentlyProcessed.ClientCollectedAt == collectedAt &&
                    (!concurrentlyProcessed.PayloadCaptured ||
                     (concurrentlyProcessed.GrossWeight == item.GrossWeight &&
                      concurrentlyProcessed.WaterReduction == item.WaterReduction &&
                      concurrentlyProcessed.BagWeight == item.BagWeight &&
                      concurrentlyProcessed.OtherReduction == item.OtherReduction)))
                {
                    if (concurrentlyProcessed.Status == OfflineSyncStatus.Synced &&
                        concurrentlyProcessed.CollectionId.HasValue)
                    {
                        await CompleteVerificationAsync(
                            collectorUserId,
                            response,
                            item,
                            concurrentlyProcessed.CollectionId.Value,
                            ct,
                            previouslySynced: true);
                    }
                    else
                    {
                        AddResult(
                            response,
                            item,
                            concurrentlyProcessed.Status,
                            concurrentlyProcessed.CollectionId,
                            concurrentlyProcessed.ErrorMessage);
                    }

                    continue;
                }

                AddResult(
                    response,
                    item,
                    OfflineSyncStatus.Conflict,
                    null,
                    "The operation could not be saved because the request may have been processed concurrently.");

                continue;
            }

            await CompleteVerificationAsync(
                collectorUserId,
                response,
                item,
                collection.Id,
                ct,
                previouslySynced: false);
        }

        return response;
    }

    private static DateTime NormalizeCollectedAt(DateTime collectedAt)
    {
        return collectedAt.Kind switch
        {
            DateTimeKind.Utc => collectedAt,
            DateTimeKind.Local => collectedAt.ToUniversalTime(),
            _ => DateTime.SpecifyKind(collectedAt, DateTimeKind.Utc)
        };
    }

    private async Task CompleteVerificationAsync(
        Guid collectorUserId,
        SyncCollectionsResponse response,
        OfflineCollectionSyncDto item,
        Guid collectionId,
        CancellationToken ct,
        bool previouslySynced)
    {
        try
        {
            var passbookEntry = await _weightVerification.VerifyAsync(
                collectorUserId,
                collectionId,
                new VerifyWeightDto
                {
                    GrossWeight = item.GrossWeight,
                    WaterReduction = item.WaterReduction,
                    BagWeight = item.BagWeight,
                    OtherReduction = item.OtherReduction
                },
                ct);

            if (passbookEntry is null)
            {
                AddResult(response, item, OfflineSyncStatus.Conflict,
                    collectionId, "Collection could not be found for verification.");
                return;
            }

            AddResult(response, item, OfflineSyncStatus.Synced,
                collectionId, "Collection and weight verification synchronized.",
                previouslySynced);
        }
        catch (ArgumentException ex)
        {
            AddResult(response, item, OfflineSyncStatus.Rejected,
                collectionId, ex.Message);
        }
        catch (InvalidOperationException ex)
        {
            AddResult(response, item, OfflineSyncStatus.Conflict,
                collectionId, ex.Message);
        }
    }

    private static void AddResult(
        SyncCollectionsResponse response,
        OfflineCollectionSyncDto item,
        OfflineSyncStatus status,
        Guid? collectionId,
        string? message,
        bool previouslySynced = false)
    {
        response.Results.Add(new OfflineCollectionSyncResultDto
        {
            ClientOperationId = item.ClientOperationId,
            RequestId = item.RequestId,
            CollectionId = collectionId,
            Status = status.ToString(),
            Message = message,
            WasPreviouslySynced = previouslySynced
        });

        switch (status)
        {
            case OfflineSyncStatus.Synced:
                response.Synced++;
                break;

            case OfflineSyncStatus.Conflict:
                response.Conflicts++;
                break;

            case OfflineSyncStatus.Rejected:
                response.Rejected++;
                break;
        }
    }
}
