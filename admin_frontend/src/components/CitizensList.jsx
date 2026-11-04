import React, { useState } from 'react';
import { Users, UserCheck, ShieldCheck, Search, Mail, Phone, Calendar, FileText, CheckCircle2 } from 'lucide-react';

export const CitizensList = ({ firs = [] }) => {
  const [search, setSearch] = useState('');

  // Extract unique complainants from FIRs or users
  const citizenMap = {};
  firs.forEach(f => {
    const key = f.email || f.complainant_phone || f.complainant_name || 'Anonymous';
    if (!citizenMap[key]) {
      citizenMap[key] = {
        name: f.complainant_name || 'Citizen',
        email: f.email || 'N/A',
        phone: f.complainant_phone || 'N/A',
        address: f.complainant_address || 'N/A',
        dob: f.complainant_dob_year || 'N/A',
        firCount: 0,
        firs: [],
        verified: !!(f.complainant_dob_year && f.complainant_name),
      };
    }
    citizenMap[key].firCount += 1;
    citizenMap[key].firs.push(f.fir_id);
  });

  const citizens = Object.values(citizenMap).filter(c => {
    if (!search.trim()) return true;
    const q = search.toLowerCase();
    return c.name.toLowerCase().includes(q) || c.email.toLowerCase().includes(q) || c.phone.toLowerCase().includes(q);
  });

  return (
    <div className="space-y-4">
      {/* Search Header */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3 p-4 rounded-2xl bg-slate-900 border border-slate-800">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search citizen by name, email, phone..."
            className="w-full bg-slate-950/80 border border-slate-700/80 rounded-xl pl-10 pr-4 py-2 text-xs text-white placeholder-slate-500 focus:outline-none focus:border-blue-500"
          />
        </div>

        <div className="text-xs text-slate-400">
          Total Registered Complainants: <span className="font-bold text-white">{citizens.length}</span>
        </div>
      </div>

      {/* Citizens Grid / Table */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {citizens.length === 0 ? (
          <div className="col-span-full py-16 text-center text-slate-500 text-sm">
            No citizen records found.
          </div>
        ) : (
          citizens.map((citizen, idx) => (
            <div
              key={idx}
              className="p-5 rounded-2xl bg-slate-900 border border-slate-800 hover:border-slate-700 transition shadow-lg space-y-3"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-center space-x-3">
                  <div className="w-10 h-10 rounded-full bg-blue-600/20 text-blue-400 border border-blue-500/30 flex items-center justify-center font-bold text-sm">
                    {citizen.name.charAt(0).toUpperCase()}
                  </div>
                  <div>
                    <h4 className="font-semibold text-white text-sm flex items-center gap-1.5">
                      {citizen.name}
                      {citizen.verified && (
                        <CheckCircle2 className="w-3.5 h-3.5 text-emerald-400" title="Profile KYC Verified" />
                      )}
                    </h4>
                    <p className="text-[11px] text-slate-400 flex items-center gap-1 font-mono">
                      <Mail className="w-3 h-3 text-slate-500" />
                      <span className="truncate max-w-[150px]">{citizen.email}</span>
                    </p>
                  </div>
                </div>

                <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-blue-500/10 text-blue-300 border border-blue-500/20 font-mono">
                  {citizen.firCount} FIR{citizen.firCount > 1 ? 's' : ''}
                </span>
              </div>

              <div className="space-y-1.5 text-xs text-slate-300 pt-2 border-t border-slate-800/80">
                <div className="flex items-center justify-between text-[11px]">
                  <span className="text-slate-500">Phone:</span>
                  <span className="font-mono text-slate-200">{citizen.phone}</span>
                </div>
                <div className="flex items-center justify-between text-[11px]">
                  <span className="text-slate-500">DOB / Age:</span>
                  <span>{citizen.dob}</span>
                </div>
                <div className="text-[11px] pt-1">
                  <span className="text-slate-500 block">Address:</span>
                  <span className="text-slate-300 truncate block">{citizen.address}</span>
                </div>
              </div>

              <div className="pt-2 flex items-center justify-between text-[11px] text-slate-400 border-t border-slate-800/60">
                <span className="text-[10px] font-mono text-slate-500">
                  Case IDs: {citizen.firs.slice(0, 2).join(', ')}{citizen.firs.length > 2 ? '...' : ''}
                </span>
                <span className="text-emerald-400 font-medium text-[10px]">Verified KYC</span>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};

