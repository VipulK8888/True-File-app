import React, { useState } from 'react';
import { useAuth } from '../context/AuthContext';
import { ApiService } from '../services/api';
import { X, Server, Wifi, RefreshCw, Check, AlertCircle, ShieldPlus } from 'lucide-react';

export const SettingsModal = ({ onClose }) => {
  const { backendUrl, updateBackendUrl, serverStatus, checkServer } = useAuth();
  const [urlInput, setUrlInput] = useState(backendUrl);
  const [msg, setMsg] = useState('');
  const [isTesting, setIsTesting] = useState(false);
  const [adminCreating, setAdminCreating] = useState(false);
  const [adminMsg, setAdminMsg] = useState('');

  const handleSave = () => {
    updateBackendUrl(urlInput);
    setMsg('Backend URL updated.');
    setTimeout(() => setMsg(''), 2500);
  };

  const handleTest = async () => {
    setIsTesting(true);
    setMsg('');
    const online = await checkServer();
    setIsTesting(false);
    setMsg(online ? '✅ Connection successful!' : '❌ Connection refused. Ensure Flask is running.');
  };

  const handleCreateAdmin = async () => {
    setAdminCreating(true);
    setAdminMsg('');
    try {
      const res = await ApiService.createAdmin();
      setAdminMsg(typeof res === 'string' ? res : 'Admin initialized.');
    } catch (e) {
      setAdminMsg(`Error: ${e.message}`);
    } finally {
      setAdminCreating(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-slate-950/80 backdrop-blur-sm flex items-center justify-center p-4">
      <div className="w-full max-w-md bg-slate-900 border border-slate-700 rounded-3xl shadow-2xl overflow-hidden p-6 space-y-6">
        <div className="flex items-center justify-between border-b border-slate-800 pb-4">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-blue-600/10 text-blue-400 rounded-xl border border-blue-500/20">
              <Server className="w-5 h-5" />
            </div>
            <div>
              <h3 className="text-base font-bold text-white">System & Server Settings</h3>
              <p className="text-xs text-slate-400">Configure TrueFile Backend Connection</p>
            </div>
          </div>
          <button onClick={onClose} className="p-2 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-400 hover:text-white">
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Backend URL Config */}
        <div className="space-y-3">
          <div className="flex items-center justify-between">
            <label className="block text-xs font-semibold text-slate-300">
              Backend API URL
            </label>
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                onClick={() => setUrlInput('https://smart-fir-backend.onrender.com')}
                className="text-[10px] px-2 py-0.5 rounded bg-blue-600/20 text-blue-300 border border-blue-500/30 font-medium"
              >
                ☁️ Render
              </button>
              <button
                type="button"
                onClick={() => setUrlInput('http://localhost:5000')}
                className="text-[10px] px-2 py-0.5 rounded bg-slate-800 text-slate-300 border border-slate-700 font-medium"
              >
                💻 Localhost
              </button>
            </div>
          </div>
          <div className="flex items-center space-x-2">
            <input
              type="text"
              value={urlInput}
              onChange={(e) => setUrlInput(e.target.value)}
              placeholder="https://smart-fir-backend.onrender.com"
              className="flex-1 bg-slate-950 border border-slate-700 rounded-xl px-3.5 py-2.5 text-xs text-white focus:outline-none focus:border-blue-500 font-mono"
            />
            <button
              onClick={handleSave}
              className="px-4 py-2.5 bg-blue-600 hover:bg-blue-500 text-white font-semibold text-xs rounded-xl shadow transition"
            >
              Save
            </button>
          </div>
          <p className="text-[11px] text-slate-500">
            Default local: <code className="text-slate-300">http://localhost:5000</code> or your deployed Render backend.
          </p>

          <div className="flex items-center justify-between pt-1">
            <button
              onClick={handleTest}
              disabled={isTesting}
              className="flex items-center space-x-1.5 text-xs text-blue-400 hover:text-blue-300 transition"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${isTesting ? 'animate-spin' : ''}`} />
              <span>Test Connectivity</span>
            </button>
            {msg && <span className="text-xs font-semibold text-amber-300">{msg}</span>}
          </div>
        </div>

        {/* Admin Setup Helper */}
        <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-3">
          <div className="flex items-center space-x-2 text-xs font-bold text-amber-400">
            <ShieldPlus className="w-4 h-4" />
            <span>Default Police Admin Credentials</span>
          </div>
          <p className="text-[11px] text-slate-400 leading-relaxed">
            Email: <code className="text-white font-mono">admin@police.com</code><br />
            Password: <code className="text-white font-mono">admin</code>
          </p>
          <button
            onClick={handleCreateAdmin}
            disabled={adminCreating}
            className="w-full py-2 px-3 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-700 text-slate-200 text-xs font-semibold transition"
          >
            {adminCreating ? 'Initializing...' : 'Verify / Initialize Default Admin in MongoDB'}
          </button>
          {adminMsg && (
            <p className="text-[11px] text-emerald-400 text-center font-medium">{adminMsg}</p>
          )}
        </div>

        <div className="pt-2 border-t border-slate-800 flex justify-end">
          <button
            onClick={onClose}
            className="px-4 py-2 bg-slate-800 hover:bg-slate-700 text-slate-300 text-xs font-semibold rounded-xl"
          >
            Close
          </button>
        </div>
      </div>
    </div>
  );
};

