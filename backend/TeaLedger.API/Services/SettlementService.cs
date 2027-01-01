
using System.Data;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Settlements;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using TeaLedger.API.Validation;
using System.Globalization;

namespace TeaLedger.API.Services;

public sealed class SettlementService : ISettlementService
{
    private readonly ApplicationDbContext _db;
    private readonly INotificationService _notifications;
    private readonly ILogger<SettlementService> _logger;

    public SettlementService(
        ApplicationDbContext db,
        INotificationService notifications,
        ILogger<SettlementService> logger)
    {
        _db = db;
        _notifications = notifications;
        _logger = logger;
    }

    public static decimal CalculateNetSettlement(
        decimal grossTeaIncome,
        decimal materialDeductions,
        decimal loanRepayments)
    {
        if (grossTeaIncome < 0)
            throw new ArgumentOutOfRangeException(
                nameof(grossTeaIncome));

        if (materialDeductions < 0)
            throw new ArgumentOutOfRangeException(
                nameof(materialDeductions));

        if (loanRepayments < 0)
            throw new ArgumentOutOfRangeException(
                nameof(loanRepayments));

        var result = decimal.Round(
            grossTeaIncome - materialDeductions - loanRepayments,
            2,
            MidpointRounding.AwayFromZero);

        if (result < 0)
            throw new InvalidOperationException(
                "Deductions and loan repayments exceed gross tea income.");

        return result;
    }

    private static DateTime MonthStartUtc(int year, int month)
    {
        return new DateTime(
            year, month, 1, 0, 0, 0, DateTimeKind.Utc);
    }

    private static void ValidateSettlementPeriod(int year, int month)
    {
        if (year < 2020 || year > 2100)
            throw new ArgumentException("Invalid settlement year.");

        if (month < 1 || month > 12)
            throw new ArgumentException("Invalid settlement month.");
    }

    private static bool IsSettlementUniqueViolation(Exception exception)
    {
        for (var current = exception; current is not null; current = current.InnerException)
        {
            if (current is PostgresException postgresException &&
                postgresException.SqlState == PostgresErrorCodes.UniqueViolation &&
                postgresException.ConstraintName ==
                    "IX_Settlements_FarmerId_Year_Month")
            {
                return true;
            }
        }

        return false;
    }

    private static bool IsSerializationFailure(Exception exception)
    {
        for (var current = exception; current is not null; current = current.InnerException)
        {
            if (current is PostgresException postgresException &&
                (postgresException.SqlState == PostgresErrorCodes.SerializationFailure ||
                 postgresException.SqlState == PostgresErrorCodes.DeadlockDetected))
            {
                return true;
            }
        }

        return false;
    }

    private static SettlementDto Map(Settlement x)
    {
        return new SettlementDto
        {
            Id = x.Id,
            FarmerId = x.FarmerId,
            FarmerName = x.Farmer.User.FullName,
            FarmerCode = x.Farmer.FarmerCode,
            Year = x.Year,
            Month = x.Month,
            PeriodStart = x.PeriodStart,
            PeriodEnd = x.PeriodEnd,
            GrossTeaIncome = x.GrossTeaIncome,
            TotalTeaQuantityKg = x.TotalTeaQuantityKg,
            AverageTeaPricePerKg = x.AverageTeaPricePerKg,
            MaterialDeductions = x.MaterialDeductions,
            TotalDeductionQuantityKg = x.TotalDeductionQuantityKg,
            DeductionBreakdown = x.DeductionBreakdown
                .OrderBy(d => d.Category)
                .ThenBy(d => d.Unit)
                .ThenBy(d => d.UnitPrice)
                .Select(d => new SettlementDeductionBreakdownDto
                {
                    Category = d.Category.ToString(),
                    Unit = d.Unit,
                    Quantity = d.Quantity,
                    UnitPrice = d.UnitPrice,
                    Amount = d.Amount
                })
                .ToList(),
            LoanRepayments = x.LoanRepayments,
            RemainingLoanBalance = x.RemainingLoanBalance,
            NetSettlementAmount = x.NetSettlementAmount,
            Status = x.Status,
            CreatedAt = x.CreatedAt,
            PaidAt = x.PaidAt
        };
    }

