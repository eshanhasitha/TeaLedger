using TeaLedger.API.DTOs.Deductions;
using TeaLedger.API.Models;

namespace TeaLedger.API.Interfaces;

public sealed record DeductionCreateResult(DeductionDto Deduction, bool IsReplay);

public interface IDeductionService
{
    Task<DeductionCreateResult> CreateAsync(
        Guid collectorUserId,
        Guid farmerId,
        CreateDeductionDto input,
        Guid idempotencyKey,
        CancellationToken ct);

    Task<IReadOnlyList<DeductionDto>> GetCollectorAsync(
        Guid collectorUserId,
        Guid? farmerId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct);

    Task<IReadOnlyList<DeductionDto>> GetFarmerAsync(
        Guid farmerUserId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct);

    Task<IReadOnlyList<DeductionDto>> GetAdminAsync(
        Guid? farmerId,
        Guid? collectorId,
        DeductionCategory? category,
        DateOnly? from,
        DateOnly? to,
        CancellationToken ct);

    Task<DeductionSummaryDto> GetAdminSummaryAsync(
        DateOnly from,
        DateOnly to,
        CancellationToken ct);
}
