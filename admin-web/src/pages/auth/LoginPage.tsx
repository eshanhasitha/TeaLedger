import { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { Eye, EyeOff, AlertCircle, Loader2 } from 'lucide-react';
import { useAuth } from '../../hooks/useAuth';
import { ForgotPasswordModal } from '../../components/modals/ForgotPasswordModal';
import logoImg from '../../assets/logo.png';
import plantationBg from '../../assets/tea-plantation-bg.jpg';

interface LocationState {
  from?: {
    pathname: string;
  };
}

export const LoginPage = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const { login, isLoading } = useAuth();

  const [identifier, setIdentifier] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [isForgotOpen, setIsForgotOpen] = useState(false);

  const handleSubmit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setErrorMessage(null);

    const trimmed = identifier.trim();
    if (!trimmed) {
      setErrorMessage('Please enter your user ID or email.');
      return;
    }

    if (!password) {
      setErrorMessage('Please enter your account password.');
      return;
    }

    try {
      await login({ phoneNumber: trimmed, email: trimmed, password, rememberMe: true });
      const destination =
        (location.state as LocationState | null)?.from?.pathname || '/dashboard';
      navigate(destination, { replace: true });
    } catch (err: unknown) {
      setErrorMessage(
        err instanceof Error
          ? err.message
          : 'Authentication failed. Please verify credentials and backend status.'
      );
    }
  };

  return (
    <main className="min-h-screen w-full bg-white flex flex-col lg:flex-row justify-start items-stretch overflow-hidden font-sans">
      {/* Left Half (50%): Full-bleed tea plantation photo + dark green gradient overlay */}
      <div className="relative w-full lg:w-1/2 min-h-[280px] lg:min-h-screen p-8 sm:p-12 lg:p-16 bg-[#073B26] flex flex-col justify-between items-start shrink-0 overflow-hidden">
        <img
          src={plantationBg}
          alt="Ceylon tea plantation hills"
          className="absolute inset-0 w-full h-full object-cover"
        />
        <div
          aria-hidden="true"
          className="absolute inset-0 bg-gradient-to-b from-[#073B26]/80 via-[#073B26]/45 to-[#073B26]/90"
        />

        {/* Top-left glassmorphic icon + white Fraunces serif TeaLedger wordmark */}
        <div className="relative z-10 flex items-center gap-3">
          <div className="size-11 bg-white/15 border border-white/25 backdrop-blur-md rounded-xl flex justify-center items-center overflow-hidden shrink-0">
            <img
              className="size-6 object-contain brightness-0 invert"
              src={logoImg}
              alt="TeaLedger Logo"
            />
          </div>
          <span className="font-display text-white text-2xl font-bold tracking-tight">
            TeaLedger
          </span>
        </div>

        {/* Bottom-left white tagline */}
        <p className="relative z-10 text-white/95 text-lg sm:text-xl font-medium leading-relaxed max-w-md pt-12 lg:pt-0">
          Tea leaf collection and farmer accounts, managed in one place.
        </p>
      </div>

      {/* Right Half (50%): White background with subtle contour wave lines */}
      <div className="w-full lg:w-1/2 flex-1 lg:min-h-screen px-6 py-10 sm:px-14 lg:px-20 flex flex-col justify-between items-center bg-contour-white">
        <div className="hidden lg:block" />

        <div className="w-full max-w-[380px] flex flex-col gap-5 my-auto">
          <div>
            <h1 className="font-display text-[#17201B] text-[28px] sm:text-[32px] font-bold tracking-tight leading-none">
              Sign in
            </h1>
            <p className="text-[#56625B] text-sm font-normal mt-2">
              Use your administrator account.
            </p>
          </div>

          {errorMessage && (
            <div className="rounded-xl border border-rose-200 bg-[#FEF2F2] p-3 text-xs text-[#B91C1C] flex items-start gap-2">
              <AlertCircle className="h-4 w-4 shrink-0 mt-0.5" />
              <div className="flex-1 font-medium">{errorMessage}</div>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div className="flex flex-col gap-1.5">
              <label
                htmlFor="user-identifier"
                className="text-[#17201B] text-xs font-semibold"
              >
                User ID or email
              </label>
              <input
                id="user-identifier"
                type="text"
                value={identifier}
                onChange={(e) => setIdentifier(e.target.value)}
                placeholder="admin@estate.example"
                disabled={isLoading}
                autoComplete="username"
                className="w-full h-11 px-3.5 bg-white rounded-xl border border-[#DCE2DC] focus:border-[#0B5D3B] focus:ring-2 focus:ring-[#E1F4E8] text-[#17201B] placeholder:text-[#56625B]/60 text-sm outline-none transition-all disabled:opacity-50"
              />
            </div>

            <div className="flex flex-col gap-1.5">
              <label
                htmlFor="user-password"
                className="text-[#17201B] text-xs font-semibold"
              >
                Password
              </label>
              <div className="w-full h-11 px-3.5 bg-white rounded-xl border border-[#DCE2DC] focus-within:border-[#0B5D3B] focus-within:ring-2 focus-within:ring-[#E1F4E8] flex items-center gap-2 transition-all">
                <input
                  id="user-password"
                  type={showPassword ? 'text' : 'password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Enter your password"
                  disabled={isLoading}
                  autoComplete="current-password"
                  className="flex-1 text-[#17201B] placeholder:text-[#56625B]/60 text-sm bg-transparent outline-none disabled:opacity-50"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="text-[#56625B] hover:text-[#17201B] p-1 rounded transition-colors cursor-pointer"
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                >
                  {showPassword ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
                </button>
              </div>
            </div>

            <div className="flex items-center justify-start">
              <button
                type="button"
                onClick={() => setIsForgotOpen(true)}
                className="text-[#0B5D3B] hover:text-[#084A2E] text-xs font-semibold transition-colors hover:underline cursor-pointer"
              >
                Forgot password?
              </button>
            </div>

            <button
              type="submit"
              disabled={isLoading}
              className="btn-primary w-full h-11 px-5 inline-flex justify-center items-center gap-2 font-semibold text-sm disabled:opacity-60 cursor-pointer"
            >
              {isLoading ? (
                <>
                  <Loader2 className="size-4 animate-spin" />
                  <span>Signing in...</span>
                </>
              ) : (
                <span>Sign in</span>
              )}
            </button>
          </form>

          <p className="text-[#56625B] text-xs font-normal pt-1">
            Administrator accounts are provisioned by the system owner.
          </p>
        </div>

        <footer className="w-full max-w-[380px] pt-8 text-[#56625B] text-xs">
          © 2026 TeaLedger · Admin console
        </footer>
      </div>

      <ForgotPasswordModal
        isOpen={isForgotOpen}
        onClose={() => setIsForgotOpen(false)}
      />
    </main>
  );
};
