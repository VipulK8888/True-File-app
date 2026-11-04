import React, { useState, useEffect } from 'react';
import { useAuth } from '../context/AuthContext';
import { Shield, RefreshCw, Server, Wifi, WifiOff, LogOut, Settings, Clock, UserCheck } from 'lucide-react';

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
    <header className="h-16 bg-slate-900/90 backdrop-blur-md border-b border-slate-800 px-6 flex items-center justify-between sticky top-0 z-30">
      {/* Left: Branding & Station */}
      <div className="flex items-center space-x-4">
        <div className="flex items-center space-x-3">
          <div className="w-10 h-10 rounded-xl bg-gradient-to-tr from-blue-700 via-indigo-600 to-amber-500 p-0.5 shadow-lg shadow-blue-900/40">
            <div className="w-full h-full bg-slate-950 rounded-[10px] flex items-center justify-center">
              <Shield className="w-5 h-5 text-amber-400" />
            </div>
          </div>
          <div>
            <div className="flex items-center space-x-2">
              <span className="font-extrabold tracking-tight text-white text-lg">TrueFile</span>
              <span className="text-[10px] uppercase font-bold tracking-widest bg-amber-500/10 text-amber-400 border border-amber-500/30 px-2 py-0.5 rounded-full">
                Police Command
              </span>
            </div>
            <p className="text-xs text-slate-400 font-medium">B.N.S.S. 173 Central FIR Intelligence & Verification</p>
          </div>
        </div>
      </div>

      {/* Middle: Live Clock & Server Health */}
      <div className="hidden lg:flex items-center space-x-6 text-xs text-slate-300">
        {/* Clock */}
        <div className="flex items-center space-x-2 px-3 py-1.5 rounded-lg bg-slate-800/60 border border-slate-700/50">
          <Clock className="w-3.5 h-3.5 text-blue-400 animate-pulse" />
          <span className="font-mono font-semibold tracking-wider text-slate-200">{time}</span>
        </div>

        {/* Backend Status */}
        <div 
          onClick={onOpenSettings}
          className="flex items-center space-x-2 px-3 py-1.5 rounded-lg bg-slate-800/60 border border-slate-700/50 cursor-pointer hover:border-slate-600 transition"
          title={`Backend Server: ${backendUrl}`}
        >
          {serverStatus === "online" ? (
            <>
              <span className="relative flex h-2.5 w-2.5">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                <span className="relative inline-flex rounded-full h-2.5 w-2.5 bg-emerald-500"></span>
              </span>
              <span className="text-emerald-400 font-medium flex items-center gap-1">
                <Wifi className="w-3 h-3" /> Online: {backendUrl.replace(/^https?:\/\//, '')}
              </span>
            </>
          ) : serverStatus === "checking" ? (
            <>
              <RefreshCw className="w-3 h-3 text-amber-400 animate-spin" />
              <span className="text-amber-400 font-medium">Connecting...</span>
            </>
          ) : (
            <>
              <span className="relative flex h-2.5 w-2.5">
                <span className="relative inline-flex rounded-full h-2.5 w-2.5 bg-rose-500"></span>
              </span>
              <span className="text-rose-400 font-medium flex items-center gap-1">
                <WifiOff className="w-3 h-3" /> Disconnected
              </span>
            </>
          )}
        </div>
      </div>

      {/* Right: Actions, Officer Profile & Logout */}
      <div className="flex items-center space-x-3">
        {/* Refresh Button */}
        <button
          onClick={onRefresh}
          disabled={isRefreshing}
          className="p-2 rounded-lg bg-slate-800/80 text-slate-300 hover:text-white hover:bg-slate-700/80 border border-slate-700 transition"
          title="Refresh Data"
        >
          <RefreshCw className={`w-4 h-4 ${isRefreshing ? 'animate-spin text-blue-400' : ''}`} />
        </button>

        {/* Settings Button */}
        <button
          onClick={onOpenSettings}
          className="p-2 rounded-lg bg-slate-800/80 text-slate-300 hover:text-white hover:bg-slate-700/80 border border-slate-700 transition"
          title="Server & Portal Settings"
        >
          <Settings className="w-4 h-4" />
        </button>

        {/* Officer Card */}
        <div className="flex items-center space-x-3 pl-3 border-l border-slate-800">
          <div className="w-9 h-9 rounded-full bg-gradient-to-br from-blue-600 to-slate-800 flex items-center justify-center border border-blue-500/40 text-blue-200 font-bold text-sm shadow-md">
            {user?.name ? user.name.charAt(0).toUpperCase() : "A"}
          </div>
          <div className="hidden sm:block text-left">
            <div className="text-xs font-semibold text-white flex items-center gap-1">
              <span>{user?.name || "Admin Officer"}</span>
              <UserCheck className="w-3 h-3 text-blue-400" />
            </div>
            <div className="text-[10px] text-slate-400 font-mono tracking-tight">
              {user?.email || "admin@police.com"}
            </div>
          </div>

          {/* Logout */}
          <button
            onClick={logout}
            className="p-2 rounded-lg text-slate-400 hover:text-rose-400 hover:bg-rose-500/10 border border-transparent hover:border-rose-500/20 transition ml-2"
            title="Log Out of Police Portal"
          >
            <LogOut className="w-4 h-4" />
          </button>
        </div>
      </div>
    </header>
  );
};

