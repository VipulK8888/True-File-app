import React, { useState, useEffect } from 'react';
import { useAuth } from '../context/AuthContext';
import { RefreshCw, Wifi, WifiOff, LogOut, Settings, Clock, UserCheck } from 'lucide-react';

export const Navbar = ({ onOpenSettings, onRefresh, isRefreshing }) => {
  const { user, logout, serverStatus, backendUrl } = useAuth();
  const [time, setTime] = useState("");

  useEffect(() => {
    const update = () => {
      const now = new Date();
      setTime(now.toLocaleTimeString('en-IN', {
        timeZone: 'Asia/Kolkata',
        hour12: true,
        hour: '2-digit',
        minute: '2-digit',
        second: '2-digit'
      }) + " IST");
    };
    update();
    const interval = setInterval(update, 1000);
    return () => clearInterval(interval);
  }, []);

  return (
    <header className="h-16 bg-[#0B0F19] text-white px-6 flex items-center justify-between sticky top-0 z-30 shadow-md border-b border-[#1E293B]">
      {/* Left: TrueFile Logo & Title */}
      <div className="flex items-center space-x-3.5">
        <div className="p-1 bg-white rounded-full border border-[#F5B82A]/50 shadow-sm shrink-0">
          <img 
            src="/logo.png" 
            alt="TrueFile Logo" 
            className="w-8 h-8 rounded-full object-cover" 
            onError={(e) => { e.target.style.display = 'none'; }}
          />
        </div>

        <div>
          <div className="flex items-center space-x-2">
            <span className="font-outfit font-extrabold text-white text-lg tracking-tight">TrueFile</span>
            <span className="text-[10px] uppercase font-bold tracking-widest bg-[#F5B82A]/20 text-[#F5B82A] border border-[#F5B82A]/40 px-2 py-0.5 rounded-full font-outfit">
              Admin Portal
            </span>
          </div>
          <p className="text-[11px] text-[#94A3B8] font-medium hidden sm:block">
            B.N.S.S. Sec 173 Central FIR Intelligence & Police Command
          </p>
        </div>
      </div>

      {/* Center: Live Clock & Server Health */}
      <div className="hidden lg:flex items-center space-x-5 text-xs">
        {/* Clock */}
        <div className="flex items-center space-x-2 px-3 py-1.5 rounded-xl bg-[#161F30] border border-[#27354A]">
          <Clock className="w-3.5 h-3.5 text-[#F5B82A]" />
          <span className="font-mono font-semibold tracking-wider text-slate-200">{time}</span>
        </div>

        {/* Backend Status */}
        <div 
          onClick={onOpenSettings}
          className="flex items-center space-x-2 px-3 py-1.5 rounded-xl bg-[#161F30] border border-[#27354A] cursor-pointer hover:border-[#F5B82A]/50 transition"
          title={`Backend Server: ${backendUrl}`}
        >
          {serverStatus === "online" ? (
            <>
              <span className="relative flex h-2 w-2">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
              </span>
              <span className="text-emerald-400 font-medium flex items-center gap-1 text-[11px]">
                <Wifi className="w-3 h-3" /> Online: {backendUrl.replace(/^https?:\/\//, '').slice(0, 24)}...
              </span>
            </>
          ) : serverStatus === "checking" ? (
            <>
              <RefreshCw className="w-3 h-3 text-[#F5B82A] animate-spin" />
              <span className="text-[#F5B82A] font-medium text-[11px]">Connecting...</span>
            </>
          ) : (
            <>
              <span className="relative inline-flex rounded-full h-2 w-2 bg-rose-500"></span>
              <span className="text-rose-400 font-medium flex items-center gap-1 text-[11px]">
                <WifiOff className="w-3 h-3" /> Offline
              </span>
            </>
          )}
        </div>
      </div>

      {/* Right: Actions, Officer Profile & Logout */}
      <div className="flex items-center space-x-2.5">
        {/* Refresh */}
        <button
          onClick={onRefresh}
          disabled={isRefreshing}
          className="p-2 rounded-xl bg-[#161F30] hover:bg-[#1E293B] text-slate-300 hover:text-white border border-[#27354A] transition"
          title="Refresh Data"
        >
          <RefreshCw className={`w-4 h-4 ${isRefreshing ? 'animate-spin text-[#F5B82A]' : ''}`} />
        </button>

        {/* Settings */}
        <button
          onClick={onOpenSettings}
          className="p-2 rounded-xl bg-[#161F30] hover:bg-[#1E293B] text-slate-300 hover:text-white border border-[#27354A] transition"
          title="Server & Connection Settings"
        >
          <Settings className="w-4 h-4" />
        </button>

        {/* Officer Profile Badge */}
        <div className="flex items-center space-x-2.5 pl-2.5 border-l border-[#27354A]">
          <div className="w-8 h-8 rounded-full bg-[#F5B82A] text-[#0B0F19] flex items-center justify-center font-outfit font-extrabold text-xs shadow-sm">
            {user?.name ? user.name.charAt(0).toUpperCase() : "A"}
          </div>
          <div className="hidden sm:block text-left">
            <div className="text-xs font-semibold text-white flex items-center gap-1 font-outfit">
              <span>{user?.name || "Admin"}</span>
              <UserCheck className="w-3 h-3 text-[#F5B82A]" />
            </div>
            <div className="text-[10px] text-[#94A3B8] font-mono tracking-tight">
              {user?.email || "admin@police.com"}
            </div>
          </div>

          {/* Logout */}
          <button
            onClick={logout}
            className="p-2 rounded-xl text-slate-400 hover:text-rose-400 hover:bg-rose-500/10 transition ml-1"
            title="Log Out of Police Portal"
          >
            <LogOut className="w-4 h-4" />
          </button>
        </div>
      </div>
    </header>
  );
};
