using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.Farmers;

public sealed class CreateFarmerAccountRequest
{
    [Required]
    [StringLength(100, MinimumLength = 2)]
    public string FullName { get; set; } = string.Empty;

    [Required]
    [StringLength(25)]
    public string PhoneNumber { get; set; } = string.Empty;

    [Required]
    [StringLength(100, MinimumLength = 8)]
    public string Password { get; set; } = string.Empty;

    [Required]
    [Compare(nameof(Password))]
    public string ConfirmPassword { get; set; } = string.Empty;

    [Required]
    [StringLength(30, MinimumLength = 3)]
    public string FarmerCode { get; set; } = string.Empty;

    [Required]
    [StringLength(250, MinimumLength = 5)]
    public string Address { get; set; } = string.Empty;

    [Range(0.01, 100000)]
    public decimal FarmSizeHectares { get; set; }

    // Required for Admin account creation.
    // Ignored for Collector account creation.
    public Guid? CollectorId { get; set; }

    public bool IsActive { get; set; } = true;
}