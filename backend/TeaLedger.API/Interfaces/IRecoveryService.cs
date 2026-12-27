using TeaLedger.API.DTOs.Recovery;

namespace TeaLedger.API.Interfaces;

public enum RecoveryResetResult
{
    Success,
    InvalidCredentials,
    InvalidPassword,
    RateLimited
}

public interface IRecoveryService
{
    Task<RecoveryStatusResponse> GetStatusAsync(
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<GenerateRecoveryCodesResponse?> GenerateAsync(
        Guid userId,
        GenerateRecoveryCodesRequest request,
        CancellationToken cancellationToken = default);

    Task<RecoveryResetResult> ResetAsync(
        RecoveryResetRequest request,
        CancellationToken cancellationToken = default);
}