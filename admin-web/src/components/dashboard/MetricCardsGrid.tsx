import React from 'react';
import type { DashboardStats } from '../../types/dashboard.types';

interface MetricCardsGridProps {
  stats: DashboardStats;
}

export const MetricCardsGrid: React.FC<MetricCardsGridProps> = ({ stats }) => {
  const safeStats = stats ?? {
    collectedTodayKg: 0,
    verifiedSlipsCount: 0,
    openRequestsCount: 0,
    activeCollectorsCount: 0,
    totalCollectorsCount: 0,
    onLeaveCollectorsCount: 0,
    monthlySettlementAmountLkr: 0,
    monthlySettlementFormatted: '0',
    monthlySettlementMonth: 'This month',
    isSettlementEstimated: true,
  };

  return (
    <div className="self-stretch grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
      <div className="p-4 bg-white rounded-xl border border-[#DCE2DC] flex flex-col justify-start items-start gap-1.5">
        <div className="text-[#56625B] text-xs font-medium">
          Collected today
        </div>
        <div className="text-[#17201B] text-2xl sm:text-[28px] font-bold leading-tight">
          {Number(safeStats.collectedTodayKg || 0).toLocaleString()} kg
        </div>
        <div className="text-[#56625B] text-xs font-normal">
          Verified weight, {safeStats.verifiedSlipsCount ?? 0} slips
        </div>
      </div>

      <div className="p-4 bg-white rounded-xl border border-[#DCE2DC] flex flex-col justify-start items-start gap-1.5">
        <div className="text-[#56625B] text-xs font-medium">
          Open requests
        </div>
        <div className="text-[#17201B] text-2xl sm:text-[28px] font-bold leading-tight">
          {safeStats.openRequestsCount ?? 0}
        </div>
        <div className="text-[#56625B] text-xs font-normal">
          Tea-ready, awaiting collection
        </div>
      </div>

      <div className="p-4 bg-white rounded-xl border border-[#DCE2DC] flex flex-col justify-start items-start gap-1.5">
        <div className="text-[#56625B] text-xs font-medium">
          Active collectors
        </div>
        <div className="text-[#17201B] text-2xl sm:text-[28px] font-bold leading-tight">
          {safeStats.activeCollectorsCount ?? 0} / {safeStats.totalCollectorsCount ?? 0}
        </div>
        <div className="text-[#56625B] text-xs font-normal">
          {safeStats.onLeaveCollectorsCount ?? 0} on leave today
        </div>
      </div>

      <div className="p-4 bg-white rounded-xl border border-[#DCE2DC] flex flex-col justify-start items-start gap-1.5">
        <div className="text-[#56625B] text-xs font-medium">
          {safeStats.monthlySettlementMonth || 'Monthly'} settlement (LKR)
        </div>
        <div className="text-[#17201B] text-2xl sm:text-[28px] font-bold leading-tight">
          {safeStats.monthlySettlementFormatted ?? '0'}
        </div>
        <div>
          <span className="px-2.5 py-0.5 bg-[#EFF6FF] text-[#1D4ED8] rounded-full inline-flex items-center text-xs font-semibold">
            {safeStats.isSettlementEstimated ? '≡ Estimated' : '✓ Finalized'}
          </span>
        </div>
      </div>
    </div>
  );
};
