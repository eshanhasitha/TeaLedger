import { apiClient } from './api';
import { collectionService } from './collectionService';
import { collectorService } from './collectorService';
import type {
  AdminDashboardData,
  DailyCollectionTrend,
  DashboardCollectionSlip,
} from '../types/dashboard.types';

interface BackendDashboardSummaryDto {
  generatedAtUtc?: string;
  fromUtc?: string;
  toUtc?: string;
  farmerCount?: number;
  collectorCount?: number;
  collectionCount?: number;
  pendingCollectionCount?: number;
  collectedCollectionCount?: number;
  cancelledCollectionCount?: number;
  totalGrossWeightKg?: number;
  totalFinalWeightKg?: number;
  collectionEarnings?: number;
  materialDeductions?: number;
  loanRepayments?: number;
  loanDisbursements?: number;
  outstandingLoanBalance?: number;
  settlementCount?: number;
  paidSettlementCount?: number;
  draftSettlementCount?: number;
  settlementAmount?: number;
}

interface BackendDailyCollectionMetricDto {
  date: string;
  collectionCount: number;
  finalWeightKg: number;
  earnings: number;
}

interface BackendAdminDashboardResponse {
  generatedAt?: string;
  users?: {
    totalUsers?: number;
    activeUsers?: number;
    inactiveUsers?: number;
    usersByRole?: {
      admins?: number;
      collectors?: number;
      farmers?: number;
    };
  };
  summary?: BackendDashboardSummaryDto;
  dailyCollections?: BackendDailyCollectionMetricDto[];
}

function formatCompactCurrency(amount: number): string {
  if (amount >= 1_000_000) {
    return `${(amount / 1_000_000).toFixed(1)}M`;
  }
  if (amount >= 1_000) {
    return `${Math.round(amount / 1_000)}K`;
  }
  return amount.toLocaleString();
}

function buildLast7DaysTrend(
  dailyCollections: BackendDailyCollectionMetricDto[]
): DailyCollectionTrend[] {
  const byDate = new Map<string, BackendDailyCollectionMetricDto>();
  for (const item of dailyCollections) {
    if (item?.date) {
      byDate.set(item.date.slice(0, 10), item);
    }
  }

  const days: DailyCollectionTrend[] = [];
  const now = new Date();

  for (let offset = 6; offset >= 0; offset -= 1) {
    const d = new Date(now);
    d.setDate(now.getDate() - offset);
    const iso = d.toISOString().slice(0, 10);
    const weekday = new Intl.DateTimeFormat('en-US', { weekday: 'short' }).format(d);
    const dayNum = d.getDate();
    const match = byDate.get(iso);

    days.push({
      day: `${weekday} ${dayNum}`,
      date: iso,
      kg: Math.round(Number(match?.finalWeightKg ?? 0)),
    });
  }

  return days;
}

function isFrontendDashboardShape(val: unknown): val is AdminDashboardData {
  return (
    typeof val === 'object' &&
    val !== null &&
    'stats' in val &&
    typeof (val as AdminDashboardData).stats === 'object' &&
    Array.isArray((val as AdminDashboardData).weeklyTrend)
  );
}

export const EMPTY_DASHBOARD_DATA: AdminDashboardData = {
  stats: {
    collectedTodayKg: 0,
    verifiedSlipsCount: 0,
    openRequestsCount: 0,
    activeCollectorsCount: 0,
    totalCollectorsCount: 0,
    onLeaveCollectorsCount: 0,
    monthlySettlementAmountLkr: 0,
    monthlySettlementFormatted: '0',
    monthlySettlementMonth: new Intl.DateTimeFormat('en-US', { month: 'short' }).format(
      new Date()
    ),
    isSettlementEstimated: true,
  },
  weeklyTrend: buildLast7DaysTrend([]),
  openRequests: [],
  recentCollections: [],
  totalCollectionsCount: 0,
};

