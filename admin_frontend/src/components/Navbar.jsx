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
      }) + " IST");
    };
    update();
    const interval = setInterval(update, 1000);
    return () => clearInterval(interval);
  }, []);

  const isRender = backendUrl.includes("onrender.com");

  return (
    <header className="h-14 bg-[#0B0F19] text-white px-5 sm:px-6 flex items-center justify-between sticky top-0 z-30 border-b border-[#1E293B]/80 select-none">
      {/* Left: TrueFile Logo & Clean Title */}
      <div className="flex items-center space-x-3">
        <div className="w-8 h-8 rounded-full bg-white p-0.5 border border-[#F5B82A]/60 flex items-center justify-center shadow-sm shrink-0">
          <img 
            src="/logo.png" 
            alt="TrueFile Logo" 
            className="w-full h-full rounded-full object-cover" 
            onError={(e) => { e.target.style.display = 'none'; }}
          />
        </div>

        <div className="flex items-center space-x-2">
          <span className="font-outfit font-extrabold text-white text-base tracking-tight">TrueFile</span>
          <span className="text-[10px] uppercase font-bold tracking-wider bg-[#F5B82A]/15 text-[#F5B82A] border border-[#F5B82A]/30 px-2 py-0.5 rounded-full font-outfit">
            Admin
          </span>
        </div>
      </div>

      {/* Middle: Live Time & Server Status */}
      <div className="hidden md:flex items-center space-x-3 text-xs">
        {/* Live IST Clock */}
        <div className="flex items-center space-x-1.5 px-2.5 py-1 rounded-lg bg-[#161F30] border border-[#27354A] text-slate-300 font-mono text-[11px]">
          <Clock className="w-3 h-3 text-[#F5B82A]" />
          <span>{time}</span>
        </div>

        {/* Server Status Pill */}
        <button 
          onClick={onOpenSettings}
          className="flex items-center space-x-1.5 px-2.5 py-1 rounded-lg bg-[#161F30] border border-[#27354A] hover:border-[#F5B82A]/40 transition text-[11px]"
          title={`Backend Server: ${backendUrl} (Click to switch)`}
        >
          {serverStatus === "online" ? (
            <>
              <span className="relative flex h-2 w-2">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
              </span>
              <span className="text-emerald-400 font-medium">
                {isRender ? "Cloud (Render)" : "Localhost:5000"}
              </span>
            </>
          ) : serverStatus === "checking" ? (
            <>
              <RefreshCw className="w-3 h-3 text-[#F5B82A] animate-spin" />
              <span className="text-[#F5B82A]">Connecting...</span>
            </>
          ) : (
            <>
              <span className="w-2 h-2 rounded-full bg-rose-500"></span>
              <span className="text-rose-400 font-medium">Offline</span>
            </>
          )}
        </button>
      </div>

      {/* Right: Actions, Officer Profile & Logout */}
      <div className="flex items-center space-x-2">
        {/* Refresh */}
        <button
          onClick={onRefresh}
          disabled={isRefreshing}
          className="p-1.5 rounded-lg bg-[#161F30] hover:bg-[#1E293B] text-slate-300 hover:text-white border border-[#27354A] transition"
          title="Refresh Data"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin text-[#F5B82A]' : ''}`} />
        </button>

        {/* Settings */}
        <button
          onClick={onOpenSettings}
          className="p-1.5 rounded-lg bg-[#161F30] hover:bg-[#1E293B] text-slate-300 hover:text-white border border-[#27354A] transition"
          title="Connection Settings"
        >
          <Settings className="w-3.5 h-3.5" />
        </button>

        {/* Officer Profile Badge */}
        <div className="flex items-center space-x-2 pl-2 border-l border-[#27354A]">
          <div className="w-7 h-7 rounded-full bg-[#F5B82A] text-[#0B0F19] flex items-center justify-center font-outfit font-extrabold text-xs">
            {user?.name ? user.name.charAt(0).toUpperCase() : "A"}
          </div>
          <div className="hidden sm:block text-left leading-tight">
            <div className="text-xs font-semibold text-white font-outfit">
              {user?.name || "Admin"}
            </div>
            <div className="text-[10px] text-[#94A3B8] font-mono truncate max-w-[130px]">
              {user?.email || "admin@police.com"}
            </div>
          </div>

          <button
            onClick={logout}
            className="p-1.5 rounded-lg text-slate-400 hover:text-rose-400 hover:bg-rose-500/10 transition ml-0.5"
            title="Log Out"
          >
            <LogOut className="w-3.5 h-3.5" />
          </button>
        </div>
      </div>
    </header>
  );
};
