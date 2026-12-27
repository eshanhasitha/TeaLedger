using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Recovery;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using TeaLedger.API.Utilities;

namespace TeaLedger.API.Services;

public sealed class RecoveryService : IRecoveryService
{
    private readonly ApplicationDbContext _db;
    private readonly IPasswordService _passwordService;
    private readonly ILogger<RecoveryService> _logger;

    private const int CodeCount = 8;
    private const int MaxAttempts = 5;

    private static readonly TimeSpan AttemptWindow =
        TimeSpan.FromMinutes(15);

    public RecoveryService(
        ApplicationDbContext db,
        IPasswordService passwordService,
        ILogger<RecoveryService> logger)
    {
        _db = db;
        _passwordService = passwordService;
        _logger = logger;
    }

    private static bool IsEligible(User user)
    {
        return user.IsActive &&
            (user.Role == UserRole.Farmer ||
             user.Role == UserRole.Collector);
    }

    private static string NormalizePhone(string phone)
    {
        var normalized = Regex.Replace(phone ?? string.Empty, @"[^0-9]", "");

        if (normalized.StartsWith("0094") && normalized.Length == 12)
        {
            normalized = "0" + normalized[4..];
        }
        else if (normalized.StartsWith("94") && normalized.Length == 11)
        {
            normalized = "0" + normalized[2..];
        }

        return normalized;
    }

    private static string[] GetEquivalentPhoneNumbers(string phone)
    {
        var normalized = NormalizePhone(phone);

        if (!normalized.StartsWith('0'))
        {
            return [normalized];
        }

        var national = normalized[1..];

        return
        [
            normalized,
            "94" + national,
            "0094" + national
        ];
    }

    private static string IdentifierHash(string phone)
    {
        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(phone)));
    }

    private async Task LockIdentifierAsync(
        string identifier,
        CancellationToken cancellationToken)
    {
        await _db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            SELECT pg_advisory_xact_lock(
                hashtextextended({identifier}, 0)
            )
            """,
            cancellationToken);
    }

    public async Task<RecoveryStatusResponse> GetStatusAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var remaining = await _db.RecoveryCodes
            .AsNoTracking()
            .CountAsync(
                x => x.UserId == userId &&
                     x.UsedAt == null,
                cancellationToken);

        return new RecoveryStatusResponse
        {
            IsConfigured = remaining > 0,
            RemainingCodes = remaining
        };
    }

    public async Task<GenerateRecoveryCodesResponse?> GenerateAsync(
        Guid userId,
        GenerateRecoveryCodesRequest request,
        CancellationToken cancellationToken = default)
    {
        var existingUser = await _db.Users
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == userId,
                cancellationToken);

        if (existingUser is null || !IsEligible(existingUser))
        {
            return null;
        }

        var identifier = IdentifierHash(
            NormalizePhone(existingUser.PhoneNumber));

        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                cancellationToken);

        await LockIdentifierAsync(
            identifier,
            cancellationToken);

        var user = await _db.Users
            .SingleOrDefaultAsync(
                x => x.Id == userId,
                cancellationToken);

        if (user is null ||
            !IsEligible(user) ||
            user.PhoneNumber != existingUser.PhoneNumber ||
            !_passwordService.VerifyPassword(
                request.CurrentPassword,
                user.PasswordHash))
        {
            return null;
        }

        await _db.RecoveryCodes
            .Where(x => x.UserId == userId)
            .ExecuteDeleteAsync(cancellationToken);

        var now = DateTime.UtcNow;
        var plaintextCodes = new List<string>();

        for (var i = 0; i < CodeCount; i++)
        {
            var code = RecoveryCodeGenerator.Generate();

            plaintextCodes.Add(code);

            _db.RecoveryCodes.Add(new RecoveryCode
            {
                UserId = userId,
                CodeHash = RecoveryCodeGenerator.Hash(code),
                CreatedAt = now
            });
        }

        await _db.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        _logger.LogInformation(
            "Recovery codes generated for user {UserId}",
            userId);

        return new GenerateRecoveryCodesResponse
        {
            Codes = plaintextCodes,
            GeneratedAt = now
        };
    }

    public async Task<RecoveryResetResult> ResetAsync(
        RecoveryResetRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!_passwordService.IsValidPassword(
                request.NewPassword) ||
            request.NewPassword != request.ConfirmNewPassword)
        {
            return RecoveryResetResult.InvalidPassword;
        }

        var phone = NormalizePhone(request.PhoneNumber);

        if (!Regex.IsMatch(phone, @"^07[0-9]{8}$"))
        {
            return RecoveryResetResult.InvalidCredentials;
        }

        var identifier = IdentifierHash(phone);
        var now = DateTime.UtcNow;
        var cutoff = now.Subtract(AttemptWindow);

        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                cancellationToken);

        await LockIdentifierAsync(
            identifier,
            cancellationToken);

        var attempts = await _db.RecoveryAttempts
            .CountAsync(
                x => x.IdentifierHash == identifier &&
                     x.AttemptedAt >= cutoff,
                cancellationToken);

        if (attempts >= MaxAttempts)
        {
            return RecoveryResetResult.RateLimited;
        }

        _db.RecoveryAttempts.Add(new RecoveryAttempt
        {
            IdentifierHash = identifier,
            AttemptedAt = now
        });

        var equivalents =
            GetEquivalentPhoneNumbers(phone);

        var users = await _db.Users
            .Where(x => equivalents.Contains(x.PhoneNumber))
            .Take(2)
            .ToListAsync(cancellationToken);

        var user = users.Count == 1 ? users[0] : null;

        RecoveryCode? recoveryCode = null;

        if (user is not null &&
            IsEligible(user) &&
            RecoveryCodeGenerator.IsValidFormat(
                request.RecoveryCode))
        {
            var hash = RecoveryCodeGenerator.Hash(
                request.RecoveryCode);

            recoveryCode = await _db.RecoveryCodes
                .SingleOrDefaultAsync(
                    x => x.UserId == user.Id &&
                         x.CodeHash == hash &&
                         x.UsedAt == null,
                    cancellationToken);
        }

        if (user is null || recoveryCode is null)
        {
            await _db.SaveChangesAsync(cancellationToken);

            await transaction.CommitAsync(cancellationToken);

            return RecoveryResetResult.InvalidCredentials;
        }

        var previousPasswordHash = user.PasswordHash;
        var previousStamp = user.SecurityStamp;

        var newPasswordHash =
            _passwordService.HashPassword(request.NewPassword);

        var newStamp = Guid.NewGuid();

        // Prevent overwriting a concurrent password change.
        var updated = await _db.Users
            .Where(x =>
                x.Id == user.Id &&
                x.IsActive &&
                x.PhoneNumber == user.PhoneNumber &&
                x.Role == user.Role &&
                x.PasswordHash == previousPasswordHash &&
                x.SecurityStamp == previousStamp)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.PasswordHash,
                        newPasswordHash)
                    .SetProperty(
                        x => x.SecurityStamp,
                        newStamp)
                    .SetProperty(
                        x => x.UpdatedAt,
                        now),
                cancellationToken);

        if (updated != 1)
        {
            await _db.SaveChangesAsync(cancellationToken);

            await transaction.CommitAsync(cancellationToken);

            return RecoveryResetResult.InvalidCredentials;
        }

        recoveryCode.UsedAt = now;

        await _db.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        _logger.LogInformation(
            "Password recovered successfully for user {UserId}",
            user.Id);

        return RecoveryResetResult.Success;
    }
}