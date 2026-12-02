export type FarmerStatus = 'Active' | 'Inactive' | 'Suspended';

export interface BackendFarmerDto {
  farmerId: string;
  userId: string;
  fullName: string;
  phoneNumber: string;
  farmerCode: string;
  address: string;
  farmSizeHectares: number;
  isActive: boolean;
  createdAt: string;
  updatedAt?: string | null;
}

export interface BackendFarmerListResponse {
  items: BackendFarmerDto[];
  page: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
}

export interface CreateFarmerPayload {
  fullName: string;
  phoneNumber: string;
  password?: string;
  userId?: string;
  farmerCode: string;
  address: string;
  farmSizeHectares: number;
  collectorId?: string;
  status?: FarmerStatus;
}

export interface Farmer {
  id: string;
  userId?: string;
  code: string;
  name: string;
  division: string;
  area?: string;
  collectorId?: string;
  collectorName?: string;
  lastCollectionDate?: string;
  advanceLkr?: number;
  phone?: string;
  nic?: string;
  teaLandAcreage?: number;
  bankName?: string;
  accountNumber?: string;
  status: FarmerStatus;
  joinedDate?: string;
  totalDeliveredKgMonth?: number;
}

export interface FarmerFilters {
  search?: string;
  status?: FarmerStatus | 'All';
  page?: number;
  pageSize?: number;
}

export interface FarmerListResponse {
  items: Farmer[];
  total: number;
  page: number;
  pageSize: number;
}
