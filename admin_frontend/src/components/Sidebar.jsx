import React from 'react';
import { 
  LayoutDashboard, 
  FileText, 
  Clock, 
  CheckCircle2, 
  XCircle, 
  Users, 
  BarChart3, 
  Settings, 
  ShieldAlert,
  HelpCircle,
  FileCheck2
} from 'lucide-react';

export const Sidebar = ({ activeTab, setActiveTab, counts = {} }) => {
  const menuItems = [
    {
      id: 'dashboard',
      label: 'Command Overview',
      icon: LayoutDashboard,
      badge: null,
    },
    {
      id: 'firs',
      label: 'All FIR Records',
      icon: FileText,
      badge: counts.total || null,
      badgeColor: 'bg-blue-500/20 text-blue-300 border-blue-500/30',
    },
    {
      id: 'pending',
      label: 'Pending Action',
      icon: Clock,
      badge: counts.pending || null,
      badgeColor: 'bg-amber-500/20 text-amber-300 border-amber-500/30 animate-pulse',
    },
    {
      id: 'approved',
      label: 'Approved FIRs',
      icon: CheckCircle2,
      badge: counts.approved || null,
      badgeColor: 'bg-emerald-500/20 text-emerald-300 border-emerald-500/30',
    },
    {
      id: 'rejected',
      label: 'Rejected / Flagged',
      icon: XCircle,
      badge: counts.rejected || null,
      badgeColor: 'bg-rose-500/20 text-rose-300 border-rose-500/30',
    },
    {
      id: 'citizens',
      label: 'Citizens & KYC',
      icon: Users,
      badge: counts.citizens || null,
      badgeColor: 'bg-purple-500/20 text-purple-300 border-purple-500/30',
    },
    {
      id: 'analytics',
      label: 'Crime Analytics',
      icon: BarChart3,
      badge: null,
    },
  ];

  return (
    <aside className="w-64 bg-slate-900 border-r border-slate-800 flex flex-col justify-between shrink-0 min-h-[calc(100vh-4rem)]">
      <div className="p-4 space-y-6">
        {/* Section title */}
        <div>
          <div className="px-3 text-[11px] font-bold text-slate-400 uppercase tracking-wider mb-2">
            Main Investigation Portal
          </div>
          <nav className="space-y-1">
            {menuItems.map((item) => {
              const Icon = item.icon;
              const isActive = activeTab === item.id;
              return (
                <button
                  key={item.id}
                  onClick={() => setActiveTab(item.id)}
                  className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-sm font-medium transition ${
                    isActive
                      ? 'bg-blue-600 text-white shadow-lg shadow-blue-600/30 font-semibold'
                      : 'text-slate-400 hover:text-slate-200 hover:bg-slate-800/60'
                  }`}
                >
                  <div className="flex items-center space-x-3">
                    <Icon className={`w-4 h-4 ${isActive ? 'text-white' : 'text-slate-400'}`} />
                    <span>{item.label}</span>
                  </div>
                  {item.badge !== null && item.badge !== undefined && (
                    <span
                      className={`text-xs px-2 py-0.5 rounded-full border font-mono font-bold ${
                        isActive
                          ? 'bg-white/20 text-white border-white/30'
                          : item.badgeColor
                      }`}
                    >
                      {item.badge}
                    </span>
                  )}
                </button>
              );
            })}
          </nav>
        </div>

        {/* Quick Legal Reference Box */}
        <div className="p-3.5 rounded-xl bg-slate-950/60 border border-slate-800 text-xs text-slate-400 space-y-2">
          <div className="flex items-center space-x-1.5 text-amber-400 font-semibold text-[11px] uppercase tracking-wide">
            <ShieldAlert className="w-3.5 h-3.5" />
            <span>Legal Framework</span>
          </div>
          <p className="text-[11px] leading-relaxed text-slate-400">
            FIR filed under <strong className="text-slate-200">Sec 173 B.N.S.S.</strong> (Cr.P.C. 154) using <strong className="text-slate-200">Bharatiya Nyaya Sanhita (BNS)</strong>.
          </p>
        </div>
      </div>

      {/* Footer Info */}
      <div className="p-4 border-t border-slate-800/80 text-[11px] text-slate-400 space-y-1">
        <div className="flex items-center justify-between">
          <span className="font-semibold text-slate-400">Portal Version</span>
          <span className="font-mono text-blue-400">v2.4.0 (2026)</span>
        </div>
        <p className="text-[10px] text-slate-400">TrueFile State Police Security Grid</p>
      </div>
    </aside>
  );
};

