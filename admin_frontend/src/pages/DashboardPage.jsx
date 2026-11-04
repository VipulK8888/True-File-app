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
import { 
  FileText, 
  Clock, 
  CheckCircle2, 
  XCircle, 
  IndianRupee, 
  Users, 
  ShieldAlert,
  ArrowRight,
  TrendingUp,
  AlertTriangle,
  RefreshCw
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

  // Load all FIRs from backend
  const loadFirs = useCallback(async (isSilent = false) => {
    if (!isSilent) setIsRefreshing(true);
    try {
      const data = await ApiService.getAllFirs();
      if (Array.isArray(data)) {
        setFirs(data);
      }
    } catch (e) {
      console.error("Failed to load FIRs:", e);
      if (!isSilent) showToast(`Backend Query Error: ${e.message}`);
    } finally {
      setLoading(false);
      setIsRefreshing(false);
    }
  }, []);

  useEffect(() => {
    loadFirs();
    // Auto-poll every 20 seconds for real-time police dispatch
    const interval = setInterval(() => loadFirs(true), 20000);
    return () => clearInterval(interval);
  }, [loadFirs]);

  // Handle status update
  const handleStatusChange = async (firId, newStatus, remarks = '', officer = '') => {
    try {
      const res = await ApiService.updateFirStatus(firId, newStatus, remarks, officer);
      if (res && res.status === 'success') {
        showToast(`✅ FIR #${firId} marked as ${newStatus}`);
        // Update local state immediately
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

  // Statistics calculation
  const stats = useMemo(() => {
    let pending = 0;
    let approved = 0;
    let rejected = 0;
    let totalValue = 0;
    const complainants = new Set();

    firs.forEach((f) => {
      const s = (f.status || 'Pending').toLowerCase();
      if (s === 'approved') approved++;
      else if (s === 'rejected') rejected++;
      else pending++;

      // Stolen value sum
      if (f.total_value) {
        const val = parseFloat(String(f.total_value).replace(/[^0-9.]/g, ''));
        if (!isNaN(val)) totalValue += val;
      }

      if (f.email) complainants.add(f.email);
      else if (f.complainant_name) complainants.add(f.complainant_name);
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

  // Recent 5 pending FIRs for dashboard quick view
  const recentPendingFirs = useMemo(() => {
    return firs
      .filter((f) => (f.status || 'Pending').toLowerCase() === 'pending')
      .slice(0, 5);
  }, [firs]);

  return (
    <div className="min-h-screen bg-slate-950 flex flex-col">
      {/* Toast Alert */}
      {toast && (
        <div className="fixed top-20 right-6 z-50 bg-slate-900 border border-slate-700 text-white px-4 py-3 rounded-2xl shadow-2xl flex items-center gap-3 text-xs animate-slide-in">
          <ShieldAlert className="w-4 h-4 text-blue-400 shrink-0" />
          <span>{toast}</span>
        </div>
      )}

      {/* Top Navbar */}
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

        {/* Main Content Area */}
        <main className="flex-1 overflow-y-auto p-6 space-y-6">
          {/* TAB 1: COMMAND OVERVIEW */}
          {activeTab === 'dashboard' && (
            <div className="space-y-6 animate-fade-in">
              {/* Header Title */}
              <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3">
                <div>
                  <h2 className="text-xl font-extrabold text-white tracking-tight flex items-center gap-2">
                    <span>Police Command Dashboard</span>
                    <span className="text-[10px] bg-blue-500/20 text-blue-300 border border-blue-500/30 px-2 py-0.5 rounded-full font-mono">
                      LIVE
                    </span>
                  </h2>
                  <p className="text-xs text-slate-400 mt-0.5">
                    Real-time monitoring of First Information Reports filed across jurisdictions under B.N.S.S. Sec 173
                  </p>
                </div>

                <div className="flex items-center space-x-2">
                  <button
                    onClick={() => setActiveTab('pending')}
                    className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-amber-500/10 hover:bg-amber-500/20 border border-amber-500/30 text-amber-300 text-xs font-semibold transition"
                  >
                    <Clock className="w-3.5 h-3.5" />
                    <span>Review {stats.pending} Pending Cases</span>
                  </button>
                </div>
              </div>

              {/* Metric Cards Grid */}
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <StatCard
                  title="Total FIRs Registered"
                  value={stats.total}
                  subtitle="Central Repository"
                  icon={FileText}
                  color="blue"
                  onClick={() => setActiveTab('firs')}
                />
                <StatCard
                  title="Action Pending Review"
                  value={stats.pending}
                  subtitle="Requires Officer Decision"
                  icon={Clock}
                  color="amber"
                  trend={stats.pending > 0 ? "Urgent" : "Cleared"}
                  onClick={() => setActiveTab('pending')}
                />
                <StatCard
                  title="Approved & Enacted"
                  value={stats.approved}
                  subtitle="Forwarded to Investigation"
                  icon={CheckCircle2}
                  color="emerald"
                  onClick={() => setActiveTab('approved')}
                />
                <StatCard
                  title="Reported Stolen Value"
                  value={`₹${stats.totalValue}`}
                  subtitle="Across all reported theft/loss"
                  icon={IndianRupee}
                  color="purple"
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

              {/* Quick Pending Review Queue */}
              <div className="p-6 rounded-2xl bg-slate-900 border border-slate-800 shadow-xl space-y-4">
                <div className="flex items-center justify-between">
                  <div>
                    <h3 className="text-base font-bold text-white flex items-center gap-2">
                      <Clock className="w-4 h-4 text-amber-400" />
                      Priority Action Queue (Pending Police Review)
                    </h3>
                    <p className="text-xs text-slate-400 mt-0.5">
                      Newest citizen reports awaiting endorsement or investigation assignment
                    </p>
                  </div>
                  <button
                    onClick={() => setActiveTab('pending')}
                    className="text-xs text-blue-400 hover:text-blue-300 font-semibold flex items-center gap-1"
                  >
                    <span>View All Pending</span>
                    <ArrowRight className="w-3.5 h-3.5" />
                  </button>
                </div>

                {recentPendingFirs.length === 0 ? (
                  <div className="py-8 text-center text-slate-500 text-xs">
                    🎉 Excellent! All pending FIRs have been reviewed.
                  </div>
                ) : (
                  <div className="divide-y divide-slate-800/80">
                    {recentPendingFirs.map((fir) => (
                      <div
                        key={fir.fir_id}
                        className="py-3.5 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 hover:bg-slate-800/30 px-3 rounded-xl transition"
                      >
                        <div className="space-y-1">
                          <div className="flex items-center space-x-2">
                            <span className="font-mono font-bold text-white text-xs">#{fir.fir_id}</span>
                            <span className="text-xs px-2 py-0.5 rounded bg-slate-800 text-slate-300 border border-slate-700">
                              {fir.crime_type || 'General Offence'}
                            </span>
                            <span className="text-[11px] text-slate-400 font-mono">{fir.date}</span>
                          </div>
                          <p className="text-xs text-slate-300">
                            Complainant: <strong className="text-white">{fir.complainant_name || 'Guest'}</strong> · Station: {fir.police_station || 'Central PS'}
                          </p>
                          <p className="text-[11px] text-slate-400 line-clamp-1 italic">
                            "{fir.description}"
                          </p>
                        </div>

                        <div className="flex items-center space-x-2 shrink-0">
                          <button
                            onClick={() => setSelectedFir(fir)}
                            className="px-3 py-1.5 rounded-lg bg-blue-600/10 hover:bg-blue-600 text-blue-300 hover:text-white border border-blue-500/20 text-xs font-semibold transition"
                          >
                            Inspect Dossier
                          </button>
                          <button
                            onClick={() => handleStatusChange(fir.fir_id, 'Approved')}
                            className="px-3 py-1.5 rounded-lg bg-emerald-600/10 hover:bg-emerald-600 text-emerald-300 hover:text-white border border-emerald-500/20 text-xs font-semibold transition"
                          >
                            Approve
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
                <h2 className="text-xl font-bold text-white">Central FIR Registry</h2>
                <p className="text-xs text-slate-400">
                  Search, filter, inspect, and export all digital First Information Reports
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
                <h2 className="text-xl font-bold text-white flex items-center gap-2">
                  <span>Pending Action Queue</span>
                  <span className="text-xs px-2.5 py-0.5 rounded-full bg-amber-500/10 text-amber-300 border border-amber-500/30 font-mono">
                    {stats.pending} Unresolved
                  </span>
                </h2>
                <p className="text-xs text-slate-400">
                  FIRs awaiting formal approval, rejection, or case assignment by police administration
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
                <h2 className="text-xl font-bold text-white">Approved & Enacted FIRs</h2>
                <p className="text-xs text-slate-400">
                  Official complaints validated under Section 173 B.N.S.S. and sent for active investigation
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
                <h2 className="text-xl font-bold text-white">Rejected / Dismissed Complaints</h2>
                <p className="text-xs text-slate-400">
                  Complaints flagged as non-cognizable, non-actionable, or lacking jurisdiction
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
                <h2 className="text-xl font-bold text-white">Citizen Registry & KYC Directory</h2>
                <p className="text-xs text-slate-400">
                  Profile data and identity verification status of complainants registered in TrueFile
                </p>
              </div>
              <CitizensList firs={firs} />
            </div>
          )}

          {/* TAB 7: DETAILED ANALYTICS */}
          {activeTab === 'analytics' && (
            <div className="space-y-6 animate-fade-in">
              <div>
                <h2 className="text-xl font-bold text-white">Police Intelligence & Crime Analytics</h2>
                <p className="text-xs text-slate-400">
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

