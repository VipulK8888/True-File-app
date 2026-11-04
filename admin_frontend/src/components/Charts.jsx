import React from 'react';
import { Shield, PieChart } from 'lucide-react';

export const CrimeTypeBarChart = ({ firs = [] }) => {
  const counts = {};
  firs.forEach((f) => {
    const type = f.crime_type || "General Offence";
    counts[type] = (counts[type] || 0) + 1;
  });

  const sorted = Object.entries(counts)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 6);

  const maxVal = sorted.length > 0 ? Math.max(...sorted.map(([, v]) => v), 1) : 1;

  const barGradients = [
    'bg-[#0B0F19]',
    'bg-[#F5B82A]',
    'bg-[#10B981]',
    'bg-[#3B82F6]',
    'bg-[#8B5CF6]',
    'bg-[#EF4444]',
  ];

  return (
    <div className="p-6 rounded-[18px] bg-white border border-[#E2E8F0] shadow-sm">
      <div className="flex items-center justify-between mb-5">
        <div>
          <h4 className="text-base font-bold text-[#0F172A] flex items-center gap-2 font-outfit">
            <Shield className="w-4 h-4 text-[#F5B82A]" />
            Crime Classifications Breakdown
          </h4>
          <p className="text-xs text-[#64748B] mt-0.5">Categorized under Bharatiya Nyaya Sanhita (BNS)</p>
        </div>
        <span className="text-xs font-mono font-bold px-2.5 py-1 bg-[#F8FAFC] text-[#0F172A] rounded-lg border border-[#E2E8F0]">
          {firs.length} Total Reports
        </span>
      </div>

      {sorted.length === 0 ? (
        <div className="h-44 flex items-center justify-center text-[#94A3B8] text-sm">
          No FIR data recorded yet
        </div>
      ) : (
        <div className="space-y-3.5">
          {sorted.map(([type, count], idx) => {
            const pct = Math.round((count / maxVal) * 100);
            return (
              <div key={type} className="space-y-1.5">
                <div className="flex justify-between text-xs font-medium">
                  <span className="text-[#0F172A] font-semibold truncate max-w-[240px] font-outfit">{type}</span>
                  <span className="text-[#64748B] font-mono font-semibold">
                    {count} <span className="text-[#94A3B8]">({Math.round((count / (firs.length || 1)) * 100)}%)</span>
                  </span>
                </div>
                <div className="h-2.5 w-full bg-[#F1F5F9] rounded-full overflow-hidden p-0.5">
                  <div
                    className={`h-full rounded-full ${barGradients[idx % barGradients.length]} transition-all duration-500`}
                    style={{ width: `${Math.max(pct, 5)}%` }}
                  />
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};

export const StatusDonutChart = ({ pending = 0, approved = 0, rejected = 0 }) => {
  const total = pending + approved + rejected;
  const pPending = total > 0 ? (pending / total) * 100 : 0;
  const pApproved = total > 0 ? (approved / total) * 100 : 0;
  const pRejected = total > 0 ? (rejected / total) * 100 : 0;

  return (
    <div className="p-6 rounded-[18px] bg-white border border-[#E2E8F0] shadow-sm flex flex-col justify-between">
      <div>
        <div className="flex items-center justify-between mb-4">
          <div>
            <h4 className="text-base font-bold text-[#0F172A] flex items-center gap-2 font-outfit">
              <PieChart className="w-4 h-4 text-[#10B981]" />
              FIR Verification Status
            </h4>
            <p className="text-xs text-[#64748B] mt-0.5">Approved vs Pending Review</p>
          </div>
        </div>

        {/* Visual Progress bar stack */}
        <div className="mt-4 mb-6">
          <div className="h-3 w-full bg-[#F1F5F9] rounded-full overflow-hidden flex">
            <div style={{ width: `${pApproved}%` }} className="bg-[#10B981] h-full transition-all" title={`Approved: ${approved}`} />
            <div style={{ width: `${pPending}%` }} className="bg-[#F59E0B] h-full transition-all" title={`Pending: ${pending}`} />
            <div style={{ width: `${pRejected}%` }} className="bg-[#EF4444] h-full transition-all" title={`Rejected: ${rejected}`} />
          </div>
        </div>

        {/* Legend with numbers */}
        <div className="space-y-2.5">
          <div className="flex items-center justify-between p-2.5 rounded-xl bg-[#F8FAFC] border border-[#E2E8F0]">
            <div className="flex items-center space-x-2.5">
              <span className="w-2.5 h-2.5 rounded-full bg-[#10B981]"></span>
              <span className="text-xs font-semibold text-[#0F172A] font-outfit">Approved & Registered</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-[#0F172A] font-mono">{approved}</span>
              <span className="text-[10px] text-[#64748B] ml-1">({Math.round(pApproved)}%)</span>
            </div>
          </div>

          <div className="flex items-center justify-between p-2.5 rounded-xl bg-[#F8FAFC] border border-[#E2E8F0]">
            <div className="flex items-center space-x-2.5">
              <span className="w-2.5 h-2.5 rounded-full bg-[#F59E0B]"></span>
              <span className="text-xs font-semibold text-[#0F172A] font-outfit">Pending Investigation</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-[#0F172A] font-mono">{pending}</span>
              <span className="text-[10px] text-[#64748B] ml-1">({Math.round(pPending)}%)</span>
            </div>
          </div>

          <div className="flex items-center justify-between p-2.5 rounded-xl bg-[#F8FAFC] border border-[#E2E8F0]">
            <div className="flex items-center space-x-2.5">
              <span className="w-2.5 h-2.5 rounded-full bg-[#EF4444]"></span>
              <span className="text-xs font-semibold text-[#0F172A] font-outfit">Rejected / Flagged</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-[#0F172A] font-mono">{rejected}</span>
              <span className="text-[10px] text-[#64748B] ml-1">({Math.round(pRejected)}%)</span>
            </div>
          </div>
        </div>
      </div>

      <div className="pt-4 border-t border-[#F1F5F9] mt-4 flex items-center justify-between text-xs text-[#64748B]">
        <span>Resolution Rate:</span>
        <span className="font-mono font-bold text-[#10B981]">
          {total > 0 ? Math.round(((approved + rejected) / total) * 100) : 0}% Processed
        </span>
      </div>
    </div>
  );
};
