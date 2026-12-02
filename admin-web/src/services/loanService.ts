import { apiClient } from './api';
import { farmerService } from './farmerService';
import type {
  AdminLoanRecord,
  BackendLoanDto,
  CreateLoanPayload,
  LoanRecordStatus,
  LoansOverviewResponse,
} from '../types/loan.types';

function formatMillions(amount: number): string {
  if (amount >= 1_000_000) {
    return `${(amount / 1_000_000).toFixed(1)}M`;
  }
  if (amount >= 1_000) {
    return `${(amount / 1_000).toFixed(0)}K`;
  }
  return amount.toLocaleString();
}

function mapLoanStatus(status: string | number, outstanding: number): LoanRecordStatus {
  if (outstanding <= 0 || status === 'Closed' || status === 2) return 'Repaid';
  if (status === 'Cancelled' || status === 3) return 'Cancelled';
  return 'Active';
}

function formatNextRepayment(issuedAtIso: string, status: LoanRecordStatus): string {
  if (status === 'Repaid' || status === 'Closed' || status === 'Cancelled') return '—';
  const d = new Date(issuedAtIso);
  if (Number.isNaN(d.getTime())) return '—';
  d.setMonth(d.getMonth() + 1);
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(d);
}

function mapDtoToLoan(dto: BackendLoanDto): AdminLoanRecord {
  const outstanding = Number(dto.outstandingBalance);
  const mappedStatus = mapLoanStatus(dto.status, outstanding);
  return {
    id: dto.id,
    loanCode: `A-${dto.id.slice(0, 3).toUpperCase()}`,
    farmerId: dto.farmerId,
    farmerName: dto.farmerName,
    farmerCode: dto.farmerCode,
    collectorId: dto.collectorId,
    principalAmount: Number(dto.principalAmount),
    totalRepaid: Number(dto.totalRepaid),
    outstandingBalance: outstanding,
    nextRepaymentLabel: formatNextRepayment(dto.issuedAt, mappedStatus),
    issuedAtIso: dto.issuedAt,
    status: mappedStatus,
    notes: dto.notes ?? undefined,
  };
}

export const loanService = {
  /**
   * Fetches all admin loans via GET /api/loans/admin and total farmers count.
   */
  async getAdminLoans(filters?: {
    farmerId?: string;
    collectorId?: string;
  }): Promise<LoansOverviewResponse> {
    const [response, farmersRes] = await Promise.all([
      apiClient.get<BackendLoanDto[]>('/loans/admin', {
        params: {
          farmerId: filters?.farmerId || undefined,
          collectorId: filters?.collectorId || undefined,
        },
      }),
      farmerService.getFarmers({ page: 1, pageSize: 1 }).catch(() => ({
        items: [],
        total: 0,
        page: 1,
        pageSize: 1,
      })),
    ]);

    const items = (Array.isArray(response) ? response : []).map(mapDtoToLoan);
    const activeCount = items.filter((l) => l.status === 'Active' || l.status === 'Overdue').length;
    const outstandingSum = items.reduce((sum, l) => sum + l.outstandingBalance, 0);
    const repaidSum = items.reduce((sum, l) => sum + l.totalRepaid, 0);

    return {
      items,
      activeLoansCount: activeCount,
      totalFarmersCount: farmersRes.total,
      outstandingTotalLkr: outstandingSum,
      outstandingFormatted: formatMillions(outstandingSum),
      repaidThisMonthLkr: repaidSum,
      repaidThisMonthFormatted: formatMillions(repaidSum),
      asOfLabel: new Intl.DateTimeFormat('en-GB', {
        day: 'numeric',
        month: 'short',
        year: 'numeric',
      }).format(new Date()),
      totalCount: items.length,
    };
  },

  /**
   * Issues a new farmer loan via POST /api/loans/farmers/{farmerId}.
   */
  async createLoan(payload: CreateLoanPayload): Promise<AdminLoanRecord> {
    const dto = await apiClient.post<BackendLoanDto>(`/loans/farmers/${payload.farmerId}`, {
      principalAmount: payload.principalAmount,
      issuedAt: payload.issuedAt || new Date().toISOString(),
      notes: payload.notes,
    });
    return mapDtoToLoan(dto);
  },
};
