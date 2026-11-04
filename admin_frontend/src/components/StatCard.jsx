import React from 'react';

export const StatCard = ({ title, value, subtitle, icon: Icon, color = 'obsidian', trend, onClick }) => {
  const colorMap = {
    obsidian: {
      text: 'text-[#0F172A]',
      iconBg: 'bg-slate-100 text-[#0F172A]',
    },
    amber: {
      text: 'text-[#D97706]',
      iconBg: 'bg-[#FFFBEB] text-[#D97706] border border-[#FDE68A]',
    },
    emerald: {
      text: 'text-[#059669]',
      iconBg: 'bg-[#ECFDF5] text-[#059669] border border-[#A7F3D0]',
    },
    red: {
      text: 'text-[#DC2626]',
      iconBg: 'bg-[#FEF2F2] text-[#DC2626] border border-[#FECACA]',
    },
    gold: {
      text: 'text-[#B45309]',
      iconBg: 'bg-[#FEF3C7] text-[#B45309] border border-[#FCD34D]',
    },
  };

  const scheme = colorMap[color] || colorMap.obsidian;

  return (
    <div 
      onClick={onClick}
      className={`p-4 sm:p-5 rounded-[16px] bg-white border border-[#E2E8F0] shadow-sm hover:shadow-md transition-all duration-150 ${onClick ? 'cursor-pointer hover:border-slate-300' : ''}`}
    >
      <div className="flex items-start justify-between">
        <div>
          <p className="text-[11px] font-semibold text-[#64748B] uppercase tracking-wider font-outfit">{title}</p>
          <h3 className={`text-2xl font-extrabold mt-1 font-outfit tracking-tight ${scheme.text}`}>{value}</h3>
          {subtitle && (
            <p className="text-[11px] text-[#64748B] mt-1 flex items-center gap-1.5">
              {trend && (
                <span className="font-semibold text-emerald-600 font-outfit">{trend}</span>
              )}
              <span>{subtitle}</span>
            </p>
          )}
        </div>
        <div className={`p-2.5 rounded-xl ${scheme.iconBg}`}>
          <Icon className="w-4 h-4" />
        </div>
      </div>
    </div>
  );
};
