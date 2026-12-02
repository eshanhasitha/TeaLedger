import { apiClient } from './api';
import type {
  TeaCollector,
  CollectorFormData,
  CollectorStatus,
  AssignedSmallholder,
  RecentScaleLog,
  CollectorRoutePerformance,
  BackendCollectorDto,
  BackendCollectorPagedResponse,
  UpdateCollectorApiPayload,
  CollectorQueryFilters,
  CollectorListResponse,
} from '../types/collector.types';

function mapBackendDtoToCollector(dto: BackendCollectorDto): TeaCollector {
  return {
    id: dto.id,
    collectorCode: dto.collectorCode,
    fullName: dto.fullName,
    nicNumber: 'N/A',
    phoneNumber: dto.phoneNumber,
    email: `${dto.collectorCode.toLowerCase()}@tealedger.lk`,
    assignedRoute: dto.address || 'Assigned Estate Route',
    assignedDivision: dto.address || 'Central Division',
    address: dto.address ?? undefined,
    activeFarmersCount: 0,
    todayIntakeKg: 0,
    status: dto.isActive ? 'Active' : 'On Leave',
    syncStatus: dto.isActive ? 'Synced' : 'No data',
    registeredDate: dto.createdAt.split('T')[0],
    vehicleNumber: 'Assigned Fleet',
    scaleDeviceId: `DIGI-${dto.collectorCode}`,
    batteryLevel: dto.isActive ? 95 : 0,
    scaleStatus: dto.isActive ? 'Online' : 'Offline',
  };
}

export const collectorService = {
  /**
   * Fetches paginated collectors from GET /api/admin/collectors with search and status filters.
   */
  async getCollectorsList(filters?: CollectorQueryFilters): Promise<CollectorListResponse> {
    const page = filters?.page ?? 1;
    const pageSize = filters?.pageSize ?? 4;

    const isActiveParam =
      filters?.status === 'Active'
        ? true
        : filters?.status === 'On Leave' || filters?.status === 'Inactive'
        ? false
        : undefined;

    const response = await apiClient.get<BackendCollectorPagedResponse>('/admin/collectors', {
      params: {
        page,
        pageSize,
        search: filters?.search?.trim() || undefined,
        area: filters?.area || undefined,
        isActive: isActiveParam,
      },
    });

    const rawItems = Array.isArray(response?.items) ? response.items : [];
    return {
      items: rawItems.map(mapBackendDtoToCollector),
      totalCount: typeof response?.totalCount === 'number' ? response.totalCount : rawItems.length,
      page: response?.page ?? page,
      pageSize: response?.pageSize ?? pageSize,
    };
  },

  async getCollectors(): Promise<TeaCollector[]> {
    const res = await this.getCollectorsList({ page: 1, pageSize: 100 });
    return res.items;
  },

  /**
   * Fetches a single collector by ID via GET /api/admin/collectors/{id}.
   */
  async getCollectorById(id: string): Promise<TeaCollector | null> {
    const dto = await apiClient.get<BackendCollectorDto>(`/admin/collectors/${id}`);
    return mapBackendDtoToCollector(dto);
  },

  /**
   * Registers a new collector via POST /api/admin/collectors.
   */
  async createCollector(
    data: CollectorFormData & { password?: string; address?: string; area?: string }
  ): Promise<TeaCollector> {
    const dto = await apiClient.post<BackendCollectorDto>('/admin/collectors', {
      fullName: data.fullName.trim(),
      phoneNumber: data.phoneNumber.trim(),
      password: data.password || 'TeaLedger@123',
      address: data.address || data.assignedRoute,
      area: data.area || data.assignedDivision,
    });
    return mapBackendDtoToCollector(dto);
  },

  /**
   * Updates an existing collector via PUT /api/admin/collectors/{id}.
   */
  async updateCollector(id: string, data: UpdateCollectorApiPayload): Promise<TeaCollector> {
    const dto = await apiClient.put<BackendCollectorDto>(`/admin/collectors/${id}`, data);
    return mapBackendDtoToCollector(dto);
  },

  /**
   * Updates collector active/inactive status via PATCH /api/admin/collectors/{id}/status.
   */
  async updateCollectorStatus(id: string, newStatus: CollectorStatus): Promise<TeaCollector> {
    await apiClient.patch<{ collectorId: string; isActive: boolean; message: string }>(
      `/admin/collectors/${id}/status`,
      { isActive: newStatus === 'Active' }
    );
    const updated = await this.getCollectorById(id).catch(() => null);
    if (updated) return updated;
    return {
      id,
      collectorCode: id,
      fullName: 'Collector',
      nicNumber: 'N/A',
      phoneNumber: '',
      email: '',
      assignedRoute: '',
      assignedDivision: '',
      activeFarmersCount: 0,
      todayIntakeKg: 0,
      registeredDate: '',
      vehicleNumber: '',
      scaleDeviceId: '',
      status: newStatus,
      syncStatus: newStatus === 'Active' ? 'Synced' : 'No data',
      scaleStatus: newStatus === 'Active' ? 'Online' : 'Offline',
    };
  },

  getAssignedSmallholdersSync(_collectorId: string): AssignedSmallholder[] {
    void _collectorId;
    return [];
  },

  getCollectorScaleLogsSync(_collectorId: string): RecentScaleLog[] {
    void _collectorId;
    return [];
  },

  getRoutePerformanceSync(_collectorId: string): CollectorRoutePerformance {
    void _collectorId;
    return {
      monthlyIntakeTons: 0,
      onTimeIntakeRate: 0,
      routeCoveragePercentage: 0,
      fuelEfficiencyKmPerL: 0,
    };
  },

  async getAssignedSmallholders(collectorId: string): Promise<AssignedSmallholder[]> {
    return Promise.resolve(this.getAssignedSmallholdersSync(collectorId));
  },

  async getCollectorScaleLogs(collectorId: string): Promise<RecentScaleLog[]> {
    return Promise.resolve(this.getCollectorScaleLogsSync(collectorId));
  },

  async getRoutePerformance(collectorId: string): Promise<CollectorRoutePerformance> {
    return Promise.resolve(this.getRoutePerformanceSync(collectorId));
  },

  exportRouteRosterCSV(collectors: TeaCollector[]): void {
    const headers = [
      'Collector ID',
      'Full Name',
      'NIC Number',
      'Phone',
      'Email',
      'Assigned Route',
      'Division',
      'Assigned Farmers',
      'Today Intake (kg)',
      'Scale Device ID',
      'Vehicle Number',
      'Status',
      'Registered Date',
    ];

    const rows = collectors.map((c) => [
      c.collectorCode || c.id,
      `"${c.fullName.replace(/"/g, '""')}"`,
      c.nicNumber,
      c.phoneNumber,
      c.email,
      `"${c.assignedRoute.replace(/"/g, '""')}"`,
      `"${c.assignedDivision.replace(/"/g, '""')}"`,
      c.activeFarmersCount,
      c.todayIntakeKg,
      c.scaleDeviceId,
      `"${c.vehicleNumber.replace(/"/g, '""')}"`,
      c.status,
      c.registeredDate,
    ]);

    const csvContent = [headers.join(','), ...rows.map((r) => r.join(','))].join('\r\n');
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.setAttribute('download', `TeaLedger_Collectors_Roster_${new Date().toISOString().split('T')[0]}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  },
};
