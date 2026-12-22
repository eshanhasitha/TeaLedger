namespace TeaLedger.API.DTOs.Recovery;

public sealed class GenerateRecoveryCodesResponse
{
    public IReadOnlyList<string> Codes { get; set; }
        = Array.Empty<string>();

    public DateTime GeneratedAt { get; set; }
}