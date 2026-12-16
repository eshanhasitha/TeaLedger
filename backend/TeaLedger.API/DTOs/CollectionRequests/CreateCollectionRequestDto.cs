
using System.ComponentModel.DataAnnotations;

namespace TeaLedger.API.DTOs.CollectionRequests;

public sealed class CreateCollectionRequestDto
{
    [Range(typeof(decimal), "0.01", "10000")]
    public decimal EstimatedQuantityKg { get; set; }

    [Range(1, 1000)]
    public int? NumberOfBags { get; set; }
}