import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { useAuth } from '../context/AuthContext';
import { ApiService } from '../services/api';
import { Navbar } from '../components/Navbar';
import { Sidebar } from '../components/Sidebar';
import { StatCard } from '../components/StatCard';
import { CrimeTypeBarChart, StatusDonutChart } from '../components/Charts';
import { FirTable } from '../components/FirTable';
import { FirDetailModal } from '../components/FirDetailModal';
import { CitizensList } from '../components/CitizensList';
import { SettingsModal } from '../components/SettingsModal';
import { V2DirectoryManager } from '../components/V2DirectoryManager';
import { 
  FileText, 
  Clock, 
  CheckCircle2, 
  IndianRupee, 
  ArrowRight,
  ShieldAlert
} from 'lucide-react';

export const DashboardPage = () => {
  const { user } = useAuth();
  const [activeTab, setActiveTab] = useState('dashboard');
  const [firs, setFirs] = useState([]);
  const [loading, setLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [selectedFir, setSelectedFir] = useState(null);
  const [showSettings, setShowSettings] = useState(false);
  const [toast, setToast] = useState('');

  const showToast = (msg) => {
    setToast(msg);
    setTimeout(() => setToast(''), 3500);
  };

  const loadFirs = useCallback(async (isSilent = false) => {
    if (!isSilent) setIsRefreshing(true);
    try {
      const data = await ApiService.getAllFirs();
      if (Array.isArray(data)) {
        setFirs(data);
      }
    } catch (e) {
      console.error("Failed to load FIRs:", e);
      if (!isSilent) showToast(`Server Query Error: ${e.message}`);
    } finally {
      setLoading(false);
      setIsRefreshing(false);
    }
  }, []);

  useEffect(() => {
    loadFirs();
    const interval = setInterval(() => loadFirs(true), 20000);
    return () => clearInterval(interval);
  }, [loadFirs]);

  const handleStatusChange = async (firId, newStatus, remarks = '', officer = '') => {
    try {
      const res = await ApiService.updateFirStatus(firId, newStatus, remarks, officer);
      if (res && res.status === 'success') {
        showToast(`✅ FIR #${firId} marked as ${newStatus}`);
        setFirs((prev) =>
          prev.map((f) =>
            f.fir_id === firId
              ? { ...f, status: newStatus, admin_remarks: remarks, investigating_officer: officer }
              : f
          )
        );
        if (selectedFir && selectedFir.fir_id === firId) {
          setSelectedFir((prev) => ({
            ...prev,
            status: newStatus,
            admin_remarks: remarks,
            investigating_officer: officer,
          }));
        }
      } else {
        throw new Error(res.message || 'Status update failed');
      }
    } catch (e) {
      showToast(`❌ Error: ${e.message}`);
      throw e;
    }
  };

  const stats = useMemo(() => {
    let pending = 0;
    let approved = 0;
    let rejected = 0;
    let totalValue = 0;
    const complainants = new Set();

    firs.forEach((f) => {
      const s = (f.status || 'Pending').toLowerCase();
      if (s === 'approved' || s === 'confirmed') approved++;
      else if (s === 'rejected') rejected++;
      else pending++;

      if (f.total_value) {
        const val = parseFloat(String(f.total_value).replace(/[^0-9.]/g, ''));
        if (!isNaN(val)) totalValue += val;
      }

      const cKey = f.email || f.complainant_name || f.name;
      if (cKey) complainants.add(cKey);
    });

    return {
      total: firs.length,
      pending,
      approved,
      rejected,
      citizens: complainants.size,
      totalValue: totalValue.toLocaleString('en-IN'),
    };
  }, [firs]);

  const recentPendingFirs = useMemo(() => {
    return firs
      .filter((f) => (f.status || 'Pending').toLowerCase() === 'pending')
      .slice(0, 5);
  }, [firs]);

  return (
    <div className="min-h-screen bg-[#F8FAFC] flex flex-col font-sans selection:bg-[#0B0F19] selection:text-[#F5B82A]">
      {/* Toast Alert */}
      {toast && (
        <div className="fixed top-20 right-6 z-50 bg-[#0B0F19] text-white px-4 py-3 rounded-2xl shadow-xl flex items-center gap-3 text-xs animate-slide-in border border-[#F5B82A]/30">
          <ShieldAlert className="w-4 h-4 text-[#F5B82A] shrink-0" />
          <span className="font-outfit font-medium">{toast}</span>
        </div>
      )}

      {/* Navbar — Deep Obsidian #0B0F19 */}
      <Navbar
        onOpenSettings={() => setShowSettings(true)}
        onRefresh={() => loadFirs(false)}
        isRefreshing={isRefreshing}
      />

      <div className="flex-1 flex overflow-hidden">
        {/* Left Sidebar */}
        <Sidebar
          activeTab={activeTab}
          setActiveTab={setActiveTab}
          counts={{
            total: stats.total,
            pending: stats.pending,
            approved: stats.approved,
            rejected: stats.rejected,
            citizens: stats.citizens,
          }}
        />

        {/* Main Content Body — Crisp Canvas #F8FAFC */}
        <main className="flex-1 overflow-y-auto p-6 space-y-6">
          {/* TAB 1: DASHBOARD OVERVIEW */}
          {activeTab === 'dashboard' && (
            <div className="space-y-6 animate-fade-in">
              {/* Header Title */}
              <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3">
                <div>
                  <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit tracking-tight flex items-center gap-2">
                    <span>Police Command Overview</span>
                    <span className="text-[10px] bg-[#ECFDF5] text-[#059669] border border-[#A7F3D0] px-2 py-0.5 rounded-full font-mono font-bold">
                      LIVE
                    </span>
                  </h2>
                  <p className="text-xs text-[#64748B] mt-0.5 font-medium">
                    Citizen-Prepared Complaint Drafts & Jurisdictional Triage (B.N.S.S. Sec 173 Reference)
                  </p>
                </div>

                <div className="flex items-center space-x-2">
                  <button
                    onClick={() => setActiveTab('pending')}
                    className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-[#FFFBEB] hover:bg-[#FEF3C7] border border-[#FDE68A] text-[#D97706] text-xs font-semibold font-outfit transition"
                  >
                    <Clock className="w-3.5 h-3.5" />
                    <span>Review {stats.pending} Pending Reports</span>
                  </button>
                </div>
              </div>

              {/* Stat Boxes Grid — Matching Flutter _buildStatBox */}
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <StatCard
                  title="Citizen Drafts Submitted"
                  value={stats.total}
                  subtitle="Citizen Drafts Awaiting Police Action"
                  icon={FileText}
                  color="obsidian"
                  onClick={() => setActiveTab('firs')}
                />
                <StatCard
                  title="Action Pending Review"
                  value={stats.pending}
                  subtitle="Awaiting Officer Verdict"
                  icon={Clock}
                  color="amber"
                  trend={stats.pending > 0 ? "Urgent" : "Cleared"}
                  onClick={() => setActiveTab('pending')}
                />
                <StatCard
                  title="Approved & Enacted"
                  value={stats.approved}
                  subtitle="Sent to Investigation"
                  icon={CheckCircle2}
                  color="emerald"
                  onClick={() => setActiveTab('approved')}
                />
                <StatCard
                  title="Reported Stolen Value"
                  value={`₹${stats.totalValue}`}
                  subtitle="Across reported property crimes"
                  icon={IndianRupee}
                  color="gold"
                  onClick={() => setActiveTab('firs')}
                />
              </div>

              {/* Charts Section */}
              <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
                <div className="lg:col-span-2">
                  <CrimeTypeBarChart firs={firs} />
                </div>
                <div>
                  <StatusDonutChart
                    pending={stats.pending}
                    approved={stats.approved}
                    rejected={stats.rejected}
                  />
                </div>
              </div>

              {/* Recent Pending Queue */}
              <div className="p-6 rounded-[18px] bg-white border border-[#E2E8F0] shadow-sm space-y-4">
                <div className="flex items-center justify-between">
                  <div>
                    <h3 className="text-base font-bold text-[#0F172A] flex items-center gap-2 font-outfit">
                      <Clock className="w-4 h-4 text-[#D97706]" />
                      Priority Queue (Pending Police Review)
                    </h3>
                    <p className="text-xs text-[#64748B] mt-0.5">
                      New citizen complaints awaiting station endorsement or officer assignment
                    </p>
                  </div>
                  <button
                    onClick={() => setActiveTab('pending')}
                    className="text-xs text-[#0F172A] hover:underline font-semibold font-outfit flex items-center gap-1"
                  >
                    <span>View All ({stats.pending})</span>
                    <ArrowRight className="w-3.5 h-3.5" />
                  </button>
                </div>

                {recentPendingFirs.length === 0 ? (
                  <div className="py-8 text-center text-[#64748B] text-xs font-outfit">
                    🎉 Excellent! All pending complaints have been reviewed and resolved.
                  </div>
                ) : (
                  <div className="divide-y divide-[#F1F5F9]">
                    {recentPendingFirs.map((fir) => (
                      <div
                        key={fir.fir_id}
                        className="py-3.5 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 hover:bg-[#F8FAFC] px-3 rounded-xl transition"
                      >
                        <div className="space-y-1">
                          <div className="flex items-center space-x-2">
                            <span className="font-mono font-bold text-[#0F172A] text-xs">#{fir.fir_id}</span>
                            <span className="text-xs px-2.5 py-0.5 rounded-full bg-[#F1F5F9] text-[#0F172A] border border-[#E2E8F0] font-outfit font-semibold">
                              {fir.crime_type || 'General Offence'}
                            </span>
                            <span className="text-[11px] text-[#64748B] font-mono">{fir.date}</span>
                          </div>
                          <p className="text-xs text-[#0F172A] font-medium font-outfit">
                            Complainant: <strong>{fir.complainant_name || fir.name || 'Citizen'}</strong> · Station: {fir.police_station || fir.place || 'Central PS'}
                          </p>
                          <p className="text-[11px] text-[#64748B] line-clamp-1 italic">
                            "{fir.description}"
                          </p>
                        </div>

                        <div className="flex items-center space-x-2 shrink-0">
                          <button
                            onClick={() => setSelectedFir(fir)}
                            className="px-3 py-1.5 rounded-xl bg-white hover:bg-slate-50 text-[#0F172A] border border-[#E2E8F0] text-xs font-semibold font-outfit transition"
                          >
                            Inspect
                          </button>
                          <button
                            onClick={() => handleStatusChange(fir.fir_id, 'Approved')}
                            className="px-3 py-1.5 rounded-xl bg-[#0B0F19] hover:bg-slate-800 text-white text-xs font-semibold font-outfit transition border border-[#F5B82A]/30 shadow-sm"
                          >
                            <span className="text-[#F5B82A]">Approve</span>
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </div>
          )}

          {/* TAB 2: ALL FIRS */}
          {activeTab === 'firs' && (
            <div className="space-y-4 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit">Citizen Complaint Drafts Registry</h2>
                <p className="text-xs text-[#64748B]">
                  Search, filter, inspect, and endorse citizen-prepared complaint drafts before official police registration
                </p>
              </div>
              <FirTable
                firs={firs}
                onSelectFir={setSelectedFir}
                onStatusChange={handleStatusChange}
                isLoading={loading}
                filterStatus="all"
              />
            </div>
          )}

          {/* TAB 3: PENDING REVIEW */}
          {activeTab === 'pending' && (
            <div className="space-y-4 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit flex items-center gap-2">
                  <span>Pending Action Queue</span>
                  <span className="text-xs px-2.5 py-0.5 rounded-full bg-[#FFFBEB] text-[#D97706] border border-[#FDE68A] font-mono font-bold">
                    {stats.pending} Unresolved
                  </span>
                </h2>
                <p className="text-xs text-[#64748B]">
                  FIRs awaiting formal endorsement, investigation assignment, or dismissal
                </p>
              </div>
              <FirTable
                firs={firs}
                onSelectFir={setSelectedFir}
                onStatusChange={handleStatusChange}
                isLoading={loading}
                filterStatus="pending"
              />
            </div>
          )}

          {/* TAB 4: APPROVED */}
          {activeTab === 'approved' && (
            <div className="space-y-4 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit">Endorsed Citizen Drafts</h2>
                <p className="text-xs text-[#64748B]">
                  Citizen drafts endorsed under Section 173 B.N.S.S. for police action
                </p>
              </div>
              <FirTable
                firs={firs}
                onSelectFir={setSelectedFir}
                onStatusChange={handleStatusChange}
                isLoading={loading}
                filterStatus="approved"
              />
            </div>
          )}

          {/* TAB 5: REJECTED */}
          {activeTab === 'rejected' && (
            <div className="space-y-4 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit">Rejected / Flagged Reports</h2>
                <p className="text-xs text-[#64748B]">
                  Complaints marked non-cognizable or lacking territorial jurisdiction
                </p>
              </div>
              <FirTable
                firs={firs}
                onSelectFir={setSelectedFir}
                onStatusChange={handleStatusChange}
                isLoading={loading}
                filterStatus="rejected"
              />
            </div>
          )}

          {/* TAB 6: CITIZENS & KYC */}
          {activeTab === 'citizens' && (
            <div className="space-y-4 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit">Citizen Registry & KYC Directory</h2>
                <p className="text-xs text-[#64748B]">
                  Profile records and identity verification status of complainants registered in TrueFile
                </p>
              </div>
              <CitizensList firs={firs} />
            </div>
          )}

          {/* TAB 7: DETAILED ANALYTICS */}
          {activeTab === 'analytics' && (
            <div className="space-y-6 animate-fade-in">
              <div>
                <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit">Crime Intelligence & Analytics</h2>
                <p className="text-xs text-[#64748B]">
                  Deep breakdown of penal acts, stolen property metrics, and jurisdictional volume
                </p>
              </div>

              <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
                <CrimeTypeBarChart firs={firs} />
                <StatusDonutChart
                  pending={stats.pending}
                  approved={stats.approved}
                  rejected={stats.rejected}
                />
              </div>
            </div>
          )}

          {/* V2 ADMIN TABS: PORTALS, JURISDICTION, LEGAL, AUDIT LOGS */}
          {(activeTab === 'portals' || activeTab === 'jurisdiction' || activeTab === 'legal' || activeTab === 'audit') && (
            <V2DirectoryManager mode={activeTab} onToast={showToast} />
          )}
        </main>
      </div>

      {/* Full IF-1 Dossier Modal */}
      {selectedFir && (
        <FirDetailModal
          fir={selectedFir}
          onClose={() => setSelectedFir(null)}
          onUpdateStatus={handleStatusChange}
        />
      )}

      {/* Settings Modal */}
      {showSettings && (
        <SettingsModal onClose={() => setShowSettings(false)} />
      )}
    </div>
  );
};
