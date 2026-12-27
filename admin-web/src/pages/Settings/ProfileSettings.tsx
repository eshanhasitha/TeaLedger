import React, { useState } from 'react';
import {
  User as UserIcon,
  Phone,
  ShieldCheck,
  KeyRound,
  Eye,
  EyeOff,
  Check,
  AlertCircle,
  RefreshCw,
  Loader2,
} from 'lucide-react';
import { useDashboard } from '../../hooks/useDashboard';
import { authService } from '../../services/authService';
import type { CurrentUserProfile } from '../../types/auth.types';

interface ProfileSettingsProps {
  profile: CurrentUserProfile | null;
  fallbackName?: string;
  fallbackPhone?: string;
  fallbackRole?: string;
  isLoading: boolean;
  errorMessage: string | null;
  onRefresh: () => void;
}

export const ProfileSettings: React.FC<ProfileSettingsProps> = ({
  profile,
  fallbackName,
  fallbackPhone,
  fallbackRole,
  isLoading,
  errorMessage,
  onRefresh,
}) => {
  const { addToast } = useDashboard();

  const [currentPassword, setCurrentPassword] = useState<string>('');
  const [newPassword, setNewPassword] = useState<string>('');
  const [confirmNewPassword, setConfirmNewPassword] = useState<string>('');
  const [showCurrent, setShowCurrent] = useState<boolean>(false);
  const [showNew, setShowNew] = useState<boolean>(false);
  const [showConfirm, setShowConfirm] = useState<boolean>(false);

  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);
  const [formError, setFormError] = useState<string | null>(null);
  const [formSuccess, setFormSuccess] = useState<string | null>(null);

  const displayName = profile?.fullName || fallbackName || 'Administrator';
  const displayPhone = profile?.phoneNumber || fallbackPhone || '—';
  const displayRole = profile?.role || fallbackRole || 'Admin';
  const isActive = profile ? profile.isActive : true;

  const initials = displayName
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() || '')
    .join('') || 'AD';

  const handlePasswordSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setFormError(null);
    setFormSuccess(null);

    if (!currentPassword) {
      setFormError('Please enter your current password.');
      return;
    }

    if (newPassword.length < 8) {
      setFormError('New password must be at least 8 characters long.');
      return;
    }

    if (newPassword !== confirmNewPassword) {
      setFormError('New password and confirmation password do not match.');
      return;
    }

    if (newPassword === currentPassword) {
      setFormError('New password must be different from your current password.');
      return;
    }

    setIsSubmitting(true);
    try {
      const successMsg = await authService.changePassword({
        currentPassword,
        newPassword,
        confirmNewPassword,
      });

      setFormSuccess(successMsg);
      setCurrentPassword('');
      setNewPassword('');
      setConfirmNewPassword('');

      addToast({
        type: 'success',
        title: 'Password Updated',
        message: successMsg,
      });
    } catch (err: unknown) {
      const msg =
        err instanceof Error
          ? err.message
          : 'Failed to update password. Check your current password and try again.';
      setFormError(msg);
      addToast({
        type: 'error',
        title: 'Password Change Failed',
        message: msg,
      });
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
      {/* Left Column: Account Profile from GET /api/auth/me */}
      <div className="lg:col-span-5 bg-surface-card border border-border-default rounded-xl p-6 shadow-[0px_1px_2px_0px_rgba(16,24,40,0.04)] space-y-5">
        <div className="flex items-start justify-between gap-3">
          <div className="flex items-center gap-3.5 min-w-0">
            <div className="size-12 rounded-xl bg-brand-primary text-text-on-primary flex items-center justify-center font-bold text-base shrink-0">
              {initials}
            </div>
            <div className="min-w-0">
              <h2 className="text-base font-bold text-text-primary truncate">{displayName}</h2>
              <p className="text-xs text-text-muted mt-0.5">{displayRole} account</p>
            </div>
          </div>

          <button
            type="button"
            onClick={onRefresh}
            disabled={isLoading}
            title="Refresh profile from backend"
            className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-text-secondary border border-border-default rounded-lg hover:bg-surface-muted transition-colors disabled:opacity-50 cursor-pointer shrink-0"
          >
            <RefreshCw className={`size-3.5 ${isLoading ? 'animate-spin' : ''}`} />
            Refresh
          </button>
        </div>

        {errorMessage && (
          <div className="rounded-lg border border-status-error-text/20 bg-status-error-bg px-3.5 py-2.5 text-xs text-status-error-text flex items-start gap-2">
            <AlertCircle className="size-4 shrink-0 mt-0.5" />
            <span>{errorMessage}</span>
          </div>
        )}

        <div className="divide-y divide-border-subtle border-t border-border-subtle text-sm">
          <div className="py-3 flex items-center justify-between gap-4">
            <span className="inline-flex items-center gap-2 text-text-muted text-xs font-medium">
              <UserIcon className="size-4 text-text-tertiary" />
              Full name
            </span>
            <span className="font-semibold text-text-primary text-right">{displayName}</span>
          </div>

          <div className="py-3 flex items-center justify-between gap-4">
            <span className="inline-flex items-center gap-2 text-text-muted text-xs font-medium">
              <Phone className="size-4 text-text-tertiary" />
              Phone number
            </span>
            <span className="font-medium text-text-primary tabular-nums text-right">
              {displayPhone}
            </span>
          </div>

          <div className="py-3 flex items-center justify-between gap-4">
            <span className="inline-flex items-center gap-2 text-text-muted text-xs font-medium">
              <ShieldCheck className="size-4 text-text-tertiary" />
              Role
            </span>
            <span className="px-2.5 py-0.5 rounded-full text-xs font-semibold bg-surface-muted text-text-primary">
              {displayRole}
            </span>
          </div>

          <div className="py-3 flex items-center justify-between gap-4">
            <span className="text-text-muted text-xs font-medium">Status</span>
            {isActive ? (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-status-success-bg text-status-success-text">
                <Check className="size-3" />
                Active
              </span>
            ) : (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-status-error-bg text-status-error-text">
                Inactive
              </span>
            )}
          </div>

          {profile?.userId && (
            <div className="pt-3 flex items-center justify-between gap-4">
              <span className="text-text-muted text-xs font-medium">User ID</span>
              <span className="font-mono text-xs text-text-secondary truncate max-w-[200px]">
                {profile.userId}
              </span>
            </div>
          )}
        </div>
      </div>

      {/* Right Column: Change Password via POST /api/auth/change-password */}
      <form
        onSubmit={handlePasswordSubmit}
        className="lg:col-span-7 bg-surface-card border border-border-default rounded-xl p-6 shadow-[0px_1px_2px_0px_rgba(16,24,40,0.04)] space-y-5"
      >
        <div className="flex items-start gap-3">
          <div className="size-10 rounded-lg bg-brand-tint text-brand-primary flex items-center justify-center shrink-0">
            <KeyRound className="size-5" />
          </div>
          <div>
            <h2 className="text-base font-bold text-text-primary">Change password</h2>
            <p className="text-xs text-text-muted mt-0.5">
              Update your administrator sign-in password (minimum 8 characters)
            </p>
          </div>
        </div>

        {formError && (
          <div className="rounded-lg border border-status-error-text/20 bg-status-error-bg px-4 py-3 text-xs sm:text-sm text-status-error-text flex items-start gap-2">
            <AlertCircle className="size-4 shrink-0 mt-0.5" />
            <span className="font-medium">{formError}</span>
          </div>
        )}

        {formSuccess && (
          <div className="rounded-lg border border-status-success-text/20 bg-status-success-bg px-4 py-3 text-xs sm:text-sm text-status-success-text flex items-start gap-2">
            <Check className="size-4 shrink-0 mt-0.5" />
            <span className="font-medium">{formSuccess}</span>
          </div>
        )}

        <div className="space-y-4">
          {/* Current Password */}
          <div>
            <label
              htmlFor="current-password"
              className="block text-xs font-medium text-text-secondary mb-1.5"
            >
              Current password *
            </label>
            <div className="relative">
              <input
                id="current-password"
                type={showCurrent ? 'text' : 'password'}
                required
                autoComplete="current-password"
                value={currentPassword}
                onChange={(e) => setCurrentPassword(e.target.value)}
                placeholder="Enter current password"
                disabled={isSubmitting}
                className="w-full h-11 px-3.5 pr-10 bg-surface-card border border-border-default rounded-lg text-sm text-text-primary placeholder:text-text-tertiary focus:outline-none focus:ring-2 focus:ring-brand-primary/20 focus:border-brand-primary disabled:opacity-50"
              />
              <button
                type="button"
                onClick={() => setShowCurrent((v) => !v)}
                aria-label={showCurrent ? 'Hide current password' : 'Show current password'}
                className="absolute right-3 top-1/2 -translate-y-1/2 text-text-muted hover:text-text-primary p-1 cursor-pointer"
              >
                {showCurrent ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* New Password */}
            <div>
              <label
                htmlFor="new-password"
                className="block text-xs font-medium text-text-secondary mb-1.5"
              >
                New password *
              </label>
              <div className="relative">
                <input
                  id="new-password"
                  type={showNew ? 'text' : 'password'}
                  required
                  minLength={8}
                  autoComplete="new-password"
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  placeholder="At least 8 characters"
                  disabled={isSubmitting}
                  className="w-full h-11 px-3.5 pr-10 bg-surface-card border border-border-default rounded-lg text-sm text-text-primary placeholder:text-text-tertiary focus:outline-none focus:ring-2 focus:ring-brand-primary/20 focus:border-brand-primary disabled:opacity-50"
                />
                <button
                  type="button"
                  onClick={() => setShowNew((v) => !v)}
                  aria-label={showNew ? 'Hide new password' : 'Show new password'}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-text-muted hover:text-text-primary p-1 cursor-pointer"
                >
                  {showNew ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
                </button>
              </div>
            </div>

            {/* Confirm New Password */}
            <div>
              <label
                htmlFor="confirm-new-password"
                className="block text-xs font-medium text-text-secondary mb-1.5"
              >
                Confirm new password *
              </label>
              <div className="relative">
                <input
                  id="confirm-new-password"
                  type={showConfirm ? 'text' : 'password'}
                  required
                  minLength={8}
                  autoComplete="new-password"
                  value={confirmNewPassword}
                  onChange={(e) => setConfirmNewPassword(e.target.value)}
                  placeholder="Re-enter new password"
                  disabled={isSubmitting}
                  className="w-full h-11 px-3.5 pr-10 bg-surface-card border border-border-default rounded-lg text-sm text-text-primary placeholder:text-text-tertiary focus:outline-none focus:ring-2 focus:ring-brand-primary/20 focus:border-brand-primary disabled:opacity-50"
                />
                <button
                  type="button"
                  onClick={() => setShowConfirm((v) => !v)}
                  aria-label={showConfirm ? 'Hide confirmation password' : 'Show confirmation password'}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-text-muted hover:text-text-primary p-1 cursor-pointer"
                >
                  {showConfirm ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
                </button>
              </div>
            </div>
          </div>
        </div>

        <div className="pt-2 flex items-center justify-end gap-3">
          <button
            type="button"
            disabled={isSubmitting}
            onClick={() => {
              setCurrentPassword('');
              setNewPassword('');
              setConfirmNewPassword('');
              setFormError(null);
              setFormSuccess(null);
            }}
            className="px-4 py-2.5 text-sm font-semibold text-text-secondary border border-border-default rounded-lg hover:bg-surface-muted transition-colors disabled:opacity-50 cursor-pointer"
          >
            Clear
          </button>

          <button
            type="submit"
            disabled={isSubmitting}
            className="inline-flex items-center gap-2 px-5 py-2.5 text-sm font-semibold text-text-on-primary bg-brand-primary rounded-lg hover:bg-brand-primary-hover transition-colors disabled:opacity-50 cursor-pointer"
          >
            {isSubmitting && <Loader2 className="size-4 animate-spin" />}
            {isSubmitting ? 'Updating...' : 'Update password'}
          </button>
        </div>
      </form>
    </div>
  );
};

export default ProfileSettings;
