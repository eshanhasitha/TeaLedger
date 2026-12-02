import { apiClient } from './api';
import type {
  TeaCollectionRecord,
  BackendCollectionDto,
  BackendCollectionStatus,
  CollectionQueryFilters,
  CollectionListResponse,
  CollectionRecordStatus,
} from '../types/collection.types';

function mapBackendStatus(status: BackendCollectionStatus): CollectionRecordStatus {
  if (status === 'Pending' || status === 0) return 'Pending sync';
  if (status === 'Cancelled' || status === 2) return 'Needs review';
  return 'Verified';
}

function formatShortDate(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return new Intl.DateTimeFormat('en-GB', {
    day: '2-digit',
    month: 'short',
  }).format(d);
}

function mapDtoToRecord(dto: BackendCollectionDto): TeaCollectionRecord {
  const totalReduction =
    Number(dto.waterReduction || 0) +
    Number(dto.bagWeight || 0) +
    Number(dto.otherReduction || 0);
  const expectedFinal = Number((Number(dto.grossWeight) - totalReduction).toFixed(2));
  const discrepancy = Number(Math.abs(expectedFinal - Number(dto.finalWeight)).toFixed(2));
  const status = discrepancy > 0.05 ? 'Needs review' : mapBackendStatus(dto.status);

  return {
    id: dto.id,
    slipId: `L-${dto.id.slice(0, 4).toUpperCase()}`,
    dateLabel: formatShortDate(dto.collectedAt),
    collectedAtIso: dto.collectedAt,
    farmerId: dto.farmerId,
    farmerName: dto.farmerName,
    farmerCode: dto.farmerCode,
    collectorId: dto.collectorId ?? undefined,
    collectorName: dto.collectorName || 'Estate Collector',
    grossKg: Number(dto.grossWeight),
    reductionsKg: totalReduction > 0 ? -totalReduction : 0,
    finalKg: Number(dto.finalWeight),
    waterReductionKg: Number(dto.waterReduction || 0),
    bagWeightKg: Number(dto.bagWeight || 0),
    otherReductionKg: Number(dto.otherReduction || 0),
    pricePerKg: Number(dto.pricePerKg),
    totalAmountLkr: Number(dto.totalAmount),
    status,
    serverReview:
      status === 'Needs review'
        ? {
            grossKg: Number(dto.grossWeight),
            reductionsKg: -totalReduction,
            finalKg: expectedFinal,
            discrepancyKg: discrepancy,
          }
        : undefined,
  };
}

export const collectionService = {
  /**
   * Fetches collections from GET /api/admin/collections with optional date/farmer/search/status filters.
   */
  async getCollections(filters?: CollectionQueryFilters): Promise<CollectionListResponse> {
    const page = filters?.page ?? 1;
    const pageSize = filters?.pageSize ?? 5;

    const response = await apiClient.get<BackendCollectionDto[]>('/admin/collections', {
      params: {
        from: filters?.from || undefined,
        to: filters?.to || undefined,
        farmerId: filters?.farmerId || undefined,
      },
    });
    let records = (Array.isArray(response) ? response : []).map(mapDtoToRecord);

    if (filters?.search?.trim()) {
      const q = filters.search.toLowerCase().trim();
      records = records.filter(
        (r) =>
          r.slipId.toLowerCase().includes(q) ||
          r.farmerName.toLowerCase().includes(q) ||
          r.collectorName.toLowerCase().includes(q) ||
          (r.farmerCode && r.farmerCode.toLowerCase().includes(q))
      );
    }

    if (filters?.status && filters.status !== 'All') {
      records = records.filter((r) => r.status === filters.status);
    }

    return {
      items: records,
      totalCount: records.length,
      page,
      pageSize,
    };
  },

  /**
   * Accepts the server-recalculated weight and resolves a flagged collection slip.
   * Endpoint: POST /api/collections/{id}/verify-weight
   */
  async acceptServerWeight(record: TeaCollectionRecord): Promise<TeaCollectionRecord> {
    const serverGross = record.serverReview?.grossKg ?? record.grossKg;
    const serverReductions = record.serverReview?.reductionsKg ?? record.reductionsKg;
    const totalReductionAbs = Math.abs(serverReductions);
    const water = record.waterReductionKg ?? Number((totalReductionAbs * 0.6).toFixed(2));
    const bag = record.bagWeightKg ?? Number((totalReductionAbs - water).toFixed(2));

    const dto = await apiClient.post<BackendCollectionDto>(
      `/collections/${record.id}/verify-weight`,
      {
        grossWeight: serverGross,
        waterReduction: water,
        bagWeight: bag,
        otherReduction: record.otherReductionKg ?? 0,
      }
    );
    return mapDtoToRecord(dto);
  },

  /**
   * Exports collections CSV via GET /api/reports/collections/export or client CSV fallback.
   */
  async exportCollectionsCSV(records: TeaCollectionRecord[]): Promise<void> {
    try {
      const csvText = await apiClient.get<string>('/reports/collections/export');
      if (csvText) {
        const blob = new Blob([csvText], { type: 'text/csv;charset=utf-8;' });
        const url = URL.createObjectURL(blob);
        const link = document.createElement('a');
        link.href = url;
        link.setAttribute('download', `TeaLedger_Collections_${new Date().toISOString().split('T')[0]}.csv`);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(url);
        return;
      }
    } catch {
      // Fallback to formatting loaded records when backend export exceeds 100 rows
    }

    const headers = [
      'Slip',
      'Date',
      'Farmer',
      'Collector',
      'Gross (kg)',
      'Reductions (kg)',
      'Final (kg)',
      'Status',
    ];
    const rows = records.map((r) => [
      r.slipId,
      `"${r.dateLabel}"`,
      `"${r.farmerName.replace(/"/g, '""')}"`,
      `"${r.collectorName.replace(/"/g, '""')}"`,
      r.grossKg.toFixed(2),
      r.reductionsKg.toFixed(2),
      r.finalKg.toFixed(2),
      r.status,
    ]);

    const csvContent = [headers.join(','), ...rows.map((row) => row.join(','))].join('\r\n');
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.setAttribute('download', `TeaLedger_Collections_${new Date().toISOString().split('T')[0]}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  },
};
