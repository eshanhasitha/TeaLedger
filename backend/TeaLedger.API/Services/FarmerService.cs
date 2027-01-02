using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Farmers;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using Microsoft.EntityFrameworkCore;
using System.Text.RegularExpressions;
using Npgsql;
using TeaLedger.API.Utilities;

namespace TeaLedger.API.Services;

public sealed class FarmerService : IFarmerService
{
    private readonly IFarmerRepository _repository;
    private readonly ApplicationDbContext _db;
    private readonly IPasswordService _passwordService;

    public FarmerService(
        IFarmerRepository repository,
        ApplicationDbContext db,
        IPasswordService passwordService)
    {
        _repository = repository;
        _db = db;
        _passwordService = passwordService;
    }

    // ---------------- ADMIN OPERATIONS ----------------

    public Task<FarmerListResponse> GetFarmersAsync(
        int page,
        int pageSize,
        string? search,
        bool? isActive,
        CancellationToken cancellationToken = default)
    {
        return GetPagedResponseAsync(
            page, pageSize, search, isActive, null,
            cancellationToken);
    }

    public async Task<FarmerResponse?> GetFarmerByIdAsync(
        Guid farmerId,
        CancellationToken cancellationToken = default)
    {
        var farmer = await _repository.GetByIdAsync(
            farmerId, null, false, cancellationToken);

        return farmer is null ? null : MapToResponse(farmer);
    }

    public async Task<FarmerResponse> CreateFarmerAsync(
        CreateFarmerRequest request,
        CancellationToken cancellationToken = default)
    {
        var collectorId = request.CollectorId;

        if (collectorId.HasValue &&
            !await _repository.CollectorExistsAsync(
                collectorId.Value, cancellationToken))
        {
            throw new ArgumentException(
                "The selected collector does not exist.");
        }

        return await CreateCoreAsync(
            request, collectorId, cancellationToken);
    }

    public async Task<FarmerResponse> CreateFarmerAccountAsync(
        CreateFarmerAccountRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!request.CollectorId.HasValue ||
            request.CollectorId.Value == Guid.Empty)
        {
            throw new ArgumentException(
                "Please select a collector.");
        }

        var collectorId = request.CollectorId.Value;
        var collectorExists = await _db.Collectors.AnyAsync(
            x => x.Id == collectorId &&
                 x.User.IsActive &&
                 x.User.Role == UserRole.Collector,
            cancellationToken);

        if (!collectorExists)
        {
            throw new ArgumentException(
                "The selected collector is invalid or inactive.");
        }

