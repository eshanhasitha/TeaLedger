import { Routes, Route, Navigate } from 'react-router-dom';
import { LoginPage } from '../pages/auth/LoginPage';
import { SignupPage } from '../pages/auth/SignupPage';
import { ProtectedRoute } from './ProtectedRoute';
import { PublicRoute } from './PublicRoute';
import { AppLayout } from '../components/layout/AppLayout';

export const AppRoutes = () => {
  return (
    <Routes>
      {/* Public Guest Routes */}
      <Route element={<PublicRoute />}>
        <Route path="/login" element={<LoginPage />} />
        <Route path="/signup" element={<SignupPage />} />
      </Route>

      {/* Protected Estate Admin Routes */}
      <Route element={<ProtectedRoute />}>
        <Route path="/dashboard" element={<AppLayout />} />
        <Route path="/users" element={<AppLayout />} />
        <Route path="/farmers" element={<AppLayout />} />
        <Route path="/farmers/new" element={<AppLayout />} />
        <Route path="/collectors" element={<AppLayout />} />
        <Route path="/collections" element={<AppLayout />} />
        <Route path="/tea-prices" element={<AppLayout />} />
        <Route path="/deductions" element={<AppLayout />} />
        <Route path="/deductions/loans/new" element={<AppLayout />} />
        <Route path="/deductions/new" element={<AppLayout />} />
        <Route path="/settlements" element={<AppLayout />} />
        <Route path="/reports" element={<AppLayout />} />
        <Route path="/audit-log" element={<AppLayout />} />
        <Route path="/settings" element={<AppLayout />} />
        <Route path="/" element={<Navigate to="/dashboard" replace />} />
      </Route>

      {/* Fallback */}
      <Route path="*" element={<Navigate to="/dashboard" replace />} />
    </Routes>
  );
};
