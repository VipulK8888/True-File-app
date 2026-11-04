import React, { useState } from 'react';
import { useAuth } from '../context/AuthContext';
import { ApiService } from '../services/api';
import { 
  Shield, 
  Lock, 
  Mail, 
  Eye, 
  EyeOff, 
  Server, 
  CheckCircle2, 
  AlertCircle, 
  ArrowRight,
  Wifi,
  WifiOff
} from 'lucide-react';

export const LoginPage = () => {
  const { login, backendUrl, updateBackendUrl, serverStatus, checkServer } = useAuth();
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
    <div className="min-h-screen bg-slate-950 flex flex-col justify-center items-center p-4 relative overflow-hidden">
      {/* Background Decorative Gradients */}
      <div className="absolute top-1/4 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[600px] bg-blue-600/10 rounded-full blur-3xl pointer-events-none" />
      <div className="absolute bottom-10 right-10 w-80 h-80 bg-amber-500/5 rounded-full blur-2xl pointer-events-none" />

      {/* Main Container */}
      <div className="w-full max-w-md relative z-10 space-y-6">
        {/* Emblem & Branding */}
        <div className="text-center space-y-3">
          <div className="inline-flex items-center justify-center w-20 h-20 rounded-3xl bg-gradient-to-tr from-blue-700 via-indigo-600 to-amber-500 p-0.5 shadow-2xl shadow-blue-900/50">
            <div className="w-full h-full bg-slate-950 rounded-[22px] flex items-center justify-center">
              <Shield className="w-10 h-10 text-amber-400" />
            </div>
          </div>
          <div>
            <h1 className="text-2xl font-black tracking-tight text-white flex items-center justify-center gap-2">
              <span>TrueFile</span>
              <span className="text-xs uppercase font-extrabold tracking-widest bg-amber-500/10 text-amber-400 border border-amber-500/30 px-2.5 py-0.5 rounded-full">
                Police HQ
              </span>
            </h1>
            <p className="text-xs text-slate-400 font-medium mt-1">
              Sec 173 B.N.S.S. Police Investigation & FIR Command Center
            </p>
          </div>
        </div>

        {/* Login Card */}
        <div className="p-8 rounded-3xl bg-slate-900/90 border border-slate-800 backdrop-blur-xl shadow-2xl space-y-6">
          <div className="flex items-center justify-between border-b border-slate-800 pb-4">
            <div>
              <h2 className="text-base font-bold text-white">Officer Authentication</h2>
              <p className="text-xs text-slate-400">Restricted to authorized police personnel</p>
            </div>
            <div className="flex items-center space-x-1.5 text-[11px] font-mono">
              {serverStatus === 'online' ? (
                <span className="text-emerald-400 flex items-center gap-1 font-semibold">
                  <Wifi className="w-3 h-3" /> Server Online
                </span>
              ) : (
                <span className="text-rose-400 flex items-center gap-1 font-semibold">
                  <WifiOff className="w-3 h-3" /> Offline
                </span>
              )}
            </div>
          </div>

          {error && (
            <div className="p-3.5 rounded-2xl bg-rose-500/10 border border-rose-500/20 text-rose-300 text-xs flex items-start gap-2.5">
              <AlertCircle className="w-4 h-4 shrink-0 mt-0.5 text-rose-400" />
              <div className="leading-relaxed">{error}</div>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            {/* Email Field */}
            <div className="space-y-1.5">
              <label className="block text-xs font-semibold text-slate-300">
                Official Police Email
              </label>
              <div className="relative">
                <Mail className="w-4 h-4 text-slate-500 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="admin@police.com"
                  className="w-full bg-slate-950/80 border border-slate-700/80 rounded-xl pl-10 pr-4 py-2.5 text-xs text-white placeholder-slate-500 focus:outline-none focus:border-blue-500 transition font-mono"
                  autoComplete="username"
                  required
                />
              </div>
            </div>

            {/* Password Field */}
            <div className="space-y-1.5">
              <label className="block text-xs font-semibold text-slate-300">
                Passcode / Credentials
              </label>
              <div className="relative">
                <Lock className="w-4 h-4 text-slate-500 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="••••••••"
                  className="w-full bg-slate-950/80 border border-slate-700/80 rounded-xl pl-10 pr-10 py-2.5 text-xs text-white placeholder-slate-500 focus:outline-none focus:border-blue-500 transition font-mono"
                  autoComplete="current-password"
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-500 hover:text-slate-300"
                >
                  {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                </button>
              </div>
            </div>

            {/* Submit Button */}
            <button
              type="submit"
              disabled={loading}
              className="w-full bg-blue-600 hover:bg-blue-500 text-white font-bold py-3 px-4 rounded-xl shadow-lg shadow-blue-600/30 transition flex items-center justify-center space-x-2 text-xs uppercase tracking-wider disabled:opacity-50 mt-2"
            >
              {loading ? (
                <>
                  <div className="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin" />
                  <span>Verifying Credentials...</span>
                </>
              ) : (
                <>
                  <span>Sign In To Portal</span>
                  <ArrowRight className="w-4 h-4" />
                </>
              )}
            </button>
          </form>

          {/* Quick Helper Credentials */}
          <div className="pt-2 border-t border-slate-800 space-y-2">
            <button
              type="button"
              onClick={handleQuickDemo}
              className="w-full py-2 px-3 rounded-xl bg-slate-800/80 hover:bg-slate-700/80 border border-slate-700 text-xs font-semibold text-amber-300 transition flex items-center justify-center gap-2"
            >
              <span>Autofill Default Admin Credentials (admin@police.com / admin)</span>
            </button>

            <button
              type="button"
              onClick={handleInitAdmin}
              className="w-full text-center text-[11px] text-slate-400 hover:text-blue-400 py-1"
            >
              First time running? Click to initialize Admin in MongoDB database
            </button>
          </div>
        </div>

        {/* Backend Server Configuration */}
        <div className="text-center space-y-2">
          <div className="flex items-center justify-center gap-2">
            <button
              onClick={() => updateBackendUrl('https://smart-fir-backend.onrender.com')}
              className={`px-3 py-1.5 rounded-xl text-xs font-semibold border transition ${
                backendUrl.includes('onrender.com')
                  ? 'bg-blue-600/20 text-blue-300 border-blue-500/40 shadow-sm'
                  : 'bg-slate-900 text-slate-400 border-slate-800 hover:text-white'
              }`}
            >
              ☁️ Cloud (Render)
            </button>
            <button
              onClick={() => updateBackendUrl('http://localhost:5000')}
              className={`px-3 py-1.5 rounded-xl text-xs font-semibold border transition ${
                backendUrl.includes('localhost')
                  ? 'bg-blue-600/20 text-blue-300 border-blue-500/40 shadow-sm'
                  : 'bg-slate-900 text-slate-400 border-slate-800 hover:text-white'
              }`}
            >
              💻 Localhost (5000)
            </button>
            <button
              onClick={() => setShowConfig(!showConfig)}
              className="p-1.5 rounded-xl bg-slate-900 text-slate-400 border border-slate-800 hover:text-white text-xs"
              title="Custom Backend URL"
            >
              <Server className="w-3.5 h-3.5" />
            </button>
          </div>

          <div className="text-[11px] text-slate-400">
            Target: <span className="font-mono text-slate-300">{backendUrl}</span>
          </div>

          {showConfig && (
            <div className="mt-2 p-3.5 rounded-2xl bg-slate-900 border border-slate-800 text-left space-y-2.5">
              <label className="block text-[11px] font-semibold text-slate-300">Custom Backend Endpoint</label>
              <div className="flex gap-2">
                <input
                  type="text"
                  value={tempUrl}
                  onChange={(e) => setTempUrl(e.target.value)}
                  className="flex-1 bg-slate-950 border border-slate-700 rounded-xl px-3 py-1.5 text-xs text-white font-mono"
                  placeholder="https://smart-fir-backend.onrender.com"
                />
                <button
                  onClick={() => {
                    updateBackendUrl(tempUrl);
                    setShowConfig(false);
                  }}
                  className="px-3 py-1.5 bg-blue-600 hover:bg-blue-500 text-white rounded-xl text-xs font-semibold"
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

