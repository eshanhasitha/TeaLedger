import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { ChevronDown, AlertCircle, Loader2 } from 'lucide-react';
import { useDashboard } from '../../hooks/useDashboard';
import { farmerService } from '../../services/farmerService';
import { collectorService } from '../../services/collectorService';
import type { FarmerStatus } from '../../types/farmer.types';
import type { TeaCollector } from '../../types/collector.types';

export const FarmerCreatePage: React.FC = () => {
  const navigate = useNavigate();
  const { addToast } = useDashboard();

  const [collectors, setCollectors] = useState<TeaCollector[]>([]);

  // Form State (aligned to RegisterRequest + CreateFarmerRequest)
  const [fullName, setFullName] = useState<string>('');
  const [mobileNumber, setMobileNumber] = useState<string>('');
  const [password, setPassword] = useState<string>('');
  const [confirmPassword, setConfirmPassword] = useState<string>('');
  const [farmerCode, setFarmerCode] = useState<string>('');
  const [address, setAddress] = useState<string>('');
  const [farmSizeHectares, setFarmSizeHectares] = useState<string>('1.5');
  const [selectedCollectorId, setSelectedCollectorId] = useState<string>('');
  const [status, setStatus] = useState<FarmerStatus>('Active');

  const [isTouched, setIsTouched] = useState<boolean>(false);
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  useEffect(() => {
    let ignore = false;

    collectorService
      .getCollectors()
      .then((list) => {
        if (!ignore) {
          setCollectors(list);
          if (list.length > 0) {
            setSelectedCollectorId(list[0].id);
          }
        }
      })
      .catch(() => {
        /* collectors list optional for farmer creation */
      });

    return () => {
      ignore = true;
    };
  }, []);

  const normalizedMobile = mobileNumber
    .replace(/[\s-]/g, '')
    .replace(/^\+94/, '0');
  const isMobileValid = /^07[0-9]{8}$/.test(normalizedMobile);
  const showMobileError = isTouched && (!mobileNumber.trim() || !isMobileValid);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsTouched(true);
    setErrorMessage(null);

    if (!fullName.trim() || fullName.trim().length < 2) {
      setErrorMessage('Full name must be at least 2 characters.');
      return;
    }

    if (!isMobileValid) {
      setErrorMessage('Please enter a valid 10-digit mobile number.');
      return;
    }

    if (password.trim().length < 8) {
      setErrorMessage('Account password must be at least 8 characters.');
      return;
    }

    if (password !== confirmPassword) {
      setErrorMessage('Passwords do not match.');
      return;
    }

    if (farmerCode.trim().length < 3) {
      setErrorMessage('Farmer code must be at least 3 characters (e.g. TR-1001).');
      return;
    }

    if (address.trim().length < 5) {
      setErrorMessage('Address / area must be at least 5 characters.');
      return;
    }

    const parsedSize = Number(farmSizeHectares);
    if (!Number.isFinite(parsedSize) || parsedSize < 0.01) {
      setErrorMessage('Farm size (hectares) must be greater than 0.01.');
      return;
    }

    if (!selectedCollectorId) {
      setErrorMessage(
        'Please select a collector for this farmer.'
      );

      return;
    }

    setIsSubmitting(true);

    try {
      const created = await farmerService.createFarmer({
        fullName: fullName.trim(),
        phoneNumber: mobileNumber.trim(),
        password: password.trim(),
        farmerCode: farmerCode.trim(),
        address: address.trim(),
        farmSizeHectares: parsedSize,
        collectorId: selectedCollectorId || undefined,
        status,
      });

      addToast({
        type: 'success',
        title: 'Farmer Account Created',
        message: `${created.name} (${created.code}) saved to database.`,
      });

      navigate('/farmers');
    } catch (err: unknown) {
      const msg =
        err instanceof Error ? err.message : 'Failed to register farmer. Please try again.';
      setErrorMessage(msg);
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="w-full p-4 sm:p-6 lg:p-8 flex flex-col justify-start items-start gap-6 font-['Inter',sans-serif]">
      {/* Header */}
      <div className="self-stretch flex flex-col justify-start items-start gap-1 overflow-hidden">
        <h1 className="self-stretch justify-start text-text-primary text-2xl sm:text-3xl font-bold font-['Inter'] tracking-tight">
          Add farmer
        </h1>
        <div className="self-stretch justify-start text-text-secondary text-xs sm:text-sm font-normal font-['Inter']">
          Create a farmer account and assign a collector
        </div>
      </div>

      {/* Error Alert */}
      {errorMessage && (
        <div className="self-stretch rounded-xl border border-rose-200 bg-rose-50/90 p-4 text-xs sm:text-sm text-rose-800 flex items-start gap-2.5">
          <AlertCircle className="size-4 sm:size-5 text-rose-600 shrink-0 mt-0.5" />
          <div className="flex-1 font-medium">{errorMessage}</div>
        </div>
      )}

      {/* Form Card */}
      <form
        onSubmit={handleSubmit}
        className="self-stretch p-6 sm:p-7 bg-surface-card rounded-2xl outline outline-1 outline-offset-[-1px] outline-border-default flex flex-col justify-start items-start gap-5 overflow-hidden shadow-xs"
      >
        <div className="self-stretch justify-start text-text-primary text-lg font-bold font-['Inter']">
          Farmer details
        </div>

        {/* Row 1: Full name & Mobile number */}
        <div className="self-stretch flex flex-col sm:flex-row justify-start items-start gap-5 overflow-hidden">
          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-name"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Full name *
            </label>
            <div className="self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-start items-center overflow-hidden transition-all">
              <input
                id="farmer-name"
                type="text"
                required
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                placeholder="Enter grower's full legal name"
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
          </div>

          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-phone"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Mobile number *
            </label>
            <div
              className={`self-stretch px-3.5 py-3 bg-surface-card rounded-xl flex justify-start items-center overflow-hidden transition-all ${
                showMobileError
                  ? 'outline outline-2 outline-offset-[-2px] outline-status-danger'
                  : 'outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary'
              }`}
            >
              <input
                id="farmer-phone"
                type="tel"
                required
                value={mobileNumber}
                onBlur={() => setIsTouched(true)}
                onChange={(e) => {
                  setMobileNumber(e.target.value);
                  if (!isTouched) setIsTouched(true);
                }}
                placeholder="0771234567"
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
            {showMobileError && (
              <div className="self-stretch justify-start text-status-danger text-xs font-medium font-['Inter']">
                ! Enter a valid 10-digit mobile number
              </div>
            )}
          </div>
        </div>

        {/* Row 2: Farmer Code & Password */}
        <div className="self-stretch flex flex-col sm:flex-row justify-start items-start gap-5 overflow-hidden">
          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-code"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Farmer code *
            </label>
            <div className="self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-start items-center overflow-hidden transition-all">
              <input
                id="farmer-code"
                type="text"
                required
                value={farmerCode}
                onChange={(e) => setFarmerCode(e.target.value)}
                placeholder="e.g. TR-1001"
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
          </div>

          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-password"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Initial login password *
            </label>
            <div className="self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-start items-center overflow-hidden transition-all">
              <input
                id="farmer-password"
                type="password"
                required
                minLength={8}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Minimum 8 characters"
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
          </div>
        </div>

        <div className="flex-1 w-full flex flex-col gap-1.5">
          <label
            htmlFor="confirm-password"
            className="text-text-secondary text-xs font-medium"
          >
            Confirm password *
          </label>

          <input
            id="confirm-password"
            type="password"
            required
            autoComplete="new-password"
            value={confirmPassword}
            onChange={(e) => setConfirmPassword(e.target.value)}
            placeholder="Re-enter account password"
            className="w-full px-3.5 py-3 rounded-xl
                       bg-surface-card border border-border-default
                       text-text-primary outline-none"
          />
        </div>

        {/* Row 3: Address / Area & Farm size */}
        <div className="self-stretch flex flex-col sm:flex-row justify-start items-start gap-5 overflow-hidden">
          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-address"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Address / block *
            </label>
            <div className="self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-start items-center overflow-hidden transition-all">
              <input
                id="farmer-address"
                type="text"
                required
                value={address}
                onChange={(e) => setAddress(e.target.value)}
                placeholder="e.g. Highland Block 03, Norwood"
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
          </div>

          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-size"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Farm size (hectares) *
            </label>
            <div className="self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-start items-center overflow-hidden transition-all">
              <input
                id="farmer-size"
                type="number"
                step="0.01"
                min="0.01"
                required
                value={farmSizeHectares}
                onChange={(e) => setFarmSizeHectares(e.target.value)}
                className="flex-1 justify-start text-text-primary text-sm sm:text-base font-medium font-['Inter'] bg-transparent border-none outline-none focus:ring-0"
              />
            </div>
          </div>
        </div>

        {/* Row 4: Assigned Collector & Account Status */}
        <div className="self-stretch flex flex-col sm:flex-row justify-start items-start gap-5 overflow-hidden">
          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-collector"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Assigned collector
            </label>
            <div className="relative self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-between items-center overflow-hidden transition-all">
              <select
                id="farmer-collector"
                value={selectedCollectorId}
                onChange={(e) => setSelectedCollectorId(e.target.value)}
                className="w-full appearance-none bg-transparent text-text-primary text-sm sm:text-base font-medium font-['Inter'] border-none outline-none cursor-pointer pr-6 focus:ring-0"
              >
                <option value="">Unassigned</option>
                {collectors.map((c) => (
                  <option key={c.id} value={c.id} className="text-slate-900 bg-white">
                    {c.fullName} {c.collectorCode ? `(${c.collectorCode})` : ''}
                  </option>
                ))}
              </select>
              <ChevronDown className="size-4 text-text-secondary pointer-events-none absolute right-3.5" />
            </div>
            <div className="self-stretch justify-start text-text-secondary text-xs font-normal font-['Inter']">
              The collector will see this farmer in their app.
            </div>
          </div>

          <div className="flex-1 w-full flex flex-col justify-start items-start gap-1.5 overflow-hidden">
            <label
              htmlFor="farmer-status"
              className="self-stretch justify-start text-text-secondary text-xs font-medium font-['Inter']"
            >
              Account status
            </label>
            <div className="relative self-stretch px-3.5 py-3 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default focus-within:outline-brand-primary flex justify-between items-center overflow-hidden transition-all">
              <select
                id="farmer-status"
                value={status}
                onChange={(e) => setStatus(e.target.value as FarmerStatus)}
                className="w-full appearance-none bg-transparent text-text-primary text-sm sm:text-base font-medium font-['Inter'] border-none outline-none cursor-pointer pr-6 focus:ring-0"
              >
                <option value="Active" className="text-slate-900 bg-white">
                  Active
                </option>
                <option value="Inactive" className="text-slate-900 bg-white">
                  Inactive
                </option>
              </select>
              <ChevronDown className="size-4 text-text-secondary pointer-events-none absolute right-3.5" />
            </div>
          </div>
        </div>

        {/* Action Buttons */}
        <div className="self-stretch flex justify-end items-center gap-3 pt-3 overflow-hidden">
          <button
            type="button"
            onClick={() => navigate('/farmers')}
            className="px-5 py-3.5 bg-surface-card rounded-xl outline outline-[1.50px] outline-offset-[-1.50px] outline-border-default hover:bg-slate-50 active:bg-slate-100 flex justify-center items-center gap-2 cursor-pointer transition-colors shadow-xs"
          >
            <span className="justify-start text-brand-primary text-sm sm:text-base font-semibold font-['Inter']">
              Cancel
            </span>
          </button>

          <button
            type="submit"
            disabled={isSubmitting}
            className="px-5 py-3.5 bg-brand-primary hover:bg-brand-primary-hover active:bg-emerald-800 disabled:opacity-60 rounded-xl flex justify-center items-center gap-2 cursor-pointer transition-colors shadow-xs text-white"
          >
            {isSubmitting && <Loader2 className="size-4 animate-spin text-white" />}
            <span className="justify-start text-text-on-primary text-sm sm:text-base font-semibold font-['Inter']">
              {isSubmitting ? 'Saving farmer...' : 'Save farmer'}
            </span>
          </button>
        </div>
      </form>
    </div>
  );
};
