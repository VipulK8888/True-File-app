import React, { useState } from 'react';
import { useAuth } from '../context/AuthContext';
import { ApiService } from '../services/api';
import { 
  Lock, 
  Mail, 
  Eye, 
  EyeOff, 
  Server, 
  AlertCircle, 
  ArrowRight,
  Wifi,
  WifiOff,
  ShieldCheck
} from 'lucide-react';

export const LoginPage = () => {
  const { login, backendUrl, updateBackendUrl, serverStatus } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [showConfig, setShowConfig] = useState(false);
  const [tempUrl, setTempUrl] = useState(backendUrl);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!email || !password) {
      setError('Please provide both administrative email and password.');
      return;
    }
    setLoading(true);
    setError('');

    const res = await login(email, password);
    if (!res.success) {
      setError(res.error || 'Authentication failed. Please verify credentials.');
      setLoading(false);
    }
  };

  const handleQuickDemo = () => {
    setEmail('admin@police.com');
    setPassword('admin');
    setError('');
  };

  const handleInitAdmin = async () => {
    try {
      setLoading(true);
      setError('');
      const res = await ApiService.createAdmin();
      setError(`Notice: ${typeof res === 'string' ? res : 'Admin record checked in MongoDB.'}`);
    } catch (e) {
      setError(`Cannot reach backend: ${e.message}`);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-[#F8FAFC] flex flex-col justify-center items-center p-4 selection:bg-[#0B0F19] selection:text-[#F5B82A]">
      <div className="w-full max-w-[440px] space-y-6">
        {/* App Logo & Header — Matches lib/screens/login_screen.dart */}
        <div className="text-center space-y-3">
          <div className="inline-block p-2.5 bg-white rounded-full border-2 border-[#F5B82A]/40 shadow-md">
            <img 
              src="/logo.png" 
              alt="TrueFile Logo" 
              className="w-16 h-16 rounded-full object-cover"
              onError={(e) => {
                e.target.style.display = 'none';
                e.target.nextSibling.style.display = 'flex';
              }}
            />
            <div className="hidden w-16 h-16 rounded-full bg-[#0B0F19] items-center justify-center text-[#F5B82A]">
              <ShieldCheck className="w-8 h-8" />
            </div>
          </div>

          <div>
            <h1 className="text-2xl font-extrabold text-[#0F172A] font-outfit tracking-tight">
              Sign In to TrueFile
            </h1>
            <p className="text-xs text-[#64748B] font-medium mt-1">
              Police Administration & Central FIR Command Center
            </p>
          </div>
        </div>

        {/* Login Card */}
        <div className="bg-white border border-[#E2E8F0] rounded-[22px] p-7 shadow-sm space-y-5">
          <div className="flex items-center justify-between border-b border-[#F1F5F9] pb-3.5">
            <span className="text-xs font-bold text-[#0F172A] uppercase tracking-wider font-outfit">
              Officer Login
            </span>
            <div className="flex items-center space-x-1.5 text-xs font-medium">
              {serverStatus === 'online' ? (
                <span className="text-[#10B981] flex items-center gap-1 font-semibold text-[11px] bg-[#ECFDF5] px-2 py-0.5 rounded-full border border-[#A7F3D0]">
                  <span className="w-1.5 h-1.5 rounded-full bg-[#10B981]"></span>
                  Server Online
                </span>
              ) : (
                <span className="text-[#EF4444] flex items-center gap-1 font-semibold text-[11px] bg-[#FEF2F2] px-2 py-0.5 rounded-full border border-[#FECACA]">
                  <span className="w-1.5 h-1.5 rounded-full bg-[#EF4444]"></span>
                  Server Offline
                </span>
              )}
            </div>
          </div>

          {error && (
            <div className="p-3 rounded-xl bg-[#FEF2F2] border border-[#FECACA] text-[#DC2626] text-xs flex items-start gap-2">
              <AlertCircle className="w-4 h-4 shrink-0 mt-0.5" />
              <div className="leading-relaxed">{error}</div>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            {/* Email Field */}
            <div className="space-y-1.5">
              <label className="block text-xs font-semibold text-[#0F172A] font-outfit">
                Official Police Email
              </label>
              <div className="relative">
                <Mail className="w-4 h-4 text-[#94A3B8] absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@police.com"
                  className="w-full bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl pl-10 pr-4 py-2.5 text-xs text-[#0F172A] placeholder-[#94A3B8] focus:outline-none focus:border-[#0B0F19] focus:bg-white transition"
                  autoComplete="username"
                  required
                />
              </div>
            </div>

            {/* Password Field */}
            <div className="space-y-1.5">
              <label className="block text-xs font-semibold text-[#0F172A] font-outfit">
                Passcode / Credentials
              </label>
              <div className="relative">
                <Lock className="w-4 h-4 text-[#94A3B8] absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl pl-10 pr-10 py-2.5 text-xs text-[#0F172A] placeholder-[#94A3B8] focus:outline-none focus:border-[#0B0F19] focus:bg-white transition"
                  autoComplete="current-password"
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-[#94A3B8] hover:text-[#0F172A]"
                >
                  {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                </button>
              </div>
            </div>

            {/* Submit Button — Deep Obsidian with Gold Accent */}
            <button
              type="submit"
              disabled={loading}
              className="w-full bg-[#0B0F19] hover:bg-[#1E293B] text-white font-outfit font-bold py-3 px-4 rounded-[14px] shadow-sm transition duration-150 flex items-center justify-center space-x-2 text-xs uppercase tracking-wider disabled:opacity-50 mt-2 border border-[#F5B82A]/30"
            >
              {loading ? (
                <>
                  <div className="w-4 h-4 border-2 border-[#F5B82A] border-t-transparent rounded-full animate-spin" />
                  <span>Verifying Credentials...</span>
                </>
              ) : (
                <>
                  <span className="text-[#F5B82A]">Sign In to Portal</span>
                  <ArrowRight className="w-4 h-4 text-[#F5B82A]" />
                </>
              )}
            </button>
          </form>

          {/* Helper Buttons */}
          <div className="pt-2 border-t border-[#F1F5F9] space-y-2">
            <button
              type="button"
              onClick={handleQuickDemo}
              className="w-full py-2.5 px-3 rounded-xl bg-[#F8FAFC] hover:bg-[#F1F5F9] border border-[#E2E8F0] text-xs font-semibold text-[#0F172A] transition flex items-center justify-center gap-2 font-outfit"
            >
              <span className="text-[#D97706] font-bold">⚡ Autofill Default Admin</span>
              <span className="text-[#64748B] text-[11px]">(admin@police.com)</span>
            </button>

            <button
              type="button"
              onClick={handleInitAdmin}
              className="w-full text-center text-[11px] text-[#64748B] hover:text-[#0B0F19] py-1 transition"
            >
              First time running? Click to initialize Admin in MongoDB
            </button>
          </div>
        </div>

        {/* Backend Environment Switcher */}
        <div className="text-center space-y-2">
          <div className="flex items-center justify-center gap-2">
            <button
              onClick={() => updateBackendUrl('https://smart-fir-backend.onrender.com')}
              className={`px-3 py-1.5 rounded-full text-xs font-semibold border transition ${
                backendUrl.includes('onrender.com')
                  ? 'bg-[#0B0F19] text-[#F5B82A] border-[#0B0F19] shadow-sm font-outfit'
                  : 'bg-white text-[#64748B] border-[#E2E8F0] hover:text-[#0F172A]'
              }`}
            >
              ☁️ Cloud Backend (Render)
            </button>
            <button
              onClick={() => updateBackendUrl('http://localhost:5000')}
              className={`px-3 py-1.5 rounded-full text-xs font-semibold border transition ${
                backendUrl.includes('localhost')
                  ? 'bg-[#0B0F19] text-[#F5B82A] border-[#0B0F19] shadow-sm font-outfit'
                  : 'bg-white text-[#64748B] border-[#E2E8F0] hover:text-[#0F172A]'
              }`}
            >
              💻 Localhost (5000)
            </button>
            <button
              onClick={() => setShowConfig(!showConfig)}
              className="p-1.5 rounded-full bg-white text-[#64748B] border border-[#E2E8F0] hover:text-[#0F172A] text-xs"
              title="Custom Backend URL"
            >
              <Server className="w-3.5 h-3.5" />
            </button>
          </div>

          <p className="text-[11px] text-[#64748B]">
            Target: <code className="text-[#0F172A] font-mono font-medium">{backendUrl}</code>
          </p>

          {showConfig && (
            <div className="mt-2 p-3.5 rounded-2xl bg-white border border-[#E2E8F0] text-left space-y-2 shadow-sm">
              <label className="block text-[11px] font-semibold text-[#0F172A] font-outfit">Custom Backend Endpoint</label>
              <div className="flex gap-2">
                <input
                  type="text"
                  value={tempUrl}
                  onChange={(e) => setTempUrl(e.target.value)}
                  className="flex-1 bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl px-3 py-1.5 text-xs text-[#0F172A] font-mono focus:outline-none focus:border-[#0B0F19]"
                  placeholder="https://smart-fir-backend.onrender.com"
                />
                <button
                  onClick={() => {
                    updateBackendUrl(tempUrl);
                    setShowConfig(false);
                  }}
                  className="px-3 py-1.5 bg-[#0B0F19] hover:bg-slate-800 text-white rounded-xl text-xs font-semibold font-outfit"
                >
                  Apply
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
