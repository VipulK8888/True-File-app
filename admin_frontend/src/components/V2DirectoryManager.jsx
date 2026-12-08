import React, { useState, useEffect, useCallback } from 'react';
import { ApiService } from '../services/api';
import { Globe, MapPin, Scale, History, Plus, Trash2, CheckCircle, AlertCircle, ExternalLink, RefreshCw } from 'lucide-react';

export const V2DirectoryManager = ({ mode, onToast }) => {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showAdd, setShowAdd] = useState(false);

  // Forms
  const [portalForm, setPortalForm] = useState({
    portal_id: '',
    state: '',
    portal_name: '',
    official_url: '',
    portal_category: 'State Police Citizen Portal',
    supported_services: 'e-FIR, Lost Property, Complaint Status',
  });
  const [stationForm, setStationForm] = useState({
    station_code: '',
    police_station: '',
    state: '',
    district: '',
    city_town: '',
    localities: '',
    address: '',
    helpline: '112',
    lat: '',
    lng: '',
  });
  const [legalForm, setLegalForm] = useState({
    provision_code: '',
    act: 'Bharatiya Nagarik Suraksha Sanhita (BNSS), 2023',
    section: '',
    title: '',
    simple_explanation: '',
    approved_summary: '',
    source_url: 'https://www.indiacode.nic.in/handle/123456789/20099',
  });

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      if (mode === 'portals') {
        const res = await ApiService.getOfficialPortals();
        setItems(res.portals || []);
      } else if (mode === 'jurisdiction') {
        const res = await ApiService.getJurisdictionStations();
        setItems(res.stations || []);
      } else if (mode === 'legal') {
        const res = await ApiService.getLegalAwareness();
        setItems(res.provisions || []);
      } else if (mode === 'audit') {
        const res = await ApiService.getAuditLogs(120);
        setItems(res.logs || []);
      }
    } catch (err) {
      onToast?.(`Failed to load ${mode}: ${err.message}`);
    } finally {
      setLoading(false);
    }
  }, [mode, onToast]);

  useEffect(() => {
    setShowAdd(false);
    loadData();
  }, [loadData]);

  const handleCreatePortal = async (e) => {
    e.preventDefault();
    try {
      const services = portalForm.supported_services
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
      await ApiService.upsertOfficialPortal({ ...portalForm, supported_services: services });
      onToast?.('Official portal directory updated.');
      setShowAdd(false);
      loadData();
    } catch (err) {
      onToast?.(`Portal error: ${err.message}`);
    }
  };

  const handleCheckPortal = async (pid) => {
    try {
      const res = await ApiService.checkPortalHealth(pid);
      onToast?.(`${pid}: ${res.is_accessible ? 'Reachable' : 'Restricted/Timeout'} (${res.note})`);
      loadData();
    } catch (err) {
      onToast?.(`Health check failed: ${err.message}`);
    }
  };

  const handleCreateStation = async (e) => {
    e.preventDefault();
    try {
      const locs = stationForm.localities
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
      await ApiService.upsertJurisdictionStation({
        ...stationForm,
        localities: locs,
        lat: stationForm.lat ? parseFloat(stationForm.lat) : null,
        lng: stationForm.lng ? parseFloat(stationForm.lng) : null,
      });
      onToast?.('Jurisdiction police station entry saved.');
      setShowAdd(false);
      loadData();
    } catch (err) {
      onToast?.(`Station error: ${err.message}`);
    }
  };

  const handleCreateLegal = async (e) => {
    e.preventDefault();
    try {
      await ApiService.upsertLegalProvision(legalForm);
      onToast?.('Verified statutory provision updated.');
      setShowAdd(false);
      loadData();
    } catch (err) {
      onToast?.(`Legal update error: ${err.message}`);
    }
  };

  const meta = {
    portals: {
      title: 'Official State & Central Police Portals',
      subtitle: 'Manage verified .gov.in / .nic.in links and verify live portal accessibility',
      icon: Globe,
    },
    jurisdiction: {
      title: 'Jurisdiction Station Directory',
      subtitle: 'Maintain verified state/district/locality police station records and coordinates',
      icon: MapPin,
    },
    legal: {
      title: 'Verified Legal Awareness Knowledge Base',
      subtitle: 'Curated BNSS 2023 & BNS 2023 entries backed by India Code citations',
      icon: Scale,
    },
    audit: {
      title: 'Security & Privacy Audit Logs',
      subtitle: 'Tamper audit log stream (citizen declaration videos remain strictly private & hidden)',
      icon: History,
    },
  }[mode];

  const HeaderIcon = meta.icon;

  return (
    <div className="space-y-4 animate-fade-in">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h2 className="text-2xl font-extrabold text-[#0F172A] font-outfit flex items-center gap-2">
            <HeaderIcon className="w-6 h-6 text-[#D97706]" />
            <span>{meta.title}</span>
          </h2>
          <p className="text-xs text-[#64748B]">{meta.subtitle}</p>
        </div>

        <div className="flex items-center gap-2">
          <button
            onClick={loadData}
            className="px-3 py-2 rounded-xl bg-white border border-[#E2E8F0] text-xs font-semibold flex items-center gap-1.5 hover:bg-slate-50"
          >
            <RefreshCw className="w-3.5 h-3.5" />
            <span>Refresh</span>
          </button>
          {mode !== 'audit' && (
            <button
              onClick={() => setShowAdd(!showAdd)}
              className="px-3 py-2 rounded-xl bg-[#0B0F19] text-[#F5B82A] text-xs font-semibold flex items-center gap-1.5"
            >
              <Plus className="w-3.5 h-3.5" />
              <span>{showAdd ? 'Close Form' : 'Add / Update Entry'}</span>
            </button>
          )}
        </div>
      </div>

      {/* Add Forms */}
      {showAdd && mode === 'portals' && (
        <form onSubmit={handleCreatePortal} className="p-4 rounded-2xl bg-white border border-[#E2E8F0] grid grid-cols-1 md:grid-cols-2 gap-3 text-xs">
          <input required placeholder="Portal ID (e.g. STATE-MH)" value={portalForm.portal_id} onChange={(e) => setPortalForm({ ...portalForm, portal_id: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="State / UT" value={portalForm.state} onChange={(e) => setPortalForm({ ...portalForm, state: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Portal Name" value={portalForm.portal_name} onChange={(e) => setPortalForm({ ...portalForm, portal_name: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Official URL (.gov.in / .nic.in)" value={portalForm.official_url} onChange={(e) => setPortalForm({ ...portalForm, official_url: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Category" value={portalForm.portal_category} onChange={(e) => setPortalForm({ ...portalForm, portal_category: e.target.value })} className="p-2.5 border rounded-xl" />
          <input placeholder="Services (comma separated)" value={portalForm.supported_services} onChange={(e) => setPortalForm({ ...portalForm, supported_services: e.target.value })} className="p-2.5 border rounded-xl" />
          <div className="md:col-span-2 flex justify-end">
            <button type="submit" className="px-4 py-2 rounded-xl bg-[#0B0F19] text-white font-semibold">Save Official Portal</button>
          </div>
        </form>
      )}

      {showAdd && mode === 'jurisdiction' && (
        <form onSubmit={handleCreateStation} className="p-4 rounded-2xl bg-white border border-[#E2E8F0] grid grid-cols-1 md:grid-cols-3 gap-3 text-xs">
          <input required placeholder="Station Code (e.g. MH-MUM-ANDHERI)" value={stationForm.station_code} onChange={(e) => setStationForm({ ...stationForm, station_code: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Police Station Name" value={stationForm.police_station} onChange={(e) => setStationForm({ ...stationForm, police_station: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="State" value={stationForm.state} onChange={(e) => setStationForm({ ...stationForm, state: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="District" value={stationForm.district} onChange={(e) => setStationForm({ ...stationForm, district: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="City / Town" value={stationForm.city_town} onChange={(e) => setStationForm({ ...stationForm, city_town: e.target.value })} className="p-2.5 border rounded-xl" />
          <input placeholder="Localities (comma separated)" value={stationForm.localities} onChange={(e) => setStationForm({ ...stationForm, localities: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Address" value={stationForm.address} onChange={(e) => setStationForm({ ...stationForm, address: e.target.value })} className="p-2.5 border rounded-xl md:col-span-2" />
          <input placeholder="Helpline (e.g. 112)" value={stationForm.helpline} onChange={(e) => setStationForm({ ...stationForm, helpline: e.target.value })} className="p-2.5 border rounded-xl" />
          <input placeholder="Latitude (optional)" value={stationForm.lat} onChange={(e) => setStationForm({ ...stationForm, lat: e.target.value })} className="p-2.5 border rounded-xl" />
          <input placeholder="Longitude (optional)" value={stationForm.lng} onChange={(e) => setStationForm({ ...stationForm, lng: e.target.value })} className="p-2.5 border rounded-xl" />
          <div className="flex justify-end items-center">
            <button type="submit" className="px-4 py-2 rounded-xl bg-[#0B0F19] text-white font-semibold">Save Station</button>
          </div>
        </form>
      )}

      {showAdd && mode === 'legal' && (
        <form onSubmit={handleCreateLegal} className="p-4 rounded-2xl bg-white border border-[#E2E8F0] grid grid-cols-1 md:grid-cols-2 gap-3 text-xs">
          <input required placeholder="Code (e.g. BNSS_173_1)" value={legalForm.provision_code} onChange={(e) => setLegalForm({ ...legalForm, provision_code: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Act Name" value={legalForm.act} onChange={(e) => setLegalForm({ ...legalForm, act: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Section (e.g. Section 173(1))" value={legalForm.section} onChange={(e) => setLegalForm({ ...legalForm, section: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Title" value={legalForm.title} onChange={(e) => setLegalForm({ ...legalForm, title: e.target.value })} className="p-2.5 border rounded-xl" />
          <input required placeholder="Source URL (India Code)" value={legalForm.source_url} onChange={(e) => setLegalForm({ ...legalForm, source_url: e.target.value })} className="p-2.5 border rounded-xl md:col-span-2" />
          <textarea required rows={2} placeholder="Simple Explanation" value={legalForm.simple_explanation} onChange={(e) => setLegalForm({ ...legalForm, simple_explanation: e.target.value })} className="p-2.5 border rounded-xl md:col-span-2" />
          <textarea required rows={2} placeholder="Approved Statutory Summary" value={legalForm.approved_summary} onChange={(e) => setLegalForm({ ...legalForm, approved_summary: e.target.value })} className="p-2.5 border rounded-xl md:col-span-2" />
          <div className="md:col-span-2 flex justify-end">
            <button type="submit" className="px-4 py-2 rounded-xl bg-[#0B0F19] text-white font-semibold">Save Verified Provision</button>
          </div>
        </form>
      )}

      {/* List Display */}
      {loading ? (
        <div className="p-10 text-center text-xs text-[#64748B] bg-white rounded-2xl border">Loading...</div>
      ) : (
        <div className="bg-white rounded-2xl border border-[#E2E8F0] divide-y divide-[#F1F5F9]">
          {items.length === 0 ? (
            <div className="p-8 text-center text-xs text-[#64748B]">No entries available.</div>
          ) : mode === 'portals' ? (
            items.map((p) => (
              <div key={p.portal_id} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-xs">
                <div className="space-y-1">
                  <div className="flex items-center gap-2">
                    <span className="font-mono font-bold text-[#0F172A]">{p.portal_id}</span>
                    <span className="px-2 py-0.5 rounded-full bg-slate-100 font-semibold">{p.state}</span>
                    {p.is_accessible === true && <span className="text-[#059669] flex items-center gap-0.5"><CheckCircle className="w-3 h-3" /> Reachable</span>}
                    {p.is_accessible === false && <span className="text-[#D97706] flex items-center gap-0.5"><AlertCircle className="w-3 h-3" /> {p.accessibility_note || 'Restricted'}</span>}
                  </div>
                  <p className="font-semibold text-[#0F172A]">{p.portal_name}</p>
                  <a href={p.official_url} target="_blank" rel="noreferrer" className="text-blue-600 underline inline-flex items-center gap-1">
                    {p.official_url} <ExternalLink className="w-3 h-3" />
                  </a>
                  <p className="text-[11px] text-[#64748B]">Verified: {p.last_verified_date} · {(p.supported_services || []).join(', ')}</p>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <button onClick={() => handleCheckPortal(p.portal_id)} className="px-2.5 py-1.5 rounded-lg border text-[11px] font-semibold hover:bg-slate-50">
                    Test Live
                  </button>
                  <button
                    onClick={async () => {
                      await ApiService.deleteOfficialPortal(p.portal_id);
                      loadData();
                    }}
                    className="p-1.5 rounded-lg text-red-600 hover:bg-red-50"
                    title="Delete"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
            ))
          ) : mode === 'jurisdiction' ? (
            items.map((st) => (
              <div key={st.station_code} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs">
                <div className="space-y-0.5">
                  <div className="flex items-center gap-2">
                    <span className="font-mono font-bold">{st.station_code}</span>
                    <span className="px-2 py-0.5 rounded-full bg-slate-100">{st.state} · {st.district}</span>
                  </div>
                  <p className="font-semibold text-[#0F172A]">{st.police_station} ({st.city_town})</p>
                  <p className="text-[#64748B]">{st.address}</p>
                </div>
                <button
                  onClick={async () => {
                    await ApiService.deleteJurisdictionStation(st.station_code);
                    loadData();
                  }}
                  className="p-1.5 rounded-lg text-red-600 hover:bg-red-50 self-end sm:self-center"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            ))
          ) : mode === 'legal' ? (
            items.map((pr) => (
              <div key={pr.provision_code} className="p-4 space-y-1 text-xs">
                <div className="flex items-center gap-2">
                  <span className="font-mono font-bold text-[#0F172A]">{pr.provision_code}</span>
                  <span className="px-2 py-0.5 rounded-full bg-[#FEF3C7] text-[#92400E] font-semibold">{pr.section}</span>
                </div>
                <p className="font-semibold text-[#0F172A]">{pr.title}</p>
                <p className="text-[#475569]">{pr.simple_explanation}</p>
                <p className="text-[11px] text-[#64748B]">Verified {pr.last_verified_date} · {pr.source_url}</p>
              </div>
            ))
          ) : (
            items.map((log, i) => (
              <div key={i} className="p-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs">
                <div>
                  <span className="font-mono font-bold text-[#0F172A]">{log.action}</span>
                  <span className="text-[#64748B] ml-2">by {log.actor_email} · {log.resource_type} ({log.resource_id})</span>
                </div>
                <span className="font-mono text-[11px] text-[#64748B]">{log.created_at}</span>
              </div>
            ))
          )}
        </div>
      )}
    </div>
  );
};
