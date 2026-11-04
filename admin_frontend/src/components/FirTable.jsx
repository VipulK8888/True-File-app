import React, { useState, useMemo } from 'react';
import { 
  Search, 
  Filter, 
  Download, 
  Eye, 
  CheckCircle, 
  XCircle, 
  FileText, 
  ArrowUpDown,
  Calendar,
  AlertTriangle,
  ExternalLink,
  ChevronLeft,
  ChevronRight,
  ShieldAlert
} from 'lucide-react';
import { ApiService } from '../services/api';

export const FirTable = ({ 
  firs = [], 
  onSelectFir, 
  onStatusChange, 
  isLoading = false,
  filterStatus = 'all'
}) => {
  const [search, setSearch] = useState('');
  const [statusTab, setStatusTab] = useState(filterStatus);
  const [currentPage, setCurrentPage] = useState(1);
  const [rowsPerPage, setRowsPerPage] = useState(10);
  const [sortField, setSortField] = useState('date');
  const [sortAsc, setSortAsc] = useState(false);

  // Sync prop changes
  React.useEffect(() => {
    setStatusTab(filterStatus);
  }, [filterStatus]);

  // Filter & Search Logic
  const filteredFirs = useMemo(() => {
    return firs.filter((fir) => {
      // Status filter
      if (statusTab !== 'all') {
        const firStatus = (fir.status || 'Pending').toLowerCase();
        if (firStatus !== statusTab.toLowerCase()) return false;
      }

      // Search query
      if (!search.trim()) return true;
      const q = search.toLowerCase();
      const idMatch = (fir.fir_id || '').toLowerCase().includes(q);
      const nameMatch = (fir.complainant_name || '').toLowerCase().includes(q);
      const emailMatch = (fir.email || '').toLowerCase().includes(q);
      const crimeMatch = (fir.crime_type || '').toLowerCase().includes(q);
      const psMatch = (fir.police_station || '').toLowerCase().includes(q);
      const phoneMatch = (fir.complainant_phone || '').toLowerCase().includes(q);
      const descMatch = (fir.description || '').toLowerCase().includes(q);

      return idMatch || nameMatch || emailMatch || crimeMatch || psMatch || phoneMatch || descMatch;
    }).sort((a, b) => {
      let valA = a[sortField] || '';
      let valB = b[sortField] || '';
      if (sortAsc) return valA > valB ? 1 : -1;
      return valA < valB ? 1 : -1;
    });
  }, [firs, statusTab, search, sortField, sortAsc]);

  // Pagination
  const totalPages = Math.ceil(filteredFirs.length / rowsPerPage) || 1;
  const paginatedFirs = useMemo(() => {
    const start = (currentPage - 1) * rowsPerPage;
    return filteredFirs.slice(start, start + rowsPerPage);
  }, [filteredFirs, currentPage, rowsPerPage]);

  const toggleSort = (field) => {
    if (sortField === field) {
      setSortAsc(!sortAsc);
    } else {
      setSortField(field);
      setSortAsc(false);
    }
  };

  // Export to CSV
  const exportToCsv = () => {
    if (filteredFirs.length === 0) return;
    const headers = [
      "FIR ID",
      "Date Filed",
      "Status",
      "Complainant Name",
      "Complainant Phone",
      "Complainant Email",
      "Crime Type",
      "Acts & Sections",
      "Police Station",
      "District",
      "Stolen Value (INR)",
      "Incident Date",
      "Incident Place"
    ];

    const rows = filteredFirs.map(f => [
      `"${f.fir_id || ''}"`,
      `"${f.date || ''}"`,
      `"${f.status || 'Pending'}"`,
      `"${(f.complainant_name || '').replace(/"/g, '""')}"`,
      `"${f.complainant_phone || ''}"`,
      `"${f.email || ''}"`,
      `"${f.crime_type || ''}"`,
      `"${(f.acts_sections || '').replace(/"/g, '""')}"`,
      `"${f.police_station || ''}"`,
      `"${f.district || ''}"`,
      `"${f.total_value || ''}"`,
      `"${f.incident_date_time || ''}"`,
      `"${(f.incident_place || '').replace(/"/g, '""')}"`
    ]);

    const csvContent = "data:text/csv;charset=utf-8," + [headers.join(","), ...rows.map(e => e.join(","))].join("\n");
    const encodedUri = encodeURI(csvContent);
    const link = document.createElement("a");
    link.setAttribute("href", encodedUri);
    link.setAttribute("download", `TrueFile_FIR_Records_${new Date().toISOString().slice(0, 10)}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  return (
    <div className="space-y-4">
      {/* Control Bar: Filters, Search & Export */}
      <div className="flex flex-col md:flex-row items-stretch md:items-center justify-between gap-3 p-4 rounded-2xl bg-slate-900 border border-slate-800">
        {/* Search */}
        <div className="relative flex-1 max-w-md">
          <Search className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => {
              setSearch(e.target.value);
              setCurrentPage(1);
            }}
            placeholder="Search by FIR ID, Citizen, Phone, BNS Section, Station..."
            className="w-full bg-slate-950/80 border border-slate-700/80 rounded-xl pl-10 pr-4 py-2 text-xs text-white placeholder-slate-500 focus:outline-none focus:border-blue-500 transition"
          />
          {search && (
            <button
              onClick={() => setSearch('')}
              className="absolute right-3 top-1/2 -translate-y-1/2 text-xs text-slate-500 hover:text-slate-300"
            >
              Clear
            </button>
          )}
        </div>

        {/* Filter Tabs & Export */}
        <div className="flex items-center space-x-2 overflow-x-auto pb-1 md:pb-0">
          <div className="flex items-center bg-slate-950/80 p-1 rounded-xl border border-slate-800 text-xs">
            {['all', 'pending', 'approved', 'rejected'].map((tab) => (
              <button
                key={tab}
                onClick={() => {
                  setStatusTab(tab);
                  setCurrentPage(1);
                }}
                className={`px-3 py-1.5 rounded-lg capitalize font-medium transition ${
                  statusTab === tab
                    ? 'bg-blue-600 text-white font-semibold shadow'
                    : 'text-slate-400 hover:text-white'
                }`}
              >
                {tab}
              </button>
            ))}
          </div>

          <button
            onClick={exportToCsv}
            disabled={filteredFirs.length === 0}
            className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 border border-slate-700 text-xs font-semibold text-slate-200 transition shrink-0 disabled:opacity-50"
            title="Export Table to CSV for Police HQ"
          >
            <Download className="w-3.5 h-3.5 text-blue-400" />
            <span className="hidden sm:inline">Export CSV</span>
          </button>
        </div>
      </div>

      {/* Main Table */}
      <div className="rounded-2xl bg-slate-900 border border-slate-800 overflow-hidden shadow-xl">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-slate-950/80 text-[11px] font-bold text-slate-400 uppercase tracking-wider border-b border-slate-800 select-none">
                <th 
                  onClick={() => toggleSort('fir_id')} 
                  className="py-3.5 px-4 cursor-pointer hover:text-slate-200 transition"
                >
                  <div className="flex items-center space-x-1">
                    <span>FIR Reference</span>
                    <ArrowUpDown className="w-3 h-3 text-slate-500" />
                  </div>
                </th>
                <th className="py-3.5 px-4">Complainant / Citizen</th>
                <th className="py-3.5 px-4">Crime Classification & BNS</th>
                <th className="py-3.5 px-4">Police Jurisdiction</th>
                <th 
                  onClick={() => toggleSort('status')} 
                  className="py-3.5 px-4 cursor-pointer hover:text-slate-200 transition"
                >
                  <div className="flex items-center space-x-1">
                    <span>Status</span>
                    <ArrowUpDown className="w-3 h-3 text-slate-500" />
                  </div>
                </th>
                <th className="py-3.5 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60 text-xs">
              {isLoading ? (
                <tr>
                  <td colSpan="6" className="py-16 text-center text-slate-400">
                    <div className="inline-flex items-center gap-2">
                      <div className="w-4 h-4 border-2 border-blue-500 border-t-transparent rounded-full animate-spin"></div>
                      <span>Querying Central FIR Database...</span>
                    </div>
                  </td>
                </tr>
              ) : paginatedFirs.length === 0 ? (
                <tr>
                  <td colSpan="6" className="py-16 text-center text-slate-500">
                    <div className="flex flex-col items-center justify-center space-y-2">
                      <FileText className="w-8 h-8 text-slate-600" />
                      <p className="font-medium">No FIR records match your filter criteria.</p>
                      {search && (
                        <button
                          onClick={() => setSearch('')}
                          className="text-xs text-blue-400 hover:underline"
                        >
                          Clear search filter
                        </button>
                      )}
                    </div>
                  </td>
                </tr>
              ) : (
                paginatedFirs.map((fir) => {
                  const status = fir.status || 'Pending';
                  const isPending = status.toLowerCase() === 'pending';
                  const isApproved = status.toLowerCase() === 'approved';
                  const isRejected = status.toLowerCase() === 'rejected';

                  return (
                    <tr 
                      key={fir.fir_id || Math.random()} 
                      className="hover:bg-slate-800/40 transition group"
                    >
                      {/* FIR ID & Timestamp */}
                      <td className="py-3.5 px-4">
                        <div className="font-mono font-bold text-white tracking-tight flex items-center space-x-1.5">
                          <span className="text-blue-400">#</span>
                          <span>{fir.fir_id}</span>
                        </div>
                        <div className="text-[11px] text-slate-400 flex items-center gap-1 mt-0.5 font-mono">
                          <Calendar className="w-3 h-3 text-slate-500" />
                          <span>{fir.date || 'Recent'}</span>
                        </div>
                      </td>

                      {/* Complainant */}
                      <td className="py-3.5 px-4">
                        <div className="font-semibold text-slate-100">
                          {fir.complainant_name || 'Guest / Citizen'}
                        </div>
                        <div className="text-[11px] text-slate-400 truncate max-w-[180px]">
                          {fir.complainant_phone || fir.email || 'No contact provided'}
                        </div>
                      </td>

                      {/* Crime Classification */}
                      <td className="py-3.5 px-4">
                        <div className="inline-block px-2 py-0.5 rounded-md bg-slate-800 text-slate-200 border border-slate-700 font-medium text-[11px]">
                          {fir.crime_type || 'General Offence'}
                        </div>
                        {fir.acts_sections && (
                          <div className="text-[10px] text-blue-300 font-mono mt-1 truncate max-w-[200px]" title={fir.acts_sections}>
                            {fir.acts_sections}
                          </div>
                        )}
                      </td>

                      {/* Station & District */}
                      <td className="py-3.5 px-4">
                        <div className="text-slate-200 font-medium">
                          {fir.police_station || 'Central PS'}
                        </div>
                        <div className="text-[11px] text-slate-400">
                          {fir.district ? `${fir.district}, ` : ''}{fir.state || 'State Police'}
                        </div>
                      </td>

                      {/* Status */}
                      <td className="py-3.5 px-4">
                        {isPending && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-amber-500/10 text-amber-300 border border-amber-500/30">
                            <span className="w-1.5 h-1.5 rounded-full bg-amber-400 animate-pulse"></span>
                            Pending Review
                          </span>
                        )}
                        {isApproved && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-emerald-500/10 text-emerald-300 border border-emerald-500/30">
                            <span className="w-1.5 h-1.5 rounded-full bg-emerald-400"></span>
                            Approved
                          </span>
                        )}
                        {isRejected && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-rose-500/10 text-rose-300 border border-rose-500/30">
                            <span className="w-1.5 h-1.5 rounded-full bg-rose-400"></span>
                            Rejected
                          </span>
                        )}
                      </td>

                      {/* Actions */}
                      <td className="py-3.5 px-4 text-right">
                        <div className="inline-flex items-center space-x-1.5">
                          {/* Inspect Modal */}
                          <button
                            onClick={() => onSelectFir(fir)}
                            className="p-1.5 rounded-lg bg-blue-600/10 hover:bg-blue-600 text-blue-400 hover:text-white border border-blue-500/20 transition"
                            title="Inspect Full IF-1 Dossier"
                          >
                            <Eye className="w-4 h-4" />
                          </button>

                          {/* Quick Approve */}
                          {isPending && (
                            <button
                              onClick={() => onStatusChange(fir.fir_id, 'Approved')}
                              className="p-1.5 rounded-lg bg-emerald-600/10 hover:bg-emerald-600 text-emerald-400 hover:text-white border border-emerald-500/20 transition"
                              title="Approve FIR"
                            >
                              <CheckCircle className="w-4 h-4" />
                            </button>
                          )}

                          {/* Quick Reject */}
                          {isPending && (
                            <button
                              onClick={() => onStatusChange(fir.fir_id, 'Rejected')}
                              className="p-1.5 rounded-lg bg-rose-600/10 hover:bg-rose-600 text-rose-400 hover:text-white border border-rose-500/20 transition"
                              title="Reject FIR"
                            >
                              <XCircle className="w-4 h-4" />
                            </button>
                          )}

                          {/* PDF Download */}
                          {fir.pdf_file && (
                            <a
                              href={ApiService.getPdfUrl(fir.pdf_file)}
                              target="_blank"
                              rel="noreferrer"
                              className="p-1.5 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300 hover:text-white border border-slate-700 transition"
                              title="Open Official Police PDF"
                            >
                              <FileText className="w-4 h-4 text-amber-400" />
                            </a>
                          )}
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>

        {/* Pagination Footer */}
        {filteredFirs.length > 0 && (
          <div className="px-4 py-3 bg-slate-950/80 border-t border-slate-800 flex flex-col sm:flex-row items-center justify-between gap-2 text-xs text-slate-400">
            <div>
              Showing <span className="font-bold text-white">{(currentPage - 1) * rowsPerPage + 1}</span> to{' '}
              <span className="font-bold text-white">
                {Math.min(currentPage * rowsPerPage, filteredFirs.length)}
              </span>{' '}
              of <span className="font-bold text-white">{filteredFirs.length}</span> FIRs
            </div>

            <div className="flex items-center space-x-2">
              <button
                onClick={() => setCurrentPage(p => Math.max(p - 1, 1))}
                disabled={currentPage === 1}
                className="p-1.5 rounded-lg bg-slate-900 border border-slate-700 hover:bg-slate-800 disabled:opacity-40 disabled:cursor-not-allowed transition"
              >
                <ChevronLeft className="w-4 h-4" />
              </button>
              <span className="font-mono px-2 font-medium">
                Page {currentPage} of {totalPages}
              </span>
              <button
                onClick={() => setCurrentPage(p => Math.min(p + 1, totalPages))}
                disabled={currentPage === totalPages}
                className="p-1.5 rounded-lg bg-slate-900 border border-slate-700 hover:bg-slate-800 disabled:opacity-40 disabled:cursor-not-allowed transition"
              >
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