export const dashboardService = {
  /**
   * Fetches the complete admin dashboard overview data.
   * Endpoint: GET /api/admin/dashboard
   */
  async getDashboardData(): Promise<AdminDashboardData> {
    const [dashboardRes, collectionsRes, collectorsRes] = await Promise.allSettled([
      apiClient.get<BackendAdminDashboardResponse | AdminDashboardData>('/admin/dashboard'),
      collectionService.getCollections({ page: 1, pageSize: 5 }),
      collectorService.getCollectors(),
    ]);

    if (dashboardRes.status === 'rejected') {
      throw dashboardRes.reason;
    }

    const raw = dashboardRes.value;
    if (isFrontendDashboardShape(raw)) {
      return raw;
    }

    const summary = raw.summary ?? {};
    const dailyList = Array.isArray(raw.dailyCollections) ? raw.dailyCollections : [];
    const todayIso = new Date().toISOString().slice(0, 10);
    const todayMetric = dailyList.find((d) => d.date?.slice(0, 10) === todayIso);

    const collectorsList =
      collectorsRes.status === 'fulfilled' ? collectorsRes.value : [];
    const totalCollectors =
      collectorsList.length > 0
        ? collectorsList.length
        : (raw.users?.usersByRole?.collectors ?? summary.collectorCount ?? 0);
    const activeCollectors =
      collectorsList.length > 0
        ? collectorsList.filter((c) => c.status === 'Active').length
        : (summary.collectorCount ?? totalCollectors);
    const onLeaveCollectors = Math.max(0, totalCollectors - activeCollectors);

    const settlementLkr = Number(
      summary.settlementAmount && summary.settlementAmount > 0
        ? summary.settlementAmount
        : (summary.collectionEarnings ?? 0)
    );
    const currentMonthShort = new Intl.DateTimeFormat('en-US', {
      month: 'short',
    }).format(new Date());

    const recentCollections: DashboardCollectionSlip[] =
      collectionsRes.status === 'fulfilled'
        ? collectionsRes.value.items.slice(0, 5).map((c) => ({
            id: c.slipId,
            farmerName: c.farmerName,
            collectorName: c.collectorName,
            grossKg: c.grossKg,
            reductionsKg: c.reductionsKg,
            finalKg: c.finalKg,
            status:
              c.status === 'Pending sync' || c.status === 'Needs review'
                ? c.status
                : 'Verified',
            createdAt: c.dateLabel,
          }))
        : [];

    const totalCollectionsCount =
      collectionsRes.status === 'fulfilled'
        ? collectionsRes.value.totalCount
        : (summary.collectionCount ?? recentCollections.length);

    return {
      stats: {
        collectedTodayKg: Number(todayMetric?.finalWeightKg ?? summary.totalFinalWeightKg ?? 0),
        verifiedSlipsCount: Number(
          todayMetric?.collectionCount ?? summary.collectedCollectionCount ?? 0
        ),
        openRequestsCount: Number(summary.pendingCollectionCount ?? 0),
        activeCollectorsCount: activeCollectors,
        totalCollectorsCount: totalCollectors,
        onLeaveCollectorsCount: onLeaveCollectors,
        monthlySettlementAmountLkr: settlementLkr,
        monthlySettlementFormatted: formatCompactCurrency(settlementLkr),
        monthlySettlementMonth: currentMonthShort,
        isSettlementEstimated:
          (summary.draftSettlementCount ?? 0) > 0 || (summary.paidSettlementCount ?? 0) === 0,
      },
      weeklyTrend: buildLast7DaysTrend(dailyList),
      openRequests: [],
      recentCollections,
      totalCollectionsCount,
    };
  },

  /**
   * Generates and downloads the collections CSV summary report.
   * Target endpoint: GET /api/reports/collections/export
   */
  async exportCollectionsReport(data: AdminDashboardData = EMPTY_DASHBOARD_DATA): Promise<void> {
    try {
      const csvText = await apiClient.get<string>('/reports/collections/export');
      if (csvText) {
        const blob = new Blob([csvText], { type: 'text/csv;charset=utf-8;' });
        const url = URL.createObjectURL(blob);
        const link = document.createElement('a');
        link.setAttribute('href', url);
        link.setAttribute(
          'download',
          `tealedger_collections_report_${new Date().toISOString().split('T')[0]}.csv`
        );
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(url);
        return;
      }
    } catch (err: unknown) {
      console.warn('Backend export failed, falling back to loaded rows CSV:', err);
    }

    // Local CSV generation fallback
    const headers = ['Slip ID', 'Farmer Name', 'Collector Name', 'Gross Weight (kg)', 'Reductions (kg)', 'Final Weight (kg)', 'Status'];
    const rows = data.recentCollections.map((c) => [
      c.id,
      `"${c.farmerName}"`,
      `"${c.collectorName}"`,
      c.grossKg.toFixed(2),
      c.reductionsKg.toFixed(2),
      c.finalKg.toFixed(2),
      c.status,
    ]);

    const csvContent = [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.setAttribute('href', url);
    link.setAttribute('download', `tealedger_collections_report_${new Date().toISOString().split('T')[0]}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  },
};
