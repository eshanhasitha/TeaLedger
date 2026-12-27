using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.Recovery;

public sealed class RecoveryResetRequest
{
    [Required]
    [MaxLength(32)]
    public string PhoneNumber { get; set; } = string.Empty;

    [Required]
    [MaxLength(64)]
    public string RecoveryCode { get; set; } = string.Empty;

    [Required]
    [StringLength(100, MinimumLength = 8)]
    public string NewPassword { get; set; } = string.Empty;

    [Required]
    [Compare(nameof(NewPassword))]
    public string ConfirmNewPassword { get; set; } = string.Empty;
}