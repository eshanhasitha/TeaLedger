/* eslint-disable react-refresh/only-export-components */
import { createContext, useContext, useRef, useState, type ReactNode } from 'react';
import type {
  IntakeSlip,
  UrgentCollectionRequest,
  WeighbridgeStationStatus,
  ToastMessage,
  DashboardContextType,
} from '../types/dashboard.types';
import type { Farmer } from '../types/farmer.types';
import type { SettlementSummary } from '../types/settlement.types';
import type { TeaCollector, CollectorFormData, CollectorStatus } from '../types/collector.types';
import { collectorService } from '../services/collectorService';

const EMPTY_SETTLEMENT_SUMMARY: SettlementSummary = {
  period: '',
  totalGrossValue: 0,
  netFarmerPayout: 0,
  fertilizerDeduction: 0,
  cashLoansDeduction: 0,
  teaPacketsDeduction: 0,
  factoryGrossMarginPercentage: 0,
  disbursalDate: '',
  disbursalStatus: 'Pending',
  bankPartner: '',
  unresolvedClaimsCount: 0,
  unresolvedClaimsAmount: 0,
};

const EMPTY_WEIGHBRIDGE_STATUS: WeighbridgeStationStatus = {
  id: 'WB-01',
  name: 'Factory Weighbridge',
  capacityPercentage: 0,
  dehumidifierStatus: 'Standby',
  optimalTemp: '',
};

export const DashboardContext = createContext<DashboardContextType | undefined>(undefined);

