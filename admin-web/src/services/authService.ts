import { apiClient } from './api';
import type {
  ChangePasswordPayload,
  CurrentUserProfile,
  LoginCredentials,
  User,
} from '../types/auth.types';

export interface AuthLoginResponse {
  accessToken: string;
  token?: string;
  role?: string;
  userId?: string;
  id?: string;
  fullName?: string;
  name?: string;
  email?: string;
  phoneNumber?: string;
  division?: string;
}

export const authService = {
  /**
   * Performs administrator login via POST /api/auth/login with phone number and password.
   */
  async login(credentials: LoginCredentials): Promise<{ user: User; token: string }> {
    const response = await apiClient.post<AuthLoginResponse>(
      '/auth/login',
      {
        phoneNumber: credentials.phoneNumber.trim(),
        password: credentials.password,
      },
      { requiresAuth: false }
    );

    const token = response.accessToken || response.token || '';
    if (!token) {
      throw new Error('Authentication succeeded without an access token.');
    }

    const role = response.role || 'Admin';
    const user: User = {
      id: response.userId || response.id || '',
      name: response.fullName || response.name || 'Estate Administrator',
      phoneNumber: response.phoneNumber || credentials.phoneNumber.trim(),
      email: response.email || '',
      role,
      division: response.division || 'TeaLedger Estate',
    };

    return { user, token };
  },

  /**
   * Fetches the currently authenticated profile via GET /api/auth/me.
   */
  async getCurrentUser(): Promise<User | null> {
    try {
      const res = await apiClient.get<CurrentUserProfile>('/auth/me');
      return {
        id: res.userId || '',
        name: res.fullName || 'Admin',
        phoneNumber: res.phoneNumber || '',
        email: '',
        role: res.role || 'Admin',
        division: 'TeaLedger Estate',
      };
    } catch {
      return null;
    }
  },

  /**
   * Fetches raw profile DTO from GET /api/auth/me.
   */
  async getCurrentUserProfile(): Promise<CurrentUserProfile> {
    return apiClient.get<CurrentUserProfile>('/auth/me');
  },

  /**
   * Changes the logged-in administrator's password via POST /api/auth/change-password.
   */
  async changePassword(payload: ChangePasswordPayload): Promise<string> {
    const res = await apiClient.post<{ message?: string }>('/auth/change-password', {
      currentPassword: payload.currentPassword,
      newPassword: payload.newPassword,
      confirmNewPassword: payload.confirmNewPassword,
    });
    return res?.message || 'Password changed successfully.';
  },
};
