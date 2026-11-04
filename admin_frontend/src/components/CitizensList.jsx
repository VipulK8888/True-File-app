import React, { useState } from 'react';
import { Search, Mail, CheckCircle2 } from 'lucide-react';

export const CitizensList = ({ firs = [] }) => {
  const [search, setSearch] = useState('');

  const citizenMap = {};
  firs.forEach(f => {
    const key = f.email || f.complainant_phone || f.contact || f.complainant_name || f.name || 'Anonymous';
    if (!citizenMap[key]) {
      citizenMap[key] = {
        name: f.complainant_name || f.name || 'Citizen',
        email: f.email || 'N/A',
        phone: f.complainant_phone || f.contact || 'N/A',
        address: f.complainant_address || f.address || 'N/A',
        dob: f.complainant_dob_year || 'N/A',
        firCount: 0,
        firs: [],
        verified: !!(f.complainant_dob_year && (f.complainant_name || f.name)),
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
      {/* Search Bar */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3 p-4 rounded-[18px] bg-white border border-[#E2E8F0] shadow-sm">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-[#94A3B8] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search citizen by name, email, phone..."
            className="w-full bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl pl-10 pr-4 py-2 text-xs text-[#0F172A] placeholder-[#94A3B8] focus:outline-none focus:border-[#0B0F19] focus:bg-white"
          />
        </div>

        <div className="text-xs text-[#64748B] font-outfit">
          Total Registered Complainants: <span className="font-bold text-[#0F172A]">{citizens.length}</span>
        </div>
      </div>

      {/* Citizens Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {citizens.length === 0 ? (
          <div className="col-span-full py-16 text-center text-[#64748B] text-sm font-outfit">
            No citizen records found.
          </div>
        ) : (
          citizens.map((citizen, idx) => (
            <div
              key={idx}
              className="p-5 rounded-[18px] bg-white border border-[#E2E8F0] hover:shadow-md transition duration-150 shadow-sm space-y-3"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-center space-x-3">
                  <div className="w-10 h-10 rounded-full bg-[#0B0F19] text-[#F5B82A] flex items-center justify-center font-bold text-sm font-outfit shadow-sm">
                    {citizen.name.charAt(0).toUpperCase()}
                  </div>
                  <div>
                    <h4 className="font-semibold text-[#0F172A] text-sm flex items-center gap-1.5 font-outfit">
                      {citizen.name}
                      {citizen.verified && (
                        <CheckCircle2 className="w-3.5 h-3.5 text-[#10B981]" title="Profile KYC Verified" />
                      )}
                    </h4>
                    <p className="text-[11px] text-[#64748B] flex items-center gap-1 font-mono">
                      <Mail className="w-3 h-3 text-[#94A3B8]" />
                      <span className="truncate max-w-[150px]">{citizen.email}</span>
                    </p>
                  </div>
                </div>

                <span className="px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-[#F8FAFC] text-[#0F172A] border border-[#E2E8F0] font-mono">
                  {citizen.firCount} Case{citizen.firCount > 1 ? 's' : ''}
                </span>
              </div>

              <div className="space-y-1.5 text-xs text-[#0F172A] pt-2 border-t border-[#F1F5F9]">
                <div className="flex items-center justify-between text-[11px]">
                  <span className="text-[#64748B]">Phone:</span>
                  <span className="font-mono text-[#0F172A] font-medium">{citizen.phone}</span>
                </div>
                <div className="flex items-center justify-between text-[11px]">
                  <span className="text-[#64748B]">DOB / Age:</span>
                  <span>{citizen.dob}</span>
                </div>
                <div className="text-[11px] pt-1">
                  <span className="text-[#64748B] block">Address:</span>
                  <span className="text-[#0F172A] truncate block">{citizen.address}</span>
                </div>
              </div>

              <div className="pt-2 flex items-center justify-between text-[11px] text-[#64748B] border-t border-[#F1F5F9]">
                <span className="text-[10px] font-mono text-[#94A3B8]">
                  FIR: {citizen.firs.slice(0, 2).join(', ')}{citizen.firs.length > 2 ? '...' : ''}
                </span>
                <span className="text-[#059669] font-medium text-[10px] bg-[#ECFDF5] px-2 py-0.5 rounded border border-[#A7F3D0]">
                  KYC Verified
                </span>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
};
