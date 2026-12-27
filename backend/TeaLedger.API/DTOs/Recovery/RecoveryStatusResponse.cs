namespace TeaLedger.API.DTOs.Recovery;

public sealed class RecoveryStatusResponse
{
    public bool IsConfigured { get; set; }

    public int RemainingCodes { get; set; }
}