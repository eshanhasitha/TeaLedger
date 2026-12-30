namespace TeaLedger.API.DTOs.Reports;

public sealed record DailyCollectionSummaryDto(
    DateOnly Date,
    decimal TotalWeightKg
);

public sealed record MonthlyCollectionSummaryDto(
    int Year,
    int Month,
    decimal TotalWeightKg
);

public sealed record FarmerCollectionSummaryDto(
    Guid FarmerId,
    string FarmerName,
    decimal TotalWeightKg,
    int CollectionCount
);

public sealed record FarmerOutstandingLoanDto(
    Guid FarmerId,
    string FarmerName,
    decimal OutstandingBalance,
    int ActiveLoanCount
);

public sealed record CollectorReportSummaryDto(
    DateOnly ReportDate,
    decimal CollectedTodayKg,
    decimal CollectedThisMonthKg,
    decimal CollectedPreviousMonthKg,
    IReadOnlyList<DailyCollectionSummaryDto> DailyCollections,
    IReadOnlyList<MonthlyCollectionSummaryDto> MonthlyCollections,
    IReadOnlyList<FarmerCollectionSummaryDto> FarmerCollections,
    IReadOnlyList<FarmerOutstandingLoanDto> OutstandingLoans
);
