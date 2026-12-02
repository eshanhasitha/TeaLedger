import { apiClient } from './api';
import type {
  AdminDeductionRecord,
  BackendDeductionDto,
  CreateDeductionPayload,
  DeductionFilterCategory,
  DeductionListResponse,
  DeductionSummaryData,
} from '../types/deduction.types';

function formatDate(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return new Intl.DateTimeFormat('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  }).format(d);
}

function mapCategoryEnumValue(categoryLabel: string): number {
  const lower = categoryLabel.toLowerCase();
  if (lower.includes('material') || lower.includes('fertilizer')) return 1;
  if (lower.includes('dolomite')) return 2;
  if (lower.includes('tea') || lower.includes('bag')) return 3;
  if (lower.includes('transport')) return 4;
  return 5;
}

function mapDtoToDeduction(dto: BackendDeductionDto): AdminDeductionRecord {
  const normalizedCategory =
    dto.category === 'Fertilizer' || dto.category === 'Dolomite' || dto.category === 'TeaBags'
      ? 'Materials'
      : dto.category;

  return {
    id: dto.id,
    deductionCode: `D-${dto.id.slice(0, 4).toUpperCase()}`,
    farmerId: dto.farmerId,
    farmerName: dto.farmerName,
    farmerCode: dto.farmerCode,
    collectorId: dto.collectorId,
    category: normalizedCategory,
    description: dto.description,
    quantity: Number(dto.quantity),
    unit: dto.unit,
    unitPrice: Number(dto.unitPrice),
    amount: Number(dto.amount),
    occurredAtIso: dto.occurredAt,
    occurredAtLabel: formatDate(dto.occurredAt),
    postedBy: dto.collectorId ? 'Collector' : 'Admin',
    status: 'Posted',
    notes: dto.notes ?? undefined,
  };
}

export const deductionService = {
  /**
   * Fetches all deductions for admin review via GET /api/deductions/admin.
   */
  async getAdminDeductions(filters?: {
    search?: string;
    category?: DeductionFilterCategory;
    farmerId?: string;
    collectorId?: string;
    from?: string;
    to?: string;
  }): Promise<DeductionListResponse> {
    const response = await apiClient.get<BackendDeductionDto[]>('/deductions/admin', {
      params: {
        farmerId: filters?.farmerId || undefined,
        collectorId: filters?.collectorId || undefined,
        from: filters?.from || undefined,
        to: filters?.to || undefined,
      },
    });
    let items = (Array.isArray(response) ? response : []).map(mapDtoToDeduction);

    if (filters?.search?.trim()) {
      const q = filters.search.toLowerCase().trim();
      items = items.filter(
        (d) =>
          d.deductionCode.toLowerCase().includes(q) ||
          d.farmerName.toLowerCase().includes(q) ||
          d.category.toLowerCase().includes(q) ||
          d.description.toLowerCase().includes(q)
      );
    }

    if (filters?.category && filters.category !== 'All') {
      items = items.filter((d) => {
        if (filters.category === 'Other') {
          return d.category !== 'Materials' && d.category !== 'Loan repayment';
        }
        return d.category === filters.category;
      });
    }

    return {
      items,
      totalCount: items.length,
    };
  },

  /**
   * Posts a new deduction via POST /api/deductions/farmers/{farmerId}.
   */
  async createDeduction(payload: CreateDeductionPayload): Promise<AdminDeductionRecord> {
    const dto = await apiClient.post<BackendDeductionDto>(
      `/deductions/farmers/${payload.farmerId}`,
      {
        category: mapCategoryEnumValue(payload.categoryLabel),
        description: payload.reason?.trim() || payload.categoryLabel,
        quantity: 1,
        unit: 'entry',
        unitPrice: payload.amount,
        occurredAt: new Date(payload.occurredAt).toISOString(),
        notes: payload.reason?.trim() || undefined,
      }
    );
    return mapDtoToDeduction(dto);
  },

  /**
   * Fetches deduction totals & category summary via GET /api/deductions/admin/summary.
   */
  async getAdminSummary(from: string, to: string): Promise<DeductionSummaryData> {
    return apiClient.get<DeductionSummaryData>('/deductions/admin/summary', {
      params: { from, to },
    });
  },
};
