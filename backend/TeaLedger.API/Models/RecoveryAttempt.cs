namespace TeaLedger.API.Models;

public sealed class RecoveryAttempt
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public string IdentifierHash { get; set; } = string.Empty;

    public DateTime AttemptedAt { get; set; } = DateTime.UtcNow;
}