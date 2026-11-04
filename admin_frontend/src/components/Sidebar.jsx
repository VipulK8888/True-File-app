import React from 'react';
import { 
  LayoutDashboard, 
  FileText, 
  Clock, 
  CheckCircle2, 
  XCircle, 
  Users, 
  BarChart3, 
  ShieldAlert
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
      badgeColor: 'bg-slate-100 text-[#0F172A] border-[#CBD5E1]',
    },
    {
      id: 'pending',
      label: 'Pending Review',
      icon: Clock,
      badge: counts.pending || null,
      badgeColor: 'bg-[#FFFBEB] text-[#D97706] border-[#FDE68A]',
    },
    {
      id: 'approved',
      label: 'Approved FIRs',
      icon: CheckCircle2,
      badge: counts.approved || null,
      badgeColor: 'bg-[#ECFDF5] text-[#059669] border-[#A7F3D0]',
    },
    {
      id: 'rejected',
      label: 'Rejected Complaints',
      icon: XCircle,
      badge: counts.rejected || null,
      badgeColor: 'bg-[#FEF2F2] text-[#DC2626] border-[#FECACA]',
    },
    {
      id: 'citizens',
      label: 'Citizens & KYC',
      icon: Users,
      badge: counts.citizens || null,
      badgeColor: 'bg-slate-100 text-[#0F172A] border-[#CBD5E1]',
    },
    {
      id: 'analytics',
      label: 'Crime Analytics',
      icon: BarChart3,
      badge: null,
    },
  ];

  return (
    <aside className="w-64 bg-white border-r border-[#E2E8F0] flex flex-col justify-between shrink-0 min-h-[calc(100vh-4rem)]">
      <div className="p-4 space-y-6">
        <div>
          <div className="px-3 text-[11px] font-bold text-[#64748B] uppercase tracking-wider mb-2 font-outfit">
            Investigation Menu
          </div>
          <nav className="space-y-1">
            {menuItems.map((item) => {
              const Icon = item.icon;
              const isActive = activeTab === item.id;
              return (
                <button
                  key={item.id}
                  onClick={() => setActiveTab(item.id)}
                  className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold font-outfit transition duration-150 ${
                    isActive
                      ? 'bg-[#0B0F19] text-white shadow-sm'
                      : 'text-[#64748B] hover:text-[#0F172A] hover:bg-[#F8FAFC]'
                  }`}
                >
                  <div className="flex items-center space-x-3">
                    <Icon className={`w-4 h-4 ${isActive ? 'text-[#F5B82A]' : 'text-[#64748B]'}`} />
                    <span>{item.label}</span>
                  </div>
                  {item.badge !== null && item.badge !== undefined && (
                    <span
                      className={`text-[11px] px-2 py-0.5 rounded-full border font-mono font-bold ${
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

        {/* Legal Framework Box matching TrueFile App */}
        <div className="p-3.5 rounded-xl bg-[#F8FAFC] border border-[#E2E8F0] text-xs text-[#64748B] space-y-1.5">
          <div className="flex items-center space-x-1.5 text-[#0F172A] font-bold text-[11px] uppercase tracking-wide font-outfit">
            <ShieldAlert className="w-3.5 h-3.5 text-[#D97706]" />
            <span>Legal Framework</span>
          </div>
          <p className="text-[11px] leading-relaxed text-[#64748B]">
            Official FIR registration under <strong className="text-[#0F172A]">Sec 173 B.N.S.S.</strong> (replacing Cr.P.C. 154) with <strong className="text-[#0F172A]">BNS (2023)</strong>.
          </p>
        </div>
      </div>

      {/* Footer Info */}
      <div className="p-4 border-t border-[#F1F5F9] text-[11px] text-[#64748B] space-y-1">
        <div className="flex items-center justify-between font-outfit">
          <span className="font-semibold text-[#0F172A]">TrueFile Core</span>
          <span className="font-mono text-[#D97706] font-bold">v3.0 (2026)</span>
        </div>
        <p className="text-[10px] text-[#94A3B8]">Central Police Command Grid</p>
      </div>
    </aside>
  );
};
