import React, { useState, useMemo } from 'react';
import { 
  Search, 
  Download, 
  Eye, 
  CheckCircle, 
  XCircle, 
  FileText, 
  ArrowUpDown,
  Calendar,
  ChevronLeft,
  ChevronRight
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
  const [rowsPerPage] = useState(10);
  const [sortField, setSortField] = useState('date');
  const [sortAsc, setSortAsc] = useState(false);

  React.useEffect(() => {
    setStatusTab(filterStatus);
  }, [filterStatus]);

  // Counts for filter chips
  const countAll = firs.length;
  const countPending = firs.filter(f => (f.status || 'Pending').toLowerCase() === 'pending').length;
  const countApproved = firs.filter(f => {
    const s = (f.status || '').toLowerCase();
    return s === 'approved' || s === 'confirmed';
  }).length;
  const countRejected = firs.filter(f => (f.status || '').toLowerCase() === 'rejected').length;

  const chips = [
    { id: 'all', label: 'All', count: countAll },
    { id: 'pending', label: 'Pending', count: countPending },
    { id: 'approved', label: 'Approved', count: countApproved },
    { id: 'rejected', label: 'Rejected', count: countRejected },
  ];

  // Filter & Search
  const filteredFirs = useMemo(() => {
    return firs.filter((fir) => {
      if (statusTab !== 'all') {
        const firStatus = (fir.status || 'Pending').toLowerCase();
        if (statusTab === 'approved' && !(firStatus === 'approved' || firStatus === 'confirmed')) return false;
        if (statusTab === 'pending' && firStatus !== 'pending') return false;
        if (statusTab === 'rejected' && firStatus !== 'rejected') return false;
      }

      if (!search.trim()) return true;
      const q = search.toLowerCase();
      const idMatch = (fir.fir_id || '').toLowerCase().includes(q);
      const nameMatch = (fir.complainant_name || fir.name || '').toLowerCase().includes(q);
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
      "Stolen Value",
      "Incident Date",
      "Incident Place"
    ];

    const rows = filteredFirs.map(f => [
      `"${f.fir_id || ''}"`,
      `"${f.date || ''}"`,
      `"${f.status || 'Pending'}"`,
      `"${(f.complainant_name || f.name || '').replace(/"/g, '""')}"`,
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
      {/* Control Bar: Search & App-Styled Filter Chips */}
      <div className="flex flex-col md:flex-row items-stretch md:items-center justify-between gap-3 p-4 rounded-[18px] bg-white border border-[#E2E8F0] shadow-sm">
        {/* Search */}
        <div className="relative flex-1 max-w-md">
          <Search className="w-4 h-4 text-[#94A3B8] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => {
              setSearch(e.target.value);
              setCurrentPage(1);
            }}
            placeholder="Search by FIR ID, Name, Phone, BNS Section, Station..."
            className="w-full bg-[#F8FAFC] border border-[#E2E8F0] rounded-xl pl-10 pr-4 py-2 text-xs text-[#0F172A] placeholder-[#94A3B8] focus:outline-none focus:border-[#0B0F19] focus:bg-white transition"
          />
          {search && (
            <button
              onClick={() => setSearch('')}
              className="absolute right-3 top-1/2 -translate-y-1/2 text-xs text-[#94A3B8] hover:text-[#0F172A]"
            >
              Clear
            </button>
          )}
        </div>

        {/* Filter Chips matching Flutter _buildFilterChip */}
        <div className="flex items-center space-x-2 overflow-x-auto pb-1 md:pb-0">
          <div className="flex items-center space-x-1.5">
            {chips.map((chip) => {
              const isSelected = statusTab.toLowerCase() === chip.id.toLowerCase();
              return (
                <button
                  key={chip.id}
                  onClick={() => {
                    setStatusTab(chip.id);
                    setCurrentPage(1);
                  }}
                  className={`px-3.5 py-1.5 rounded-full text-xs font-outfit font-semibold transition duration-150 border ${
                    isSelected
                      ? 'bg-[#0B0F19] text-white border-[#0B0F19] shadow-sm'
                      : 'bg-white text-[#64748B] border-[#E2E8F0] hover:border-slate-300'
                  }`}
                >
                  {chip.label} ({chip.count})
                </button>
              );
            })}
          </div>

          <button
            onClick={exportToCsv}
            disabled={filteredFirs.length === 0}
            className="flex items-center space-x-1.5 px-3 py-1.5 rounded-full bg-white hover:bg-slate-50 border border-[#E2E8F0] text-xs font-semibold text-[#0F172A] font-outfit transition shrink-0 disabled:opacity-40"
            title="Export Records to CSV"
          >
            <Download className="w-3.5 h-3.5 text-[#0F172A]" />
            <span className="hidden sm:inline">Export CSV</span>
          </button>
        </div>
      </div>

      {/* Main Table */}
      <div className="rounded-[18px] bg-white border border-[#E2E8F0] overflow-hidden shadow-sm">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAFC] text-[11px] font-bold text-[#64748B] uppercase tracking-wider border-b border-[#E2E8F0] select-none font-outfit">
                <th 
                  onClick={() => toggleSort('fir_id')} 
                  className="py-3.5 px-4 cursor-pointer hover:text-[#0F172A] transition"
                >
                  <div className="flex items-center space-x-1">
                    <span>FIR Reference</span>
                    <ArrowUpDown className="w-3 h-3 text-[#94A3B8]" />
                  </div>
                </th>
                <th className="py-3.5 px-4">Complainant / Citizen</th>
                <th className="py-3.5 px-4">Crime Classification & BNS</th>
                <th className="py-3.5 px-4">Police Jurisdiction</th>
                <th 
                  onClick={() => toggleSort('status')} 
                  className="py-3.5 px-4 cursor-pointer hover:text-[#0F172A] transition"
                >
                  <div className="flex items-center space-x-1">
                    <span>Status</span>
                    <ArrowUpDown className="w-3 h-3 text-[#94A3B8]" />
                  </div>
                </th>
                <th className="py-3.5 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#F1F5F9] text-xs">
              {isLoading ? (
                <tr>
                  <td colSpan="6" className="py-16 text-center text-[#64748B]">
                    <div className="inline-flex items-center gap-2 font-outfit">
                      <div className="w-4 h-4 border-2 border-[#0B0F19] border-t-transparent rounded-full animate-spin"></div>
                      <span>Querying Central Police Database...</span>
                    </div>
                  </td>
                </tr>
              ) : paginatedFirs.length === 0 ? (
                <tr>
                  <td colSpan="6" className="py-16 text-center text-[#64748B]">
                    <div className="flex flex-col items-center justify-center space-y-2">
                      <FileText className="w-8 h-8 text-[#CBD5E1]" />
                      <p className="font-medium font-outfit">No FIR records found matching your filter.</p>
                      {search && (
                        <button
                          onClick={() => setSearch('')}
                          className="text-xs text-[#0B0F19] font-bold hover:underline font-outfit"
                        >
                          Clear search filter
                        </button>
                      )}
                    </div>
                  </td>
                </tr>
              ) : (
                paginatedFirs.map((fir) => {
                  const status = (fir.status || 'Pending').toString();
                  const sLow = status.toLowerCase();
                  const isPending = sLow === 'pending';
                  const isApproved = sLow === 'approved' || sLow === 'confirmed';
                  const isRejected = sLow === 'rejected';

                  return (
                    <tr 
                      key={fir.fir_id || Math.random()} 
                      className="hover:bg-[#F8FAFC] transition duration-100"
                    >
                      {/* FIR ID & Timestamp */}
                      <td className="py-3.5 px-4">
                        <div className="font-mono font-bold text-[#0F172A] tracking-tight">
                          #{fir.fir_id}
                        </div>
                        <div className="text-[11px] text-[#64748B] flex items-center gap-1 mt-0.5 font-mono">
                          <Calendar className="w-3 h-3 text-[#94A3B8]" />
                          <span>{fir.date || 'Recent'}</span>
                        </div>
                      </td>

                      {/* Complainant */}
                      <td className="py-3.5 px-4">
                        <div className="font-semibold text-[#0F172A] font-outfit">
                          {fir.complainant_name || fir.name || 'Citizen'}
                        </div>
                        <div className="text-[11px] text-[#64748B] truncate max-w-[180px]">
                          {fir.complainant_phone || fir.contact || fir.email || 'No contact provided'}
                        </div>
                      </td>

                      {/* Crime Classification */}
                      <td className="py-3.5 px-4">
                        <div className="inline-block px-2.5 py-0.5 rounded-full bg-[#F1F5F9] text-[#0F172A] border border-[#E2E8F0] font-semibold text-[11px] font-outfit">
                          {fir.crime_type || 'General Offence'}
                        </div>
                        {(fir.acts_sections || fir.acts_and_sections) && (
                          <div className="text-[10px] text-[#D97706] font-mono mt-1 truncate max-w-[200px]" title={fir.acts_sections || fir.acts_and_sections}>
                            {fir.acts_sections || fir.acts_and_sections}
                          </div>
                        )}
                      </td>

                      {/* Station & District */}
                      <td className="py-3.5 px-4">
                        <div className="text-[#0F172A] font-medium font-outfit">
                          {fir.police_station || fir.place || 'Central PS'}
                        </div>
                        <div className="text-[11px] text-[#64748B]">
                          {fir.district ? `${fir.district}, ` : ''}{fir.state || 'State Police'}
                        </div>
                      </td>

                      {/* Status Badges — Matching Flutter Colors */}
                      <td className="py-3.5 px-4">
                        {isPending && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-[#FFFBEB] text-[#D97706] border border-[#FDE68A] font-outfit">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#F59E0B]"></span>
                            Pending Review
                          </span>
                        )}
                        {isApproved && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-[#ECFDF5] text-[#059669] border border-[#A7F3D0] font-outfit">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#10B981]"></span>
                            Approved
                          </span>
                        )}
                        {isRejected && (
                          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-bold bg-[#FEF2F2] text-[#DC2626] border border-[#FECACA] font-outfit">
                            <span className="w-1.5 h-1.5 rounded-full bg-[#EF4444]"></span>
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
                            className="p-1.5 rounded-lg bg-[#F8FAFC] hover:bg-[#0B0F19] text-[#0F172A] hover:text-[#F5B82A] border border-[#E2E8F0] transition"
                            title="Inspect Full IF-1 Dossier"
                          >
                            <Eye className="w-4 h-4" />
                          </button>

                          {/* Quick Approve */}
                          {isPending && (
                            <button
                              onClick={() => onStatusChange(fir.fir_id, 'Approved')}
                              className="p-1.5 rounded-lg bg-[#ECFDF5] hover:bg-[#10B981] text-[#059669] hover:text-white border border-[#A7F3D0] transition"
                              title="Approve FIR"
                            >
                              <CheckCircle className="w-4 h-4" />
                            </button>
                          )}

                          {/* Quick Reject */}
                          {isPending && (
                            <button
                              onClick={() => onStatusChange(fir.fir_id, 'Rejected')}
                              className="p-1.5 rounded-lg bg-[#FEF2F2] hover:bg-[#EF4444] text-[#DC2626] hover:text-white border border-[#FECACA] transition"
                              title="Reject FIR"
                            >
                              <XCircle className="w-4 h-4" />
                            </button>
                          )}

                          {/* PDF Download */}
                          {(fir.pdf_file || fir.fir_id) && (
                            <a
                              href={ApiService.getPdfUrl(fir.pdf_file || `${fir.fir_id}.pdf`)}
                              target="_blank"
                              rel="noreferrer"
                              className="p-1.5 rounded-lg bg-[#F8FAFC] hover:bg-[#F1F5F9] text-[#D97706] border border-[#E2E8F0] transition"
                              title="Open Official Police PDF"
                            >
                              <FileText className="w-4 h-4" />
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
          <div className="px-4 py-3 bg-[#F8FAFC] border-t border-[#E2E8F0] flex flex-col sm:flex-row items-center justify-between gap-2 text-xs text-[#64748B]">
            <div className="font-outfit">
              Showing <span className="font-bold text-[#0F172A]">{(currentPage - 1) * rowsPerPage + 1}</span> to{' '}
              <span className="font-bold text-[#0F172A]">
                {Math.min(currentPage * rowsPerPage, filteredFirs.length)}
              </span>{' '}
              of <span className="font-bold text-[#0F172A]">{filteredFirs.length}</span> FIRs
            </div>

            <div className="flex items-center space-x-2">
              <button
                onClick={() => setCurrentPage(p => Math.max(p - 1, 1))}
                disabled={currentPage === 1}
                className="p-1.5 rounded-lg bg-white border border-[#E2E8F0] hover:bg-slate-50 disabled:opacity-40 disabled:cursor-not-allowed transition"
              >
                <ChevronLeft className="w-4 h-4" />
              </button>
              <span className="font-mono px-2 font-medium">
                Page {currentPage} of {totalPages}
              </span>
              <button
                onClick={() => setCurrentPage(p => Math.min(p + 1, totalPages))}
                disabled={currentPage === totalPages}
                className="p-1.5 rounded-lg bg-white border border-[#E2E8F0] hover:bg-slate-50 disabled:opacity-40 disabled:cursor-not-allowed transition"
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
