namespace TeaLedger.API.Models;

public enum UserRole
{
    Admin,
    Farmer,
    Collector
}

public class User
{
    public Guid Id { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string PhoneNumber { get; set; } = string.Empty;

    public string PasswordHash { get; set; } = string.Empty;

    public UserRole Role { get; set; }

    public bool IsActive { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public Farmer? Farmer { get; set; }

    public Collector? Collector { get; set; }
    public Guid SecurityStamp { get; set; } = Guid.NewGuid();

    public ICollection<RecoveryCode> RecoveryCodes { get; set; }
        = new List<RecoveryCode>();
}
