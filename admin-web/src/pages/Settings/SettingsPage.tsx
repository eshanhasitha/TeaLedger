import React, { useState, useEffect } from 'react';
import { LogOut } from 'lucide-react';
import { useAuth } from '../../hooks/useAuth';
import { authService } from '../../services/authService';
import { ProfileSettings } from './ProfileSettings';
import type { CurrentUserProfile } from '../../types/auth.types';

export const SettingsPage: React.FC = () => {
  const { user, logout } = useAuth();

  const [profile, setProfile] = useState<CurrentUserProfile | null>(null);
  const [isLoading, setIsLoading] = useState<boolean>(true);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const loadProfile = () => {
    setIsLoading(true);
    setErrorMessage(null);

    authService
      .getCurrentUserProfile()
      .then((data) => {
        setProfile(data);
        setIsLoading(false);
      })
      .catch((err: unknown) => {
        setErrorMessage(
          err instanceof Error ? err.message : 'Unable to fetch profile from /api/auth/me.'
        );
        setIsLoading(false);
      });
  };

  useEffect(() => {
    let ignore = false;

    authService
      .getCurrentUserProfile()
      .then((data) => {
        if (!ignore) {
          setProfile(data);
          setErrorMessage(null);
          setIsLoading(false);
        }
      })
      .catch((err: unknown) => {
        if (!ignore) {
          setErrorMessage(
            err instanceof Error ? err.message : 'Unable to fetch profile from /api/auth/me.'
          );
          setIsLoading(false);
        }
      });

    return () => {
      ignore = true;
    };
  }, []);

  return (
    <div className="p-4 sm:p-6 lg:p-8 max-w-[1400px] mx-auto space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-text-primary tracking-tight">
            Account &amp; Profile Settings
          </h1>
          <p className="text-sm text-text-muted mt-0.5">
            View your administrator account details and manage your password
          </p>
        </div>

        <button
          type="button"
          onClick={logout}
          className="inline-flex items-center gap-2 px-4 py-2 text-sm font-semibold text-status-error-text bg-surface-card border border-border-default rounded-lg hover:bg-status-error-bg transition-colors self-start sm:self-auto shadow-xs cursor-pointer"
        >
          <LogOut className="w-4 h-4" />
          Sign out
        </button>
      </div>

      {/* Profile & Change Password Cards */}
      <ProfileSettings
        profile={profile}
        fallbackName={user?.name}
        fallbackPhone={user?.phoneNumber}
        fallbackRole={user?.role}
        isLoading={isLoading}
        errorMessage={errorMessage}
        onRefresh={loadProfile}
      />
    </div>
  );
};

export default SettingsPage;
