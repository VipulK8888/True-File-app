import React from 'react';
import { Shield, TrendingUp, AlertCircle, PieChart } from 'lucide-react';

export const CrimeTypeBarChart = ({ firs = [] }) => {
  // Aggregate crime types
  const counts = {};
  firs.forEach((f) => {
    const type = f.crime_type || "Other / Uncategorized";
    counts[type] = (counts[type] || 0) + 1;
  });

  const sorted = Object.entries(counts)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 6);

  const maxVal = sorted.length > 0 ? Math.max(...sorted.map(([, v]) => v), 1) : 1;

  const barColors = [
    'from-blue-600 to-indigo-500',
    'from-amber-500 to-orange-500',
    'from-emerald-500 to-teal-500',
    'from-purple-600 to-pink-500',
    'from-cyan-500 to-blue-500',
    'from-rose-500 to-red-500',
  ];

  return (
    <div className="p-6 rounded-2xl bg-slate-900 border border-slate-800 shadow-xl">
      <div className="flex items-center justify-between mb-5">
        <div>
          <h4 className="text-base font-bold text-white flex items-center gap-2">
            <Shield className="w-4 h-4 text-blue-400" />
            Top Crime Classifications
          </h4>
          <p className="text-xs text-slate-400 mt-0.5">Distribution according to Bharatiya Nyaya Sanhita (BNS)</p>
        </div>
        <span className="text-xs font-mono font-semibold px-2.5 py-1 bg-slate-800 text-slate-300 rounded-lg border border-slate-700">
          {firs.length} Total Cases
        </span>
      </div>

      {sorted.length === 0 ? (
        <div className="h-44 flex items-center justify-center text-slate-500 text-sm">
          No FIR data recorded yet
        </div>
      ) : (
        <div className="space-y-3.5">
          {sorted.map(([type, count], idx) => {
            const pct = Math.round((count / maxVal) * 100);
            return (
              <div key={type} className="space-y-1.5">
                <div className="flex justify-between text-xs font-medium">
                  <span className="text-slate-300 truncate max-w-[240px]">{type}</span>
                  <span className="text-slate-400 font-mono font-semibold">
                    {count} <span className="text-slate-500">({Math.round((count / (firs.length || 1)) * 100)}%)</span>
                  </span>
                </div>
                <div className="h-2.5 w-full bg-slate-800/80 rounded-full overflow-hidden p-0.5">
                  <div
                    className={`h-full rounded-full bg-gradient-to-r ${barColors[idx % barColors.length]} transition-all duration-500`}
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
    <div className="p-6 rounded-2xl bg-slate-900 border border-slate-800 shadow-xl flex flex-col justify-between">
      <div>
        <div className="flex items-center justify-between mb-4">
          <div>
            <h4 className="text-base font-bold text-white flex items-center gap-2">
              <PieChart className="w-4 h-4 text-emerald-400" />
              FIR Verification Status
            </h4>
            <p className="text-xs text-slate-400 mt-0.5">Approval vs Pending Investigation</p>
          </div>
        </div>

        {/* Visual Progress bar stack */}
        <div className="mt-4 mb-6">
          <div className="h-3 w-full bg-slate-800 rounded-full overflow-hidden flex">
            <div style={{ width: `${pApproved}%` }} className="bg-emerald-500 h-full transition-all" title={`Approved: ${approved}`} />
            <div style={{ width: `${pPending}%` }} className="bg-amber-500 h-full transition-all" title={`Pending: ${pending}`} />
            <div style={{ width: `${pRejected}%` }} className="bg-rose-500 h-full transition-all" title={`Rejected: ${rejected}`} />
          </div>
        </div>

        {/* Legend with numbers */}
        <div className="space-y-2.5">
          <div className="flex items-center justify-between p-2.5 rounded-xl bg-slate-950/50 border border-slate-800/60">
            <div className="flex items-center space-x-2.5">
              <span className="w-3 h-3 rounded-full bg-emerald-500"></span>
              <span className="text-xs font-semibold text-slate-300">Approved & Registered</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-white font-mono">{approved}</span>
              <span className="text-[10px] text-slate-500 ml-1">({Math.round(pApproved)}%)</span>
            </div>
          </div>

          <div className="flex items-center justify-between p-2.5 rounded-xl bg-slate-950/50 border border-slate-800/60">
            <div className="flex items-center space-x-2.5">
              <span className="w-3 h-3 rounded-full bg-amber-500 animate-pulse"></span>
              <span className="text-xs font-semibold text-slate-300">Pending Review</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-white font-mono">{pending}</span>
              <span className="text-[10px] text-slate-500 ml-1">({Math.round(pPending)}%)</span>
            </div>
          </div>

          <div className="flex items-center justify-between p-2.5 rounded-xl bg-slate-950/50 border border-slate-800/60">
            <div className="flex items-center space-x-2.5">
              <span className="w-3 h-3 rounded-full bg-rose-500"></span>
              <span className="text-xs font-semibold text-slate-300">Rejected / Discarded</span>
            </div>
            <div className="text-right">
              <span className="text-xs font-bold text-white font-mono">{rejected}</span>
              <span className="text-[10px] text-slate-500 ml-1">({Math.round(pRejected)}%)</span>
            </div>
          </div>
        </div>
      </div>

      <div className="pt-4 border-t border-slate-800/80 mt-4 flex items-center justify-between text-xs text-slate-400">
        <span>Resolution Rate:</span>
        <span className="font-mono font-bold text-emerald-400">
          {total > 0 ? Math.round(((approved + rejected) / total) * 100) : 0}% Processed
        </span>
      </div>
    </div>
  );
};

