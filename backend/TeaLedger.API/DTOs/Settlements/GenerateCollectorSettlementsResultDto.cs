namespace TeaLedger.API.DTOs.Settlements;

public sealed class GenerateCollectorSettlementsResultDto
{
    public int Year { get; set; }

    public int Month { get; set; }

    public int GeneratedCount { get; set; }

    public int SkippedCount { get; set; }

    public int FailedCount { get; set; }

    public List<SettlementGenerationErrorDto> Errors { get; set; }
        = new();
}

public sealed class SettlementGenerationErrorDto
{
    public Guid FarmerId { get; set; }

    public string FarmerName { get; set; } = string.Empty;

    public string Message { get; set; } = string.Empty;
}
