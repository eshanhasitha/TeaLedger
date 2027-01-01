namespace TeaLedger.API.Models;

public enum LoanRepaymentMethod
{
    Cash = 1,
    TeaProceeds = 2
}

public sealed class LoanRepayment
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid LoanId { get; set; }

    public decimal Amount { get; set; }

    public LoanRepaymentMethod PaymentMethod { get; set; } =
        LoanRepaymentMethod.Cash;

    // Tea proceeds are only repaid after the corresponding settlement has
    // enough net earnings. Cash repayments are applied immediately.
    public bool IsAppliedToSettlement { get; set; } = true;

    public DateTime PaidAt { get; set; } = DateTime.UtcNow;

    public Guid RecordedByUserId { get; set; }

    public string? Reference { get; set; }

    public string? Notes { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Loan Loan { get; set; } = null!;
    public FinancialLedgerEntry? LedgerEntry { get; set; }
}
