using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.Recovery;

public sealed class GenerateRecoveryCodesRequest
{
    [Required]
    [MaxLength(100)]
    public string CurrentPassword { get; set; } = string.Empty;
}