
using TeaLedger.API.Models;

namespace TeaLedger.API.DTOs.CollectionRequests;

public sealed class CollectionRequestDto
{
    public Guid Id { get; set; }

    public Guid FarmerId { get; set; }

    public string FarmerName { get; set; }
        = string.Empty;

    public string FarmerCode { get; set; }
        = string.Empty;

    public decimal EstimatedQuantityKg { get; set; }

    public int? NumberOfBags { get; set; }

    public CollectionRequestStatus Status { get; set; }

    public DateTime RequestedAt { get; set; }

    public DateTime? RespondedAt { get; set; }

    public string? CollectorNote { get; set; }

    public Guid? AcceptedByCollectorId { get; set; }

    public string? AcceptedByCollectorName { get; set; }

    public DateTime? AcceptedAt { get; set; }

    public DateTime? CollectedAt { get; set; }

    public decimal? FinalWeightKg { get; set; }

    public Guid? CollectionId { get; set; }
}