    private IQueryable<Settlement> SettlementQuery()
    {
        return _db.Settlements
            .AsNoTracking()
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .Include(x => x.DeductionBreakdown);
    }

    private async Task<Guid> GetFarmerIdAsync(
        Guid farmerUserId,
        CancellationToken ct)
    {
        var farmerId = await _db.Farmers
            .Where(x => x.UserId == farmerUserId)
            .Select(x => (Guid?)x.Id)
            .SingleOrDefaultAsync(ct);

        return farmerId ??
            throw new UnauthorizedAccessException(
                "Farmer profile not found.");
    }

    private async Task<Guid> GetCollectorIdAsync(
        Guid collectorUserId,
        CancellationToken ct)
    {
        var collectorId = await _db.Collectors
            .Where(x => x.UserId == collectorUserId)
            .Select(x => (Guid?)x.Id)
            .SingleOrDefaultAsync(ct);

        return collectorId ??
            throw new UnauthorizedAccessException(
                "Collector profile not found.");
    }

    public async Task<SettlementDto> CreateAsync(
        Guid adminUserId,
        CreateSettlementDto input,
        CancellationToken ct)
    {
        try
        {
            return await CreateCoreAsync(adminUserId, input, ct);
        }
        catch (DbUpdateException ex) when (IsSettlementUniqueViolation(ex))
        {
            throw new InvalidOperationException(
                "A settlement already exists for this farmer and month.", ex);
        }
        catch (PostgresException ex) when (
            ex.SqlState == PostgresErrorCodes.UniqueViolation &&
            ex.ConstraintName == "IX_Settlements_FarmerId_Year_Month")
        {
            throw new InvalidOperationException(
                "A settlement already exists for this farmer and month.", ex);
        }
        catch (DbUpdateException ex) when (IsSerializationFailure(ex))
        {
            throw new InvalidOperationException(
                "The settlement changed concurrently. Please retry the request.", ex);
        }
        catch (PostgresException ex) when (IsSerializationFailure(ex))
        {
            throw new InvalidOperationException(
                "The settlement changed concurrently. Please retry the request.", ex);
        }
    }

    private async Task<SettlementDto> CreateCoreAsync(
        Guid adminUserId,
        CreateSettlementDto input,
        CancellationToken ct,
        Guid? requiredCollectorId = null)
    {
        if (input.FarmerId == Guid.Empty)
            throw new ArgumentException("FarmerId is required.");

        if (input.Year < 2020 || input.Year > 2100)
            throw new ArgumentException("Invalid settlement year.");

        if (input.Month < 1 || input.Month > 12)
            throw new ArgumentException("Invalid settlement month.");

        FinancialValidation.ValidateAmount(
            input.LoanRepaymentAmount,
            nameof(input.LoanRepaymentAmount));

        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                IsolationLevel.Serializable, ct);

        await _db.Database.ExecuteSqlInterpolatedAsync(
            $"SELECT \"Id\" FROM \"Farmers\" WHERE \"Id\" = {input.FarmerId} FOR UPDATE",
            ct);

        var farmer = await _db.Farmers
            .Include(x => x.User)
            .SingleOrDefaultAsync(
                x => x.Id == input.FarmerId,
                ct);

        if (farmer is null)
            throw new KeyNotFoundException("Farmer not found.");

        if (requiredCollectorId.HasValue &&
            farmer.CollectorId != requiredCollectorId.Value)
        {
            throw new UnauthorizedAccessException(
                "This farmer is not assigned to your account.");
        }

        if (!farmer.IsActive || !farmer.User.IsActive)
            throw new InvalidOperationException(
                "Cannot create a settlement for an inactive farmer.");

        var start = MonthStartUtc(input.Year, input.Month);
        var end = start.AddMonths(1);

        var exists = await _db.Settlements.AnyAsync(
            x => x.FarmerId == input.FarmerId &&
                 x.Year == input.Year &&
                 x.Month == input.Month,
            ct);

        if (exists)
            throw new InvalidOperationException(
                "A settlement already exists for this farmer and month.");

