
using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.Sync;

public class OfflineCollectionSyncDto
{
    [Required]
    public Guid ClientOperationId { get; set; }

    [Required]
    public Guid RequestId { get; set; }

    [Required]
    public DateTime CollectedAt { get; set; }

    [Range(typeof(decimal), "0.001", "1000000")]
    public decimal GrossWeight { get; set; }

    [Range(typeof(decimal), "0", "1000000")]
    public decimal WaterReduction { get; set; }

    [Range(typeof(decimal), "0", "1000000")]
    public decimal BagWeight { get; set; }

    [Range(typeof(decimal), "0", "1000000")]
    public decimal OtherReduction { get; set; }
}
