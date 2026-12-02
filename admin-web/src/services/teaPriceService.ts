import { apiClient } from './api';
import type {
  TeaPriceRecord,
  BackendTeaPriceDto,
  SetMonthlyTeaPricePayload,
  TeaPriceStatus,
} from '../types/teaPrice.types';

function formatDisplayDate(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return iso;
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(date);
}

function determineStatus(effectiveFromIso: string, index: number, currentIso: string): TeaPriceStatus {
  const eff = new Date(effectiveFromIso).getTime();
  const now = new Date(currentIso).getTime();
  if (eff > now) return 'Scheduled';
  if (index === 0) return 'Current';
  return 'Past';
}

function mapDtoToRecord(
  dto: BackendTeaPriceDto,
  index: number,
  adminName = 'Estate Administrator',
  appliesLabel = 'Selected collector'
): TeaPriceRecord {
  const todayIso = new Date().toISOString().split('T')[0];
  return {
    id: dto.id,
    collectorId: dto.collectorId,
    year: dto.year,
    month: dto.month,
    effectiveFromIso: dto.effectiveFrom,
    effectiveFromLabel: formatDisplayDate(dto.effectiveFrom),
    pricePerKg: Number(dto.pricePerKg),
    setBy: adminName,
    changedOnLabel: formatDisplayDate(dto.updatedAt || dto.createdAt),
    status: determineStatus(dto.effectiveFrom, index, todayIso),
    appliesTo: appliesLabel,
  };
}

export const teaPriceService = {
  /**
   * Fetches tea price history for a selected collector via
   * GET /api/tea-prices/admin/collectors/{collectorId}/history
   */
  async getPriceHistory(
    collectorId?: string,
    adminName?: string,
    appliesLabel?: string
  ): Promise<TeaPriceRecord[]> {
    if (!collectorId) {
      return [];
    }

    const response = await apiClient.get<BackendTeaPriceDto[]>(
      `/tea-prices/admin/collectors/${collectorId}/history`
    );
    const list = Array.isArray(response) ? response : [];
    return list.map((dto, idx) => mapDtoToRecord(dto, idx, adminName, appliesLabel));
  },

  /**
   * Sets a monthly tea price via PUT /api/tea-prices/admin/collectors/{collectorId}/monthly
   */
  async setMonthlyPrice(params: {
    collectorIds: string[];
    appliesToLabel: string;
    pricePerKg: number;
    effectiveFrom: string;
    setBy: string;
  }): Promise<TeaPriceRecord> {
    if (!params.collectorIds.length) {
      throw new Error('No active collectors available to assign tea price.');
    }

    const effDate = new Date(params.effectiveFrom);
    const year = effDate.getFullYear();
    const month = effDate.getMonth() + 1;

    const payload: SetMonthlyTeaPricePayload = {
      year,
      month,
      pricePerKg: params.pricePerKg,
      effectiveFrom: effDate.toISOString(),
    };

    const results = await Promise.all(
      params.collectorIds.map((collectorId) =>
        apiClient.put<BackendTeaPriceDto>(
          `/tea-prices/admin/collectors/${collectorId}/monthly`,
          payload
        )
      )
    );

    return mapDtoToRecord(results[0], 0, params.setBy, params.appliesToLabel);
  },
};