        var ledgerEntries = await _db.FinancialLedgerEntries
            .AsNoTracking()
            .Where(x =>
                x.FarmerId == input.FarmerId &&
                x.OccurredAt >= start &&
                x.OccurredAt < end)
            .Select(x => new
            {
                x.TransactionType,
                x.Direction,
                x.Amount,
                PaymentMethod = x.LoanRepayment == null
                    ? (LoanRepaymentMethod?)null
                    : x.LoanRepayment.PaymentMethod
            })
            .ToListAsync(ct);

        var grossIncome = ledgerEntries
            .Where(x =>
                x.TransactionType ==
                    FinancialTransactionType.CollectionEarning &&
                x.Direction == FinancialDirection.Credit)
            .Sum(x => x.Amount);

        var materialDeductions = ledgerEntries
            .Where(x =>
                x.TransactionType ==
                    FinancialTransactionType.Deduction &&
                x.Direction == FinancialDirection.Debit)
            .Sum(x => x.Amount);

        var loanRepayments = ledgerEntries
            .Where(x =>
                x.TransactionType ==
                    FinancialTransactionType.LoanRepayment &&
                x.Direction == FinancialDirection.Debit &&
                x.PaymentMethod == LoanRepaymentMethod.TeaProceeds)
            .Sum(x => x.Amount);

        var activeLoans = await _db.Loans
            .Include(x => x.Repayments)
            .Where(x =>
                x.FarmerId == farmer.Id &&
                x.Status == LoanStatus.Active)
            .OrderBy(x => x.IssuedAt)
            .ThenBy(x => x.Id)
            .ToListAsync(ct);

        var pendingTeaRepayments = activeLoans
            .SelectMany(x => x.Repayments)
            .Where(x =>
                x.PaymentMethod == LoanRepaymentMethod.TeaProceeds &&
                !x.IsAppliedToSettlement &&
                x.PaidAt >= start &&
                x.PaidAt < end)
            .OrderBy(x => x.PaidAt)
            .ThenBy(x => x.Id)
            .ToList();
        var pendingTeaRepaymentAmount =
            pendingTeaRepayments.Sum(x => x.Amount);
        var requestedTeaRepaymentAmount =
            pendingTeaRepaymentAmount + input.LoanRepaymentAmount;
        var availableForLoanRepayment =
            grossIncome - materialDeductions - loanRepayments;

        if (requestedTeaRepaymentAmount > availableForLoanRepayment)
            throw new InvalidOperationException(
                $"The month's tea earnings cannot cover the pending loan installment(s) and requested repayment. Available after deductions: {availableForLoanRepayment:N2}; required: {requestedTeaRepaymentAmount:N2}.");

        var outstandingLoanBalance = activeLoans.Sum(loan =>
            LoanService.CalculateOutstandingBalance(
                loan.PrincipalAmount,
                loan.Repayments
                    .Where(repayment => repayment.IsAppliedToSettlement)
                    .Sum(repayment => repayment.Amount)));

        if (requestedTeaRepaymentAmount > outstandingLoanBalance)
            throw new InvalidOperationException(
                "Loan repayment cannot exceed the farmer's outstanding loan balance.");

        var now = DateTime.UtcNow;
        var repaymentOccurredAt = end.AddTicks(-1);
        var remainingRepayment = input.LoanRepaymentAmount;
        var newRepayments = new List<LoanRepayment>();
        var newRepaymentEntries = new List<FinancialLedgerEntry>();

        foreach (var repayment in pendingTeaRepayments)
        {
            repayment.IsAppliedToSettlement = true;
            newRepaymentEntries.Add(new FinancialLedgerEntry
            {
                Id = Guid.NewGuid(),
                FarmerId = farmer.Id,
                LoanRepaymentId = repayment.Id,
                TransactionType = FinancialTransactionType.LoanRepayment,
                Direction = FinancialDirection.Debit,
                Amount = repayment.Amount,
                Description = "Loan installment withheld from tea settlement",
                Reference = repayment.Id.ToString(),
                OccurredAt = repayment.PaidAt,
                CreatedAt = now
            });
            var loan = activeLoans.Single(x => x.Id == repayment.LoanId);
            var loanOutstanding = LoanService.CalculateOutstandingBalance(
                loan.PrincipalAmount,
                loan.Repayments
                    .Where(x => x.IsAppliedToSettlement)
                    .Sum(x => x.Amount));
            if (loanOutstanding == 0)
                loan.Status = LoanStatus.Closed;
            loan.UpdatedAt = now;
        }

