import { apiClient } from './api';
import type {
  BackendFarmerDto,
  BackendFarmerListResponse,
  CreateFarmerPayload,
  Farmer,
  FarmerFilters,
  FarmerListResponse,
  FarmerStatus,
} from '../types/farmer.types';

interface RegisterUserResponse {
  userId: string;
  fullName: string;
  phoneNumber: string;
  role: string;
  isActive: boolean;
}

function mapDtoToFarmer(dto: BackendFarmerDto): Farmer {
  return {
    id: dto.farmerId,
    userId: dto.userId,
    code: dto.farmerCode || dto.farmerId.slice(0, 8),
    name: dto.fullName,
    phone: dto.phoneNumber,
    area: dto.address,
    division: dto.address,
    teaLandAcreage: Number(dto.farmSizeHectares ?? 0),
    status: dto.isActive ? 'Active' : 'Inactive',
    joinedDate: dto.createdAt,
  };
}

export const farmerService = {
  /**
   * Fetches the paginated list of farmers with optional search and active filters.
   * Endpoint: GET /api/admin/farmers
   */
  async getFarmers(filters?: FarmerFilters): Promise<FarmerListResponse> {
    const isActiveParam =
      filters?.status === 'Active'
        ? true
        : filters?.status === 'Inactive' || filters?.status === 'Suspended'
        ? false
        : undefined;

    const response = await apiClient.get<BackendFarmerListResponse>('/admin/farmers', {
      params: {
        search: filters?.search?.trim() || undefined,
        isActive: isActiveParam,
        page: filters?.page ?? 1,
        pageSize: filters?.pageSize ?? 5,
      },
    });

    const rawItems = Array.isArray(response?.items) ? response.items : [];
    return {
      items: rawItems.map(mapDtoToFarmer),
      total: typeof response?.totalCount === 'number' ? response.totalCount : rawItems.length,
      page: response?.page ?? filters?.page ?? 1,
      pageSize: response?.pageSize ?? filters?.pageSize ?? 5,
    };
  },

  /**
   * Fetches a single farmer by ID.
   * Endpoint: GET /api/admin/farmers/{id}
   */
  async getFarmerById(id: string): Promise<Farmer> {
    const dto = await apiClient.get<BackendFarmerDto>(`/admin/farmers/${id}`);
    return mapDtoToFarmer(dto);
  },

  /**
   * Enrolls a new farmer.
   * Registers the user account via POST /api/auth/register if userId is not provided,
   * then creates the farmer profile via POST /api/admin/farmers.
   */
  async createFarmer(payload: CreateFarmerPayload): Promise<Farmer> {
    let targetUserId = payload.userId;

    if (!targetUserId) {
      const password = payload.password?.trim() || 'TeaLedger@123';
      const registered = await apiClient.post<RegisterUserResponse>(
        '/auth/register',
        {
          fullName: payload.fullName.trim(),
          phoneNumber: payload.phoneNumber.replace(/[\s-]/g, '').trim(),
          password,
          confirmPassword: password,
        },
        { requiresAuth: false }
      );
      targetUserId = registered.userId;
    }

    const dto = await apiClient.post<BackendFarmerDto>('/admin/farmers', {
      userId: targetUserId,
      farmerCode: payload.farmerCode.trim(),
      address: payload.address.trim(),
      farmSizeHectares: Number(payload.farmSizeHectares) || 1.0,
      collectorId: payload.collectorId || null,
    });

    if (payload.status === 'Inactive' && dto.farmerId) {
      await apiClient.patch(`/admin/farmers/${dto.farmerId}/status`, { isActive: false });
      return mapDtoToFarmer({ ...dto, isActive: false });
    }

    return mapDtoToFarmer(dto);
  },

  /**
   * Updates an existing farmer's details.
   * Endpoint: PUT /api/admin/farmers/{id}
   */
  async updateFarmer(
    id: string,
    payload: { farmerCode: string; address: string; farmSizeHectares: number }
  ): Promise<Farmer> {
    const dto = await apiClient.put<BackendFarmerDto>(`/admin/farmers/${id}`, payload);
    return mapDtoToFarmer(dto);
  },

  /**
   * Updates a farmer's status (Active / Inactive).
   * Endpoint: PATCH /api/admin/farmers/{id}/status
   */
  async updateFarmerStatus(id: string, status: FarmerStatus): Promise<void> {
    await apiClient.patch(`/admin/farmers/${id}/status`, {
      isActive: status === 'Active',
    });
  },

  /**
   * Exports the farmers registry as a CSV file.
   */
  exportFarmersReport(farmers: Farmer[]): void {
    const headers = [
      'Farmer Code',
      'Name',
      'Phone',
      'Address / Area',
      'Farm Size (ha)',
      'Status',
    ];
    const escape = (val: string | number) => `"${String(val).replace(/"/g, '""')}"`;

    const rows = farmers.map((f) => [
      escape(f.code || f.id),
      escape(f.name),
      escape(f.phone || ''),
      escape(f.area || f.division || ''),
      f.teaLandAcreage ?? 0,
      escape(f.status),
    ]);

    const csvContent = [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.setAttribute('href', url);
    link.setAttribute(
      'download',
      `tealedger_farmers_roster_${new Date().toISOString().split('T')[0]}.csv`
    );
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
  },
};
