import React from 'react';
import { 
  LayoutDashboard, 
  FileText, 
  Clock, 
  CheckCircle2, 
  XCircle, 
  Users, 
  BarChart3, 
  ShieldCheck,
  Globe,
  MapPin,
  Scale,
  History
} from 'lucide-react';

export const Sidebar = ({ activeTab, setActiveTab, counts = {} }) => {
  const menuItems = [
    {
      id: 'dashboard',
      label: 'Overview',
      icon: LayoutDashboard,
      badge: null,
    },
    {
      id: 'firs',
      label: 'Citizen Drafts',
      icon: FileText,
      badge: counts.total || null,
      badgeColor: 'bg-slate-100 text-[#0F172A]',
    },
    {
      id: 'pending',
      label: 'Pending Review',
      icon: Clock,
      badge: counts.pending || null,
      badgeColor: 'bg-[#FFFBEB] text-[#D97706] font-bold',
    },
    {
      id: 'approved',
      label: 'Approved',
      icon: CheckCircle2,
      badge: counts.approved || null,
      badgeColor: 'bg-[#ECFDF5] text-[#059669]',
    },
    {
      id: 'rejected',
      label: 'Rejected',
      icon: XCircle,
      badge: counts.rejected || null,
      badgeColor: 'bg-[#FEF2F2] text-[#DC2626]',
    },
    {
      id: 'citizens',
      label: 'Citizens & Opt. KYC',
      icon: Users,
      badge: counts.citizens || null,
      badgeColor: 'bg-slate-100 text-[#0F172A]',
    },
    {
      id: 'portals',
      label: 'Official Portals',
      icon: Globe,
      badge: null,
    },
    {
      id: 'jurisdiction',
      label: 'Jurisdiction Map',
      icon: MapPin,
      badge: null,
    },
    {
      id: 'legal',
      label: 'Legal Reference',
      icon: Scale,
      badge: null,
    },
    {
      id: 'audit',
      label: 'Audit Logs',
      icon: History,
      badge: null,
    },
    {
      id: 'analytics',
      label: 'Analytics',
      icon: BarChart3,
      badge: null,
    },
  ];

  return (
    <aside className="w-56 bg-white border-r border-[#E2E8F0] flex flex-col justify-between shrink-0 min-h-[calc(100vh-3.5rem)] select-none">
      <div className="p-3.5 space-y-4">
        <nav className="space-y-1">
          {menuItems.map((item) => {
            const Icon = item.icon;
            const isActive = activeTab === item.id;
            return (
              <button
                key={item.id}
                onClick={() => setActiveTab(item.id)}
                className={`w-full flex items-center justify-between px-3 py-2 rounded-xl text-xs font-semibold font-outfit transition-all duration-150 ${
                  isActive
                    ? 'bg-[#0B0F19] text-white shadow-sm'
                    : 'text-[#64748B] hover:text-[#0F172A] hover:bg-[#F8FAFC]'
                }`}
              >
                <div className="flex items-center space-x-2.5">
                  <Icon className={`w-4 h-4 ${isActive ? 'text-[#F5B82A]' : 'text-[#64748B]'}`} />
                  <span>{item.label}</span>
                </div>
                {item.badge !== null && item.badge !== undefined && (
                  <span
                    className={`text-[11px] px-2 py-0.5 rounded-full font-mono font-bold ${
                      isActive
                        ? 'bg-white/20 text-white'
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

      {/* Clean Legal Footer */}
      <div className="p-3.5 border-t border-[#F1F5F9] text-[11px] text-[#64748B] space-y-1">
        <div className="flex items-center space-x-1.5 text-[#0F172A] font-semibold font-outfit">
          <ShieldCheck className="w-3.5 h-3.5 text-[#D97706]" />
          <span>B.N.S.S. Sec 173</span>
        </div>
        <p className="text-[10px] text-[#94A3B8]">TrueFile Central Grid · v3.0</p>
      </div>
    </aside>
  );
};
