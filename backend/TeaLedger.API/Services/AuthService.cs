using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Auth;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using TeaLedger.API.Utilities;

namespace TeaLedger.API.Services;

public sealed class AuthService : IAuthService
{
    private readonly ApplicationDbContext _db;
    private readonly IPasswordService _passwordService;
    private readonly IJwtTokenService _jwtService;

    public AuthService(
        ApplicationDbContext db,
        IPasswordService passwordService,
        IJwtTokenService jwtService)
    {
        _db = db;
        _passwordService = passwordService;
        _jwtService = jwtService;
    }

    public async Task<LoginResponse?> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request is null)
        {
            return null;
        }

        if (string.IsNullOrWhiteSpace(request.PhoneNumber) ||
            string.IsNullOrWhiteSpace(request.Password))
        {
            return null;
        }

        var phoneNumber = PhoneNumberNormalizer.Normalize(
            request.PhoneNumber);
        var equivalentNumbers =
            PhoneNumberNormalizer.GetEquivalentNumbers(phoneNumber);

        var user = await _db.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(
                x => equivalentNumbers.Contains(x.PhoneNumber),
                cancellationToken);

        if (user is null)
        {
            return null;
        }

        if (!user.IsActive)
        {
            return null;
        }

        var passwordValid =
            _passwordService.VerifyPassword(
                request.Password,
                user.PasswordHash);

        if (!passwordValid)
        {
            return null;
        }

        var expiresAt =
            _jwtService.GetExpirationTime();

        var token =
            _jwtService.GenerateToken(
                user,
                expiresAt);

        return new LoginResponse
        {
            AccessToken = token,
            ExpiresAt = expiresAt,
            UserId = user.Id,
            FullName = user.FullName,
            PhoneNumber = user.PhoneNumber,
            Role = user.Role.ToString()
        };
    }

    public async Task<RegisterResponse> RegisterAsync(
        RegisterRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request is null)
        {
            throw new ArgumentNullException(
                nameof(request));
        }

        var fullName = request.FullName.Trim();

        var phoneNumber = PhoneNumberNormalizer.Normalize(
            request.PhoneNumber);
        var equivalentNumbers =
            PhoneNumberNormalizer.GetEquivalentNumbers(phoneNumber);

        if (string.IsNullOrWhiteSpace(fullName))
        {
            throw new ArgumentException(
                "Full name is required.");
        }

        if (string.IsNullOrWhiteSpace(phoneNumber))
        {
            throw new ArgumentException(
                "Phone number is required.");
        }

        if (string.IsNullOrWhiteSpace(request.Password))
        {
            throw new ArgumentException(
                "Password is required.");
        }

        if (!_passwordService.IsValidPassword(request.Password))
        {
            throw new ArgumentException(
                "Password must be between 8 and 100 characters.");
        }

        if (request.Password != request.ConfirmPassword)
        {
            throw new ArgumentException(
                "Passwords do not match.");
        }

        var existingUser =
            await _db.Users.AnyAsync(
                x => equivalentNumbers.Contains(x.PhoneNumber),
                cancellationToken);

        if (existingUser)
        {
            throw new InvalidOperationException(
                "A user with this phone number already exists.");
        }

        var user = new User
        {
            Id = Guid.NewGuid(),
            FullName = fullName,
            PhoneNumber = phoneNumber,
            PasswordHash =
                _passwordService.HashPassword(
                    request.Password),
            // Public self-registration is limited to farmers.
            // Admin and Collector accounts must be provisioned by an administrator.
            Role = UserRole.Farmer,
            IsActive = true,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };

        _db.Users.Add(user);

        await _db.SaveChangesAsync(
            cancellationToken);

        return new RegisterResponse
        {
            UserId = user.Id,
            FullName = user.FullName,
            PhoneNumber = user.PhoneNumber,
            Role = user.Role.ToString(),
            IsActive = user.IsActive
        };
    }

    public async Task<bool> ChangePasswordAsync(
    Guid userId,
    ChangePasswordRequest request,
    CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.CurrentPassword) ||
            !_passwordService.IsValidPassword(request.NewPassword) ||
            request.NewPassword != request.ConfirmNewPassword)
        {
            return false;
        }

        var user = await _db.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(
                x => x.Id == userId,
                cancellationToken);

        if (user is null ||
            !user.IsActive ||
            !_passwordService.VerifyPassword(
                request.CurrentPassword,
                user.PasswordHash))
        {
            return false;
        }

        // Prevent reusing the current password.
        if (_passwordService.VerifyPassword(
            request.NewPassword,
            user.PasswordHash))
        {
            return false;
        }

        var newPasswordHash =
            _passwordService.HashPassword(request.NewPassword);

        var newSecurityStamp = Guid.NewGuid();

        var updatedAt = DateTime.UtcNow;

        // Prevent concurrent password changes from overwriting
        // one another.
        var updated = await _db.Users
            .Where(x =>
                x.Id == userId &&
                x.IsActive &&
                x.PasswordHash == user.PasswordHash &&
                x.SecurityStamp == user.SecurityStamp)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.PasswordHash,
                        newPasswordHash)
                    .SetProperty(
                        x => x.SecurityStamp,
                        newSecurityStamp)
                    .SetProperty(
                        x => x.UpdatedAt,
                        updatedAt),
                cancellationToken);

        return updated == 1;
    }

    public async Task<CurrentUserResponse?> GetCurrentUserAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var user = await _db.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(
                x => x.Id == userId,
                cancellationToken);

        if (user is null)
        {
            return null;
        }

        return new CurrentUserResponse
        {
            UserId = user.Id,
            FullName = user.FullName,
            PhoneNumber = user.PhoneNumber,
            Role = user.Role.ToString(),
            IsActive = user.IsActive
        };
    }
}