        return await CreateFarmerAccountCoreAsync(
            request,
            collectorId,
            request.IsActive,
            cancellationToken);
    }

    public async Task<FarmerResponse?> UpdateFarmerAsync(
        Guid farmerId,
        UpdateFarmerRequest request,
        CancellationToken cancellationToken = default)
    {
        return await UpdateCoreAsync(
            farmerId, null, request, cancellationToken);
    }

    public async Task<bool> SetFarmerStatusAsync(
        Guid farmerId,
        bool isActive,
        CancellationToken cancellationToken = default)
    {
        return await SetStatusCoreAsync(
            farmerId, null, isActive, cancellationToken);
    }

    // ---------------- COLLECTOR OPERATIONS ----------------

    public async Task<FarmerListResponse> GetCollectorFarmersAsync(
        Guid collectorUserId,
        int page,
        int pageSize,
        string? search,
        bool? isActive,
        CancellationToken cancellationToken = default)
    {
        var collector = await GetCollectorAsync(
            collectorUserId, cancellationToken);

        return await GetPagedResponseAsync(
            page, pageSize, search, isActive,
            collector.Id, cancellationToken);
    }

    public async Task<FarmerResponse?> GetCollectorFarmerByIdAsync(
        Guid collectorUserId,
        Guid farmerId,
        CancellationToken cancellationToken = default)
    {
        // Validate the authenticated collector.
        var collector = await _db.Collectors
            .AsNoTracking()
            .Include(x => x.User)
            .SingleOrDefaultAsync(
                x => x.UserId == collectorUserId &&
                     x.User.IsActive &&
                     x.User.Role == UserRole.Collector,
                cancellationToken);

        if (collector is null)
        {
            throw new UnauthorizedAccessException(
                "Active collector profile not found.");
        }

        // Existing repository enforces farmer ownership.
        var farmer = await _repository.GetByIdAsync(
            farmerId,
            collector.Id,
            false,
            cancellationToken);

        if (farmer is null)
        {
            return null;
        }

        var response = MapToResponse(farmer);
        response.CollectionArea = collector.Area;
        response.AssignedCollectorName = collector.User.FullName;

        // Sri Lanka month boundaries. Database collection timestamps are UTC.
        var sriLankaOffset = TimeSpan.FromMinutes(330);
        var sriLankaNow = DateTimeOffset.UtcNow.ToOffset(sriLankaOffset);
        var monthStart = new DateTimeOffset(
            sriLankaNow.Year,
            sriLankaNow.Month,
            1,
            0,
            0,
            0,
            sriLankaOffset);
        var nextMonthStart = monthStart.AddMonths(1);
        var startUtc = monthStart.UtcDateTime;
        var endUtc = nextMonthStart.UtcDateTime;

        // Sum verified, non-cancelled collections.
        response.MonthlyCollectedWeightKg =
            await _db.Collections
                .AsNoTracking()
                .Where(x =>
                    x.FarmerId == farmerId &&
                    x.CollectorId == collector.Id &&
                    x.CollectedAt >= startUtc &&
                    x.CollectedAt < endUtc &&
                    x.Status != CollectionStatus.Cancelled &&
                    x.WeightVerification != null)
                .SumAsync(
                    x => (decimal?)x.FinalWeight,
                    cancellationToken)
            ?? 0m;

        // Only repayments applied to a settlement reduce the balance.
        var loans = await _db.Loans
            .AsNoTracking()
            .Where(x =>
                x.FarmerId == farmerId &&
                x.CollectorId == collector.Id &&
                x.Status == LoanStatus.Active)
            .Select(x => new
            {
                x.PrincipalAmount,
                TotalRepaid = x.Repayments
                    .Where(r => r.IsAppliedToSettlement)
                    .Sum(r => (decimal?)r.Amount) ?? 0m
            })
            .ToListAsync(cancellationToken);

        response.OutstandingLoanBalance = loans.Sum(
            loan => LoanService.CalculateOutstandingBalance(
                loan.PrincipalAmount,
                loan.TotalRepaid));

        return response;
    }

    public async Task<FarmerResponse> CreateCollectorFarmerAsync(
        Guid collectorUserId,
        CreateFarmerRequest request,
        CancellationToken cancellationToken = default)
    {
        var collector = await GetCollectorAsync(
            collectorUserId, cancellationToken);

        // Ignore request.CollectorId. The authenticated collector
        // determines ownership; clients cannot assign another collector.
        return await CreateCoreAsync(
            request, collector.Id, cancellationToken);
    }

    public async Task<FarmerResponse> CreateCollectorFarmerAccountAsync(
        Guid collectorUserId,
        CreateFarmerAccountRequest request,
        CancellationToken cancellationToken = default)
    {
        var collector = await _db.Collectors
            .AsNoTracking()
            .FirstOrDefaultAsync(
                x => x.UserId == collectorUserId &&
                     x.User.IsActive &&
                     x.User.Role == UserRole.Collector,
                cancellationToken);

        if (collector is null)
        {
            throw new UnauthorizedAccessException(
                "The authenticated collector is invalid or inactive.");
        }

        // The authenticated collector determines ownership. Ignore any
        // CollectorId supplied by the client.
        return await CreateFarmerAccountCoreAsync(
            request,
            collector.Id,
            true,
            cancellationToken);
    }

    public async Task<FarmerResponse?> UpdateCollectorFarmerAsync(
        Guid collectorUserId,
        Guid farmerId,
        UpdateFarmerRequest request,
        CancellationToken cancellationToken = default)
    {
        var collector = await GetCollectorAsync(
            collectorUserId, cancellationToken);

        return await UpdateCoreAsync(
            farmerId, collector.Id, request, cancellationToken);
    }

    public async Task<bool> SetCollectorFarmerStatusAsync(
        Guid collectorUserId,
        Guid farmerId,
        bool isActive,
        CancellationToken cancellationToken = default)
    {
        var collector = await GetCollectorAsync(
            collectorUserId, cancellationToken);

        return await SetStatusCoreAsync(
            farmerId, collector.Id, isActive, cancellationToken);
    }

    // ---------------- SHARED BUSINESS LOGIC ----------------

    private async Task<Collector> GetCollectorAsync(
        Guid collectorUserId,
        CancellationToken cancellationToken)
    {
        var collector = await _repository.GetCollectorByUserIdAsync(
            collectorUserId, cancellationToken);

        if (collector is null)
        {
            throw new UnauthorizedAccessException(
                "The authenticated account is not a registered collector.");
        }

        return collector;
    }

    private async Task<FarmerListResponse> GetPagedResponseAsync(
        int page,
        int pageSize,
        string? search,
        bool? isActive,
        Guid? collectorId,
        CancellationToken cancellationToken)
    {
        if (page < 1)
            throw new ArgumentException("Page must be at least 1.");

        if (pageSize < 1 || pageSize > 100)
            throw new ArgumentException(
                "Page size must be between 1 and 100.");

        var result = await _repository.GetPagedAsync(
            page, pageSize, search, isActive,
            collectorId, cancellationToken);

        return new FarmerListResponse
        {
            Items = result.Items.Select(MapToResponse).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = result.TotalCount,
            TotalPages = (int)Math.Ceiling(
                result.TotalCount / (double)pageSize)
        };
    }

    private async Task<FarmerResponse> CreateCoreAsync(
        CreateFarmerRequest request,
        Guid? collectorId,
        CancellationToken cancellationToken)
    {
        if (request.UserId == Guid.Empty)
            throw new ArgumentException("A valid UserId is required.");

        var user = await _repository.GetUserAsync(
            request.UserId, cancellationToken);

        if (user is null)
            throw new ArgumentException(
                "The selected user does not exist.");

        if (user.Role != UserRole.Farmer)
            throw new ArgumentException(
                "The selected user must have the Farmer role.");

        if (!user.IsActive)
            throw new ArgumentException(
                "The selected farmer account is inactive.");

        if (await _repository.UserHasFarmerProfileAsync(
            request.UserId, cancellationToken))
        {
            throw new InvalidOperationException(
                "This user already has a farmer profile.");
        }

        var farmerCode = NormalizeFarmerCode(request.FarmerCode);

        if (await _repository.FarmerCodeExistsAsync(
            farmerCode, null, cancellationToken))
        {
            throw new InvalidOperationException(
                "This farmer code is already registered.");
        }

        var farmer = new Farmer
        {
            Id = Guid.NewGuid(),
            UserId = request.UserId,
            CollectorId = collectorId,
            FarmerCode = farmerCode,
            Address = request.Address.Trim(),
            TeaLandSize = request.FarmSizeHectares,
            IsActive = true,
            CreatedAt = DateTime.UtcNow
        };

        await _repository.AddAsync(farmer, cancellationToken);
        await _repository.SaveChangesAsync(cancellationToken);

        var savedFarmer = await _repository.GetByIdAsync(
            farmer.Id, null, false, cancellationToken);

        return MapToResponse(savedFarmer!);
    }

    private async Task<FarmerResponse> CreateFarmerAccountCoreAsync(
        CreateFarmerAccountRequest request,
        Guid collectorId,
        bool isActive,
        CancellationToken cancellationToken)
    {
        var fullName = request.FullName.Trim();
        var phoneNumber = NormalizePhoneNumber(request.PhoneNumber);
        var farmerCode = NormalizeFarmerCode(request.FarmerCode);
        var address = request.Address.Trim();

        if (fullName.Length < 2 || fullName.Length > 100)
        {
            throw new ArgumentException(
                "Full name must contain 2–100 characters.");
        }

        if (!Regex.IsMatch(phoneNumber, @"^07[0-9]{8}$"))
        {
            throw new ArgumentException(
                "Enter a valid Sri Lankan mobile number.");
        }

        if (!_passwordService.IsValidPassword(request.Password))
        {
            throw new ArgumentException(
                "Password must be between 8 and 100 characters.");
        }

        if (request.Password != request.ConfirmPassword)
        {
            throw new ArgumentException("Passwords do not match.");
        }

        if (farmerCode.Length < 3 || farmerCode.Length > 30)
        {
            throw new ArgumentException(
                "Farmer code must contain 3–30 characters.");
        }

        if (address.Length < 5 || address.Length > 250)
        {
            throw new ArgumentException(
                "Address must contain 5–250 characters.");
        }

        if (request.FarmSizeHectares < 0.01m ||
            request.FarmSizeHectares > 100000m)
        {
            throw new ArgumentException(
                "Enter a valid farm size in hectares.");
        }

        var phoneExists = await _db.Users.AnyAsync(
            x => x.PhoneNumber == phoneNumber,
            cancellationToken);

        if (phoneExists)
        {
            throw new InvalidOperationException(
                "An account with this mobile number already exists.");
        }

        var farmerCodeExists = await _db.Farmers.AnyAsync(
            x => x.FarmerCode == farmerCode,
            cancellationToken);

        if (farmerCodeExists)
        {
            throw new InvalidOperationException(
                "This farmer code is already registered.");
        }

        var now = DateTime.UtcNow;
        var user = new User
        {
            Id = Guid.NewGuid(),
            FullName = fullName,
            PhoneNumber = phoneNumber,
            PasswordHash = _passwordService.HashPassword(request.Password),
            Role = UserRole.Farmer,
            IsActive = isActive,
            SecurityStamp = Guid.NewGuid(),
            CreatedAt = now,
            UpdatedAt = now
        };

        var farmer = new Farmer
        {
            Id = Guid.NewGuid(),
            UserId = user.Id,
            User = user,
            CollectorId = collectorId,
            FarmerCode = farmerCode,
            Address = address,
            TeaLandSize = request.FarmSizeHectares,
            IsActive = isActive,
            CreatedAt = now
        };

        _db.Users.Add(user);
        _db.Farmers.Add(farmer);

        try
        {
            await _db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException ex)
            when (ex.InnerException is PostgresException postgres &&
                  postgres.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            _db.Entry(farmer).State = EntityState.Detached;
            _db.Entry(user).State = EntityState.Detached;

            throw new InvalidOperationException(
                "The mobile number or farmer code is already registered.");
        }

        return MapToResponse(farmer);
    }

    private async Task<FarmerResponse?> UpdateCoreAsync(
        Guid farmerId,
        Guid? collectorId,
        UpdateFarmerRequest request,
        CancellationToken cancellationToken)
    {
        var farmer = await _repository.GetByIdAsync(
            farmerId, collectorId, true, cancellationToken);

        if (farmer is null)
            return null;

        var farmerCode = NormalizeFarmerCode(request.FarmerCode);

        if (await _repository.FarmerCodeExistsAsync(
            farmerCode, farmerId, cancellationToken))
        {
            throw new InvalidOperationException(
                "Another farmer already uses this farmer code.");
        }

        farmer.FarmerCode = farmerCode;
        farmer.Address = request.Address.Trim();
        farmer.TeaLandSize = request.FarmSizeHectares;

        farmer.User.UpdatedAt = DateTime.UtcNow;

        await _repository.SaveChangesAsync(cancellationToken);

        return MapToResponse(farmer);
    }

    private async Task<bool> SetStatusCoreAsync(
        Guid farmerId,
        Guid? collectorId,
        bool isActive,
        CancellationToken cancellationToken)
    {
        var farmer = await _repository.GetByIdAsync(
            farmerId, collectorId, true, cancellationToken);

        if (farmer is null)
            return false;

        farmer.IsActive = isActive;
        farmer.User.IsActive = isActive;
        farmer.User.UpdatedAt = DateTime.UtcNow;

        await _repository.SaveChangesAsync(cancellationToken);

        return true;
    }

    private static string NormalizeFarmerCode(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            throw new ArgumentException("Farmer code is required.");

        return value.Trim()
            .Replace(" ", string.Empty)
            .ToUpperInvariant();
    }

    private static string NormalizePhoneNumber(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            throw new ArgumentException("Phone number is required.");

        return value.Trim()
            .Replace(" ", string.Empty)
            .Replace("-", string.Empty);
    }

    private static FarmerResponse MapToResponse(Farmer farmer)
    {
        return new FarmerResponse
        {
            FarmerId = farmer.Id,
            UserId = farmer.UserId,
            FullName = farmer.User.FullName,
            PhoneNumber = farmer.User.PhoneNumber,
            FarmerCode = farmer.FarmerCode,
            Address = farmer.Address ?? string.Empty,
            FarmSizeHectares = farmer.TeaLandSize ?? 0,
            IsActive = farmer.IsActive,
            CreatedAt = farmer.CreatedAt,
            UpdatedAt = farmer.User.UpdatedAt
        };
    }
}
