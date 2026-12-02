import { apiClient } from './api';
import { settlementService } from './settlementService';
import type {
  BackendCollectionReportRow,
  BackendDeductionReportRow,
  BackendEarningsReportRow,
  BackendPagedReport,
  ReportAreaOption,
  ReportCardType,
  ReportExportFormat,
  ReportExportRecord,
  ReportPeriodOption,
} from '../types/report.types';

let recentExportsStore: ReportExportRecord[] = [];

const REPORT_TITLES: Record<ReportCardType, string> = {
  collections: 'Collections summary',
  'farmer-statement': 'Farmer statement',
  settlement: 'Settlement report',
  'loan-outstanding': 'Loan outstanding',
};

function getPeriodDateRange(period: ReportPeriodOption): {
  from?: string;
  to?: string;
  year?: number;
  month?: number;
} {
  switch (period) {
    case 'October 2026':
      return { from: '2026-10-01', to: '2026-10-31', year: 2026, month: 10 };
    case 'September 2026':
      return { from: '2026-09-01', to: '2026-09-30', year: 2026, month: 9 };
    case 'August 2026':
      return { from: '2026-08-01', to: '2026-08-31', year: 2026, month: 8 };
    case 'All dates':
    default:
      return {};
  }
}

function formatNowShort(): string {
  const now = new Date();
  const datePart = new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
  }).format(now);
  const timePart = new Intl.DateTimeFormat('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  }).format(now);
  return `${datePart}, ${timePart}`;
}

export function triggerCsvDownload(fileName: string, csvContent: string): void {
  const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = fileName;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

export const reportService = {
  getRecentExports(): ReportExportRecord[] {
    return [...recentExportsStore];
  },

  async getCollectionsReport(params?: {
    from?: string;
    to?: string;
    farmerId?: string;
    collectorId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<BackendPagedReport<BackendCollectionReportRow>> {
    return apiClient.get<BackendPagedReport<BackendCollectionReportRow>>('/reports/collections', {
      params,
    });
  },

  async getEarningsReport(params?: {
    from?: string;
    to?: string;
    farmerId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<BackendPagedReport<BackendEarningsReportRow>> {
    return apiClient.get<BackendPagedReport<BackendEarningsReportRow>>('/reports/earnings', {
      params,
    });
  },

  async getDeductionsReport(params?: {
    from?: string;
    to?: string;
    farmerId?: string;
    page?: number;
    pageSize?: number;
  }): Promise<BackendPagedReport<BackendDeductionReportRow>> {
    return apiClient.get<BackendPagedReport<BackendDeductionReportRow>>('/reports/deductions', {
      params,
    });
  },

  async generateReport(options: {
    reportType: ReportCardType;
    period: ReportPeriodOption;
    area: ReportAreaOption;
    format: ReportExportFormat;
  }): Promise<ReportExportRecord> {
    const { reportType, period, area, format } = options;
    const range = getPeriodDateRange(period);
    const id = `exp-${Date.now()}`;
    const reportName = REPORT_TITLES[reportType];

    let csvContent: string | undefined;

    if (reportType === 'collections') {
      csvContent = await apiClient.get<string>('/reports/collections/export', {
        params: { from: range.from, to: range.to },
      });
      if (csvContent) {
        triggerCsvDownload('collections-report.csv', csvContent);
      }
    } else if (reportType === 'farmer-statement') {
      csvContent = await apiClient.get<string>('/reports/earnings/export', {
        params: { from: range.from, to: range.to },
      });
      if (csvContent) {
        triggerCsvDownload('earnings-report.csv', csvContent);
      }
    } else if (reportType === 'loan-outstanding') {
      csvContent = await apiClient.get<string>('/reports/deductions/export', {
        params: { from: range.from, to: range.to },
      });
      if (csvContent) {
        triggerCsvDownload('deductions-report.csv', csvContent);
      }
    } else {
      const history = await settlementService.getMonthlySettlements({
        year: range.year,
        month: range.month,
      });
      settlementService.exportSettlementsCSV(history.items);
    }

    const record: ReportExportRecord = {
      id,
      reportName,
      periodLabel: period,
      areaLabel: area,
      format,
      generatedLabel: formatNowShort(),
      status: 'Ready',
      reportType,
      csvContent,
    };

    recentExportsStore = [record, ...recentExportsStore];
    return record;
  },

  downloadRecord(record: ReportExportRecord): void {
    if (!record.csvContent) return;
    triggerCsvDownload(
      `${record.reportType}-${record.periodLabel.toLowerCase().replace(/\s+/g, '-')}.csv`,
      record.csvContent
    );
  },
};