        foreach (var loan in activeLoans)
        {
            if (remainingRepayment == 0)
                break;

            var loanOutstanding = LoanService.CalculateOutstandingBalance(
                loan.PrincipalAmount,
                loan.Repayments
                    .Where(repayment => repayment.IsAppliedToSettlement)
                    .Sum(repayment => repayment.Amount));

            if (loanOutstanding == 0)
                continue;

            var amount = Math.Min(loanOutstanding, remainingRepayment);
            var repayment = new LoanRepayment
            {
                Id = Guid.NewGuid(),
                LoanId = loan.Id,
                Amount = amount,
                PaymentMethod = LoanRepaymentMethod.TeaProceeds,
                IsAppliedToSettlement = true,
                PaidAt = repaymentOccurredAt,
                RecordedByUserId = adminUserId,
                Reference = $"Settlement {input.Year}-{input.Month:D2}",
                Notes = "Withheld from monthly tea settlement.",
                CreatedAt = now
            };

            loan.Repayments.Add(repayment);
            newRepayments.Add(repayment);
            loan.UpdatedAt = now;
            newRepaymentEntries.Add(new FinancialLedgerEntry
            {
                Id = Guid.NewGuid(),
                FarmerId = farmer.Id,
                LoanRepaymentId = repayment.Id,
                TransactionType = FinancialTransactionType.LoanRepayment,
                Direction = FinancialDirection.Debit,
                Amount = amount,
                Description = "Loan repayment withheld from tea settlement",
                Reference = repayment.Id.ToString(),
                OccurredAt = repaymentOccurredAt,
                CreatedAt = now
            });

            remainingRepayment -= amount;
            if (amount == loanOutstanding)
            {
                loan.Status = LoanStatus.Closed;
                loan.UpdatedAt = now;
            }
        }

        loanRepayments += requestedTeaRepaymentAmount;
        outstandingLoanBalance -= requestedTeaRepaymentAmount;

        var totalTeaQuantityKg = await _db.Collections
            .Where(x =>
                x.FarmerId == input.FarmerId &&
                x.CollectedAt >= start &&
                x.CollectedAt < end &&
                (x.Status == CollectionStatus.Collected ||
                 x.Status == CollectionStatus.Synced))
            .SumAsync(x => (decimal?)x.FinalWeight, ct) ?? 0m;

        var monthlyDeductions = await _db.Deductions
            .AsNoTracking()
            .Where(x =>
                x.FarmerId == input.FarmerId &&
                x.OccurredAt >= start &&
                x.OccurredAt < end)
            .Select(x => new
            {
                x.Category,
                x.Unit,
                x.Quantity,
                x.UnitPrice,
                x.Amount
            })
            .ToListAsync(ct);

        var deductionBreakdown = monthlyDeductions
            .GroupBy(x => new
            {
                x.Category,
                Unit = x.Unit.Trim(),
                x.UnitPrice
            })
            .Select(group => new SettlementDeductionBreakdown
            {
                Id = Guid.NewGuid(),
                SettlementId = Guid.Empty,
                Category = group.Key.Category,
                Unit = group.Key.Unit,
                Quantity = group.Sum(x => x.Quantity),
                UnitPrice = group.Key.UnitPrice,
                Amount = group.Sum(x => x.Amount)
            })
            .ToList();

        var totalDeductionQuantityKg = deductionBreakdown
            .Where(x => IsKilogramUnit(x.Unit))
            .Sum(x => x.Quantity);

        var averageTeaPricePerKg = totalTeaQuantityKg == 0
            ? 0m
            : decimal.Round(
                grossIncome / totalTeaQuantityKg,
                2,
                MidpointRounding.AwayFromZero);

        var netAmount = CalculateNetSettlement(
            grossIncome,
            materialDeductions,
            loanRepayments);

