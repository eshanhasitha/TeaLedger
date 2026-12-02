import { apiClient } from './api';
import type {
  AuditLogCategory,
  AuditLogEntry,
  AuditLogItemCategory,
  AuditLogListResponse,
  AuditLogQueryParams,
  BackendActivityLogDto,
} from '../types/activityLog.types';

function inferCategory(entityType: string, action: string): AuditLogItemCategory {
  const lower = `${entityType} ${action}`.toLowerCase();
  if (lower.includes('price')) return 'Prices';
  if (lower.includes('settlement') || lower.includes('deduction')) return 'Settlements';
  if (lower.includes('collection') || lower.includes('weight')) return 'Collections';
  return 'Accounts';
}

function formatLogTime(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  const datePart = new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(d);
  const timePart = new Intl.DateTimeFormat('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  }).format(d);
  return `${datePart}, ${timePart}`;
}

function mapDtoToEntry(dto: BackendActivityLogDto): AuditLogEntry {
  return {
    id: dto.id,
    timeLabel: formatLogTime(dto.occurredAt),
    occurredAtIso: dto.occurredAt,
    userName: dto.actorName || dto.userName || 'System Admin',
    action: dto.action,
    recordLabel:
      dto.recordLabel ||
      (dto.entityId ? `${dto.entityType} ${dto.entityId.slice(0, 6)}` : dto.entityType),
    details: dto.details || '—',
    category: inferCategory(dto.entityType, dto.action),
  };
}

function filterLogs(
  logs: AuditLogEntry[],
  search: string,
  category: AuditLogCategory
): AuditLogEntry[] {
  const query = search.trim().toLowerCase();
  return logs.filter((entry) => {
    const matchesCategory = category === 'All' || entry.category === category;
    if (!matchesCategory) return false;
    if (!query) return true;
    return (
      entry.userName.toLowerCase().includes(query) ||
      entry.recordLabel.toLowerCase().includes(query) ||
      entry.action.toLowerCase().includes(query) ||
      entry.details.toLowerCase().includes(query)
    );
  });
}

export const activityLogService = {
  async getAuditLogs(params: AuditLogQueryParams = {}): Promise<AuditLogListResponse> {
    const search = params.search ?? '';
    const category = params.category ?? 'All';
    const page = params.page ?? 1;
    const pageSize = params.pageSize ?? 5;

    const response = await apiClient.get<
      | { items?: BackendActivityLogDto[]; totalCount?: number }
      | BackendActivityLogDto[]
    >('/admin/activity-logs', {
      params: {
        search: search.trim() || undefined,
        category: category === 'All' ? undefined : category,
        page,
        pageSize,
      },
    });

    if (Array.isArray(response)) {
      const mapped = response.map(mapDtoToEntry);
      const filtered = filterLogs(mapped, search, category);
      return {
        items: filtered.slice((page - 1) * pageSize, page * pageSize),
        totalCount: filtered.length,
      };
    }

    const mapped = Array.isArray(response?.items) ? response.items.map(mapDtoToEntry) : [];
    return {
      items: mapped,
      totalCount: typeof response?.totalCount === 'number' ? response.totalCount : mapped.length,
    };
  },

  exportAuditLogsCSV(entries: AuditLogEntry[]): void {
    const header = ['Time', 'User', 'Action', 'Record', 'Details', 'Category'];
    const escapeCell = (val: string) => `"${val.replace(/"/g, '""')}"`;

    const lines = [
      header.map(escapeCell).join(','),
      ...entries.map((row) =>
        [row.timeLabel, row.userName, row.action, row.recordLabel, row.details, row.category]
          .map(escapeCell)
          .join(',')
      ),
    ];

    const blob = new Blob([lines.join('\n')], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = `audit-log-${new Date().toISOString().slice(0, 10)}.csv`;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  },
};
