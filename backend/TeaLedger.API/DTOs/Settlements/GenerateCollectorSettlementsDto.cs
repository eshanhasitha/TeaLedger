using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.Settlements;

public sealed class GenerateCollectorSettlementsDto
{
    [Range(2020, 2100)]
    public int Year { get; set; }

    [Range(1, 12)]
    public int Month { get; set; }
}