        var settlement = new Settlement
        {
            Id = Guid.NewGuid(),
            FarmerId = farmer.Id,
            Year = input.Year,
            Month = input.Month,
            PeriodStart = start,
            PeriodEnd = end.AddTicks(-1),
            GrossTeaIncome = grossIncome,
            TotalTeaQuantityKg = totalTeaQuantityKg,
            AverageTeaPricePerKg = averageTeaPricePerKg,
            MaterialDeductions = materialDeductions,
            TotalDeductionQuantityKg = totalDeductionQuantityKg,
            LoanRepayments = loanRepayments,
            RemainingLoanBalance = outstandingLoanBalance,
            NetSettlementAmount = netAmount,
            Status = SettlementStatus.Draft,
            CreatedAt = DateTime.UtcNow,
            CreatedByUserId = adminUserId
        };

        foreach (var breakdown in deductionBreakdown)
        {
            breakdown.SettlementId = settlement.Id;
            breakdown.Settlement = settlement;
            settlement.DeductionBreakdown.Add(breakdown);
        }

        _db.Settlements.Add(settlement);
        _db.LoanRepayments.AddRange(newRepayments);
        _db.FinancialLedgerEntries.AddRange(newRepaymentEntries);

        _db.ActivityLogs.Add(new ActivityLog
        {
            Id = Guid.NewGuid(),
            ActorUserId = adminUserId,
            Action = "SettlementCreated",
            EntityType = "Settlement",
            EntityId = settlement.Id,
            Details =
                $"FarmerId={farmer.Id}; " +
                $"Year={input.Year}; Month={input.Month}; " +
                $"Gross={grossIncome}; " +
                $"LoanRepayment={input.LoanRepaymentAmount}; " +
                $"RemainingLoanBalance={outstandingLoanBalance}; " +
                $"Net={netAmount}",
            OccurredAt = DateTime.UtcNow
        });

