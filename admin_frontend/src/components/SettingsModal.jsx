import React, { useState } from 'react';
import { useAuth } from '../context/AuthContext';
import { ApiService } from '../services/api';
import { X, Server, RefreshCw, ShieldPlus } from 'lucide-react';

export const SettingsModal = ({ onClose }) => {
  const { backendUrl, updateBackendUrl, checkServer } = useAuth();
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
    setMsg(online ? '✅ Connected successfully!' : '❌ Connection refused. Ensure server is online.');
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
    <div className="fixed inset-0 z-50 overflow-y-auto bg-slate-900/50 backdrop-blur-sm flex items-center justify-center p-4">
      <div className="w-full max-w-md bg-white border border-[#E2E8F0] rounded-[24px] shadow-2xl overflow-hidden p-6 space-y-6">
        <div className="flex items-center justify-between border-b border-[#F1F5F9] pb-4">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-[#F8FAFC] text-[#0B0F19] rounded-xl border border-[#E2E8F0]">
              <Server className="w-5 h-5 text-[#D97706]" />
            </div>
            <div>
              <h3 className="text-base font-bold text-[#0F172A] font-outfit">System & Server Settings</h3>
              <p className="text-xs text-[#64748B]">Configure TrueFile Backend Connection</p>
            </div>
          </div>
          <button onClick={onClose} className="p-2 rounded-xl bg-[#F8FAFC] hover:bg-slate-100 text-[#64748B] hover:text-[#0F172A]">
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Backend URL Config */}
        <div className="space-y-3">
          <div className="flex items-center justify-between">
            <label className="block text-xs font-semibold text-[#0F172A] font-outfit">
              Backend API URL
            </label>
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                onClick={() => setUrlInput('https://smart-fir-backend.onrender.com')}
                className="text-[10px] px-2.5 py-0.5 rounded-full bg-[#0B0F19] text-[#F5B82A] font-medium font-outfit shadow-sm"
              >
                ☁️ Render
              </button>
              <button
                type="button"
                onClick={() => setUrlInput('http://localhost:5000')}
                className="text-[10px] px-2.5 py-0.5 rounded-full bg-[#F8FAFC] text-[#64748B] border border-[#E2E8F0] font-medium font-outfit hover:text-[#0F172A]"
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
              className="flex-1 bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl px-3.5 py-2.5 text-xs text-[#0F172A] focus:outline-none focus:border-[#0B0F19] font-mono"
            />
            <button
              onClick={handleSave}
              className="px-4 py-2.5 bg-[#0B0F19] hover:bg-slate-800 text-white font-semibold text-xs rounded-xl shadow-sm transition font-outfit"
            >
              Save
            </button>
          </div>

          <div className="flex items-center justify-between pt-1">
            <button
              onClick={handleTest}
              disabled={isTesting}
              className="flex items-center space-x-1.5 text-xs text-[#0B0F19] font-semibold hover:underline transition font-outfit"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${isTesting ? 'animate-spin' : ''}`} />
              <span>Test Connectivity</span>
            </button>
            {msg && <span className="text-xs font-semibold text-[#D97706]">{msg}</span>}
          </div>
        </div>

        {/* Admin Setup Helper */}
        <div className="p-4 rounded-[18px] bg-[#F8FAFC] border border-[#E2E8F0] space-y-2.5">
          <div className="flex items-center space-x-2 text-xs font-bold text-[#0F172A] font-outfit">
            <ShieldPlus className="w-4 h-4 text-[#D97706]" />
            <span>Default Police Admin Account</span>
          </div>
          <p className="text-[11px] text-[#64748B] leading-relaxed">
            Email: <code className="text-[#0F172A] font-mono font-bold">admin@police.com</code><br />
            Password: <code className="text-[#0F172A] font-mono font-bold">admin</code>
          </p>
          <button
            onClick={handleCreateAdmin}
            disabled={adminCreating}
            className="w-full py-2 px-3 rounded-xl bg-white hover:bg-slate-50 border border-[#E2E8F0] text-[#0F172A] text-xs font-semibold font-outfit transition"
          >
            {adminCreating ? 'Checking...' : 'Verify / Initialize Admin in Database'}
          </button>
          {adminMsg && (
            <p className="text-[11px] text-[#059669] text-center font-medium font-outfit">{adminMsg}</p>
          )}
        </div>

        <div className="pt-2 border-t border-[#F1F5F9] flex justify-end">
          <button
            onClick={onClose}
            className="px-4 py-2 bg-white hover:bg-slate-100 text-[#0F172A] border border-[#E2E8F0] text-xs font-semibold rounded-xl font-outfit"
          >
            Close
          </button>
        </div>
      </div>
    </div>
  );
};