export const DashboardProvider = ({ children }: { children: ReactNode }) => {
  const [activeTab, setActiveTab] = useState<string>('dashboard');
  const [searchQuery, setSearchQuery] = useState<string>('');

  const [slips, setSlips] = useState<IntakeSlip[]>([]);
  const [requests, setRequests] = useState<UrgentCollectionRequest[]>([]);
  const [farmers, setFarmers] = useState<Farmer[]>([]);
  const [collectors, setCollectors] = useState<TeaCollector[]>([]);
  const [settlement] = useState<SettlementSummary>(EMPTY_SETTLEMENT_SUMMARY);
  const [stationStatus] = useState<WeighbridgeStationStatus>(EMPTY_WEIGHBRIDGE_STATUS);
  const [isScaleSyncing, setIsScaleSyncing] = useState<boolean>(false);

  // Modals state
  const [isRecordModalOpen, setIsRecordModalOpen] = useState(false);
  const [isAddFarmerModalOpen, setIsAddFarmerModalOpen] = useState(false);
  const [isAddCollectorModalOpen, setIsAddCollectorModalOpen] = useState(false);
  const [isSettlementModalOpen, setIsSettlementModalOpen] = useState(false);
  const [isNotificationModalOpen, setIsNotificationModalOpen] = useState(false);
  const [isAuditModalOpen, setIsAuditModalOpen] = useState(false);
  const [selectedSlipForReview, setSelectedSlipForReview] = useState<IntakeSlip | null>(null);
  const [selectedSlipForPrint, setSelectedSlipForPrint] = useState<IntakeSlip | null>(null);
  const [selectedCollectorForDetail, setSelectedCollectorForDetail] = useState<TeaCollector | null>(
    null
  );

  // Toast state
  const [toasts, setToasts] = useState<ToastMessage[]>([]);
  const toastIdRef = useRef(0);

  const removeToast = (id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  };

  const addToast = (toast: Omit<ToastMessage, 'id'>) => {
    toastIdRef.current += 1;
    const id = `toast-${toastIdRef.current}`;
    setToasts((prev) => [...prev, { ...toast, id }]);
    setTimeout(() => {
      removeToast(id);
    }, 4500);
  };

  const addSlip = (
    slipData: Omit<IntakeSlip, 'id' | 'timestamp' | 'status'> & { status?: IntakeSlip['status'] }
  ) => {
    const newId = `SLIP-${Date.now().toString().slice(-4)}`;
    const now = new Date();
    const timeStr = now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

    const newSlip: IntakeSlip = {
      ...slipData,
      id: newId,
      timestamp: timeStr,
      status: slipData.status || 'Verified',
      weighbridgeId: slipData.weighbridgeId || 'WB-01',
      moisturePercentage: slipData.moisturePercentage || 0,
    };

    setSlips((prev) => [newSlip, ...prev]);
    addToast({
      type: 'success',
      title: `Intake Slip ${newId} Recorded`,
      message: `${newSlip.farmerName} - ${newSlip.netKg} kg.`,
    });
  };

  const verifySlip = (id: string) => {
    setSlips((prev) =>
      prev.map((s) => (s.id === id ? { ...s, status: 'Verified' as const } : s))
    );
  };

  const reviewSlip = (id: string, newTareKg: number, newRate = 0) => {
    setSlips((prev) =>
      prev.map((s) => {
        if (s.id === id) {
          const netKg = Number((s.grossKg - Math.abs(newTareKg)).toFixed(1));
          const totalPayable = Number((netKg * newRate).toFixed(2));
          return {
            ...s,
            tareKg: -Math.abs(newTareKg),
            netKg,
            ratePerKg: newRate,
            totalPayable,
            status: 'Verified' as const,
          };
        }
        return s;
      })
    );
    setSelectedSlipForReview(null);
  };

  const addFarmer = (
    farmerData: Omit<Farmer, 'id' | 'status' | 'joinedDate' | 'totalDeliveredKgMonth'>
  ) => {
    const newFarmer: Farmer = {
      ...farmerData,
      id: `f-${Date.now()}`,
      status: 'Active',
      joinedDate: new Date().toISOString().split('T')[0],
      totalDeliveredKgMonth: 0,
    };
    setFarmers((prev) => [newFarmer, ...prev]);
  };

  const addCollector = (collectorData: CollectorFormData) => {
    return collectorService
      .createCollector(collectorData)
      .then((newCollector) => {
        setCollectors((prev) => [newCollector, ...prev]);
        addToast({
          type: 'success',
          title: 'Collector Registered',
          message: `Collector ${newCollector.fullName} (${newCollector.collectorCode || newCollector.id}) registered successfully.`,
        });
        return true;
      })
      .catch((err: unknown) => {
        addToast({
          type: 'error',
          title: 'Registration Failed',
          message: err instanceof Error ? err.message : 'Unable to register collector.',
        });
        return false;
      });
  };

  const updateCollectorStatus = (id: string, newStatus: CollectorStatus) => {
    void collectorService
      .updateCollectorStatus(id, newStatus)
      .then((updated) => {
        setCollectors((prev) =>
          prev.map((c) => (c.id === id ? { ...c, ...updated, status: newStatus } : c))
        );
        setSelectedCollectorForDetail((prev) =>
          prev && prev.id === id ? { ...prev, ...updated, status: newStatus } : prev
        );
        addToast({
          type: 'info',
          title: 'Collector Status Updated',
          message: `Collector status set to ${newStatus}.`,
        });
      })
      .catch((err: unknown) => {
        addToast({
          type: 'error',
          title: 'Update Failed',
          message: err instanceof Error ? err.message : `Unable to update collector status.`,
        });
      });
  };

  const assignCollectorToRequest = (requestId: string, collector: string) => {
    setRequests((prev) =>
      prev.map((r) =>
        r.id === requestId
          ? { ...r, assignedCollector: collector, status: 'En Route' as const }
          : r
      )
    );
  };

  const triggerScaleSync = () => {
    setIsScaleSyncing(true);
    setTimeout(() => {
      setIsScaleSyncing(false);
    }, 800);
  };

  return (
    <DashboardContext.Provider
      value={{
        activeTab,
        setActiveTab,
        searchQuery,
        setSearchQuery,
        slips,
        requests,
        farmers,
        collectors,
        settlement,
        stationStatus,
        isScaleSyncing,
        addSlip,
        verifySlip,
        reviewSlip,
        addFarmer,
        addCollector,
        updateCollectorStatus,
        assignCollectorToRequest,
        triggerScaleSync,
        isRecordModalOpen,
        setIsRecordModalOpen,
        isAddFarmerModalOpen,
        setIsAddFarmerModalOpen,
        isAddCollectorModalOpen,
        setIsAddCollectorModalOpen,
        isSettlementModalOpen,
        setIsSettlementModalOpen,
        isNotificationModalOpen,
        setIsNotificationModalOpen,
        isAuditModalOpen,
        setIsAuditModalOpen,
        selectedSlipForReview,
        setSelectedSlipForReview,
        selectedSlipForPrint,
        setSelectedSlipForPrint,
        selectedCollectorForDetail,
        setSelectedCollectorForDetail,
        toasts,
        addToast,
        removeToast,
      }}
    >
      {children}
    </DashboardContext.Provider>
  );
};

export const useDashboard = () => {
  const context = useContext(DashboardContext);
  if (!context) {
    throw new Error('useDashboard must be used within a DashboardProvider');
  }
  return context;
};