        await _db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);

        return Map(await SettlementQuery()
            .SingleAsync(x => x.Id == settlement.Id, ct));
    }

    public async Task<SettlementDto> MarkPaidAsync(
        Guid adminUserId,
        Guid settlementId,
        CancellationToken ct)
    {
        await using var transaction =
            await _db.Database.BeginTransactionAsync(
                IsolationLevel.Serializable, ct);

        var farmerIdForLock = await _db.Settlements
            .Where(x => x.Id == settlementId)
            .Select(x => x.FarmerId)
            .SingleOrDefaultAsync(ct);
        if (farmerIdForLock != Guid.Empty)
            await _db.Database.ExecuteSqlInterpolatedAsync(
                $"SELECT \"Id\" FROM \"Farmers\" WHERE \"Id\" = {farmerIdForLock} FOR UPDATE", ct);

        var settlement = await _db.Settlements
            .Include(x => x.Farmer)
                .ThenInclude(x => x.User)
            .Include(x => x.DeductionBreakdown)
            .SingleOrDefaultAsync(
                x => x.Id == settlementId,
                ct);

        if (settlement is null)
            throw new KeyNotFoundException("Settlement not found.");

        if (settlement.Status != SettlementStatus.Draft)
            throw new InvalidOperationException(
                "Only draft settlements can be marked as paid.");

        if (settlement.NetSettlementAmount <= 0)
            throw new InvalidOperationException(
                "A settlement with zero or negative payment cannot be marked as paid.");

        if (settlement.PaymentLedgerEntry != null)
            throw new InvalidOperationException(
                "A payment ledger entry already exists for this settlement.");

        var now = DateTime.UtcNow;

        var paymentEntry = new FinancialLedgerEntry
        {
            Id = Guid.NewGuid(),
            FarmerId = settlement.FarmerId,
            SettlementId = settlement.Id,
            CollectionId = null,
            DeductionId = null,
            LoanRepaymentId = null,
            TransactionType =
                FinancialTransactionType.SettlementPayment,
            Direction = FinancialDirection.Debit,
            Amount = settlement.NetSettlementAmount,
            Description =
                $"Monthly settlement payment: " +
                $"{settlement.Year}-{settlement.Month:D2}",
            Reference = settlement.Id.ToString(),
            OccurredAt = now,
            CreatedAt = now
        };

        settlement.Status = SettlementStatus.Paid;
        settlement.PaidAt = now;

        _db.FinancialLedgerEntries.Add(paymentEntry);

        _db.ActivityLogs.Add(new ActivityLog
        {
            Id = Guid.NewGuid(),
            ActorUserId = adminUserId,
            Action = "SettlementPaid",
            EntityType = "Settlement",
            EntityId = settlement.Id,
            Details =
                $"FarmerId={settlement.FarmerId}; " +
                $"Amount={settlement.NetSettlementAmount}",
            OccurredAt = now
        });

        
        await _db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);

        // Release the completed transaction before
        // NotificationService performs another database save.
        await transaction.DisposeAsync();

        try
        {
            var culture = CultureInfo.InvariantCulture;

            var period = new DateTime(
                settlement.Year,
                settlement.Month,
                1
            ).ToString("MMMM yyyy", culture);

            var netAmount = settlement
                .NetSettlementAmount
                .ToString("#,##0.##", culture);

            await _notifications.NotifyAsync(
                settlement.Farmer.UserId,
                "Settlement finalized",
                $"{period} · Net payment Rs. {netAmount}.",
                "Settlement",
                settlement.Id,
                CancellationToken.None);
        }
        catch (Exception ex)
        {
            _logger.LogError(
                ex,
                "Settlement {SettlementId} was paid, " +
                "but farmer notification failed.",
                settlement.Id);
        }

        return Map(settlement);

    }

    private static bool IsKilogramUnit(string unit)
    {
        return unit.Trim().Equals("kg", StringComparison.OrdinalIgnoreCase) ||
               unit.Trim().Equals("kgs", StringComparison.OrdinalIgnoreCase) ||
               unit.Trim().Equals("kilogram", StringComparison.OrdinalIgnoreCase) ||
               unit.Trim().Equals("kilograms", StringComparison.OrdinalIgnoreCase);
    }

    public async Task<IReadOnlyList<SettlementDto>>
        GetAdminSettlementsAsync(
            int? year,
            int? month,
            string? status,
            CancellationToken ct)
    {
        if (year.HasValue &&
            (year < 2020 || year > 2100))
            throw new ArgumentException("Invalid year.");

        if (month.HasValue &&
            (month < 1 || month > 12))
            throw new ArgumentException("Invalid month.");

        var query = SettlementQuery();

        if (year.HasValue)
            query = query.Where(x => x.Year == year.Value);

        if (month.HasValue)
            query = query.Where(x => x.Month == month.Value);

        if (!string.IsNullOrWhiteSpace(status))
        {
            if (!Enum.TryParse<SettlementStatus>(
                    status, true, out var parsedStatus))
                throw new ArgumentException(
                    "Invalid settlement status.");

            query = query.Where(x => x.Status == parsedStatus);
        }

        var rows = await query
            .OrderByDescending(x => x.Year)
            .ThenByDescending(x => x.Month)
            .ThenBy(x => x.Farmer.FarmerCode)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<IReadOnlyList<SettlementDto>>
        GetFarmerSettlementsAsync(
            Guid farmerUserId,
            CancellationToken ct)
    {
        var farmerId = await GetFarmerIdAsync(
            farmerUserId, ct);

        var rows = await SettlementQuery()
            .Where(x => x.FarmerId == farmerId)
            .OrderByDescending(x => x.Year)
            .ThenByDescending(x => x.Month)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<SettlementDto> GetFarmerSettlementAsync(
        Guid farmerUserId,
        Guid settlementId,
        CancellationToken ct)
    {
        var farmerId = await GetFarmerIdAsync(
            farmerUserId, ct);

        var settlement = await SettlementQuery()
            .SingleOrDefaultAsync(
                x => x.Id == settlementId &&
                     x.FarmerId == farmerId,
                ct);

        if (settlement is null)
            throw new KeyNotFoundException(
                "Settlement not found.");

        return Map(settlement);
    }

    public async Task<IReadOnlyList<SettlementDto>>
        GetCollectorSettlementsAsync(
            Guid collectorUserId,
            CancellationToken ct)
    {
        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var rows = await SettlementQuery()
            .Where(x => x.Farmer.CollectorId == collectorId)
            .OrderByDescending(x => x.Year)
            .ThenByDescending(x => x.Month)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<IReadOnlyList<SettlementDto>>
        GetCollectorMonthlySettlementsAsync(
            Guid collectorUserId,
            int year,
            int month,
            CancellationToken ct)
    {
        ValidateSettlementPeriod(year, month);

        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var rows = await SettlementQuery()
            .Where(x =>
                x.Farmer.CollectorId == collectorId &&
                x.Year == year &&
                x.Month == month)
            .OrderBy(x => x.Farmer.User.FullName)
            .ToListAsync(ct);

        return rows.Select(Map).ToList();
    }

    public async Task<SettlementDto> GetCollectorSettlementAsync(
        Guid collectorUserId,
        Guid settlementId,
        CancellationToken ct)
    {
        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var settlement = await SettlementQuery()
            .SingleOrDefaultAsync(x =>
                x.Id == settlementId &&
                x.Farmer.CollectorId == collectorId,
                ct);

        if (settlement is null)
            throw new KeyNotFoundException("Settlement not found.");

        return Map(settlement);
    }

    public async Task<GenerateCollectorSettlementsResultDto>
        GenerateCollectorSettlementsAsync(
            Guid collectorUserId,
            GenerateCollectorSettlementsDto input,
            CancellationToken ct)
    {
        ValidateSettlementPeriod(input.Year, input.Month);

        var collectorId = await GetCollectorIdAsync(
            collectorUserId, ct);

        var start = MonthStartUtc(input.Year, input.Month);
        var end = start.AddMonths(1);

        if (end > DateTime.UtcNow)
        {
            throw new InvalidOperationException(
                "Settlements can only be generated for completed months.");
        }

        var farmers = await _db.Farmers
            .AsNoTracking()
            .Where(x =>
                x.CollectorId == collectorId &&
                x.IsActive &&
                x.User.IsActive)
            .Select(x => new
            {
                x.Id,
                Name = x.User.FullName
            })
            .ToListAsync(ct);

        var result = new GenerateCollectorSettlementsResultDto
        {
            Year = input.Year,
            Month = input.Month
        };

        foreach (var farmer in farmers)
        {
            ct.ThrowIfCancellationRequested();

            try
            {
                var exists = await _db.Settlements
                    .AnyAsync(x =>
                        x.FarmerId == farmer.Id &&
                        x.Year == input.Year &&
                        x.Month == input.Month,
                        ct);

                if (exists)
                {
                    result.SkippedCount++;
                    continue;
                }

                var hasEarnings = await _db.FinancialLedgerEntries
                    .AnyAsync(x =>
                        x.FarmerId == farmer.Id &&
                        x.OccurredAt >= start &&
                        x.OccurredAt < end &&
                        x.TransactionType ==
                            FinancialTransactionType.CollectionEarning &&
                        x.Direction == FinancialDirection.Credit &&
                        x.Amount > 0,
                        ct);

                if (!hasEarnings)
                {
                    result.SkippedCount++;
                    continue;
                }

                await CreateCoreAsync(
                    collectorUserId,
                    new CreateSettlementDto
                    {
                        FarmerId = farmer.Id,
                        Year = input.Year,
                        Month = input.Month,
                        LoanRepaymentAmount = 0m
                    },
                    ct,
                    collectorId);

                result.GeneratedCount++;
            }
            catch (Exception ex)
                when (IsSettlementUniqueViolation(ex))
            {
                result.SkippedCount++;
            }
            catch (InvalidOperationException ex)
            {
                result.FailedCount++;
                result.Errors.Add(new SettlementGenerationErrorDto
                {
                    FarmerId = farmer.Id,
                    FarmerName = farmer.Name,
                    Message = ex.Message
                });
            }
            catch (Exception ex)
                when (IsSerializationFailure(ex))
            {
                result.FailedCount++;
                result.Errors.Add(new SettlementGenerationErrorDto
                {
                    FarmerId = farmer.Id,
                    FarmerName = farmer.Name,
                    Message =
                        "Concurrent financial update. Please retry."
                });
            }
            catch (UnauthorizedAccessException)
            {
                result.FailedCount++;
                result.Errors.Add(new SettlementGenerationErrorDto
                {
                    FarmerId = farmer.Id,
                    FarmerName = farmer.Name,
                    Message =
                        "Farmer is no longer assigned to your account."
                });
            }
            finally
            {
                _db.ChangeTracker.Clear();
            }
        }

        return result;
    }
}
