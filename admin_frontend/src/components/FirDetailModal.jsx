import React, { useState } from 'react';
import { 
  X, 
  Shield, 
  Calendar, 
  MapPin, 
  User, 
  Phone, 
  Mail, 
  FileText, 
  Download, 
  Printer, 
  CheckCircle, 
  XCircle, 
  AlertTriangle,
  FileCheck,
  Paperclip,
  Clock,
  Layers,
  Scale,
  DollarSign,
  UserCheck
} from 'lucide-react';
import { ApiService } from '../services/api';

export const FirDetailModal = ({ fir, onClose, onUpdateStatus }) => {
  if (!fir) return null;

  const [selectedStatus, setSelectedStatus] = useState(fir.status || 'Pending');
  const [remarks, setRemarks] = useState(fir.admin_remarks || '');
  const [officer, setOfficer] = useState(fir.investigating_officer || 'Duty Officer');
  const [isUpdating, setIsUpdating] = useState(false);
  const [updateMsg, setUpdateMsg] = useState('');

  const handleStatusSubmit = async () => {
    setIsUpdating(true);
    setUpdateMsg('');
    try {
      await onUpdateStatus(fir.fir_id, selectedStatus, remarks, officer);
      setUpdateMsg('Status & endorsement saved successfully.');
      setTimeout(() => setUpdateMsg(''), 3000);
    } catch (e) {
      setUpdateMsg(`Error: ${e.message}`);
    } finally {
      setIsUpdating(false);
    }
  };

  const isPending = fir.status === 'Pending';
  const isApproved = fir.status === 'Approved';
  const isRejected = fir.status === 'Rejected';

  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-slate-950/80 backdrop-blur-sm flex items-center justify-center p-4 sm:p-6 animate-fade-in">
      <div className="relative w-full max-w-4xl bg-slate-900 border border-slate-700/80 rounded-3xl shadow-2xl overflow-hidden flex flex-col max-h-[92vh]">
        {/* Header */}
        <div className="p-6 bg-slate-950 border-b border-slate-800 flex items-center justify-between sticky top-0 z-10">
          <div className="flex items-center space-x-3">
            <div className="p-2.5 rounded-xl bg-blue-600/10 border border-blue-500/20 text-blue-400">
              <Shield className="w-6 h-6" />
            </div>
            <div>
              <div className="flex items-center space-x-3">
                <h3 className="text-lg font-bold text-white font-mono">{fir.fir_id}</h3>
                <span
                  className={`text-xs px-3 py-1 rounded-full font-bold border uppercase tracking-wider ${
                    isApproved
                      ? 'bg-emerald-500/10 text-emerald-300 border-emerald-500/30'
                      : isRejected
                      ? 'bg-rose-500/10 text-rose-300 border-rose-500/30'
                      : 'bg-amber-500/10 text-amber-300 border-amber-500/30 animate-pulse'
                  }`}
                >
                  {fir.status || 'Pending Review'}
                </span>
              </div>
              <p className="text-xs text-slate-400 mt-0.5">
                Integrated Form IF-1 · Sec 173 B.N.S.S. (2023) · Filed on {fir.date}
              </p>
            </div>
          </div>

          <div className="flex items-center space-x-2">
            <button
              onClick={() => window.print()}
              className="p-2 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-300 hover:text-white transition"
              title="Print Dossier"
            >
              <Printer className="w-4 h-4" />
            </button>
            <button
              onClick={onClose}
              className="p-2 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-400 hover:text-white transition"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        {/* Scrollable Content */}
        <div className="p-6 overflow-y-auto space-y-6 text-xs text-slate-300">
          {/* 👮 Police Administrative Action Box */}
          <div className="p-4 rounded-2xl bg-slate-950/90 border border-slate-700/80 shadow-inner space-y-3">
            <div className="flex items-center justify-between">
              <span className="text-xs font-bold uppercase tracking-wider text-amber-400 flex items-center gap-1.5">
                <Scale className="w-4 h-4" />
                Police Administrative Action & Endorsement
              </span>
              {updateMsg && (
                <span className="text-xs text-emerald-400 font-semibold animate-pulse">{updateMsg}</span>
              )}
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div>
                <label className="block text-[11px] font-semibold text-slate-400 mb-1">Status Verdict</label>
                <select
                  value={selectedStatus}
                  onChange={(e) => setSelectedStatus(e.target.value)}
                  className="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2 text-xs text-white focus:outline-none focus:border-blue-500"
                >
                  <option value="Pending">Pending Review</option>
                  <option value="Approved">Approved & Registered</option>
                  <option value="Rejected">Rejected / Dismissed</option>
                </select>
              </div>

              <div>
                <label className="block text-[11px] font-semibold text-slate-400 mb-1">Investigating Officer (IO)</label>
                <input
                  type="text"
                  value={officer}
                  onChange={(e) => setOfficer(e.target.value)}
                  placeholder="Officer Name / Badge #"
                  className="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2 text-xs text-white focus:outline-none focus:border-blue-500"
                />
              </div>

              <div className="flex items-end">
                <button
                  onClick={handleStatusSubmit}
                  disabled={isUpdating}
                  className="w-full bg-blue-600 hover:bg-blue-500 text-white font-bold py-2 px-4 rounded-xl shadow-lg shadow-blue-600/30 transition disabled:opacity-50"
                >
                  {isUpdating ? 'Saving...' : 'Apply Status Update'}
                </button>
              </div>
            </div>

            <div>
              <label className="block text-[11px] font-semibold text-slate-400 mb-1">Officer Notes / Case Remarks</label>
              <input
                type="text"
                value={remarks}
                onChange={(e) => setRemarks(e.target.value)}
                placeholder="e.g. Verified with complainant in person; forwarded to Crime Branch."
                className="w-full bg-slate-900 border border-slate-700 rounded-xl px-3 py-2 text-xs text-white focus:outline-none focus:border-blue-500"
              />
            </div>
          </div>

          {/* Grid: Complainant & Jurisdiction */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {/* Complainant Card */}
            <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-3">
              <h4 className="text-xs font-bold uppercase tracking-wider text-blue-400 flex items-center gap-1.5">
                <User className="w-4 h-4" /> Complainant / Informant (Sec 173)
              </h4>
              <div className="grid grid-cols-2 gap-2 text-slate-300">
                <div>
                  <span className="text-slate-500 block text-[10px]">Full Name</span>
                  <span className="font-semibold text-white">{fir.complainant_name || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Father / Husband Name</span>
                  <span className="font-medium">{fir.complainant_father_husband || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Phone</span>
                  <span className="font-mono text-emerald-400">{fir.complainant_phone || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Email</span>
                  <span className="font-mono text-blue-400 truncate block">{fir.email || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">DOB / Age</span>
                  <span>{fir.complainant_dob_year || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Nationality / Occupation</span>
                  <span>{fir.complainant_nationality || 'Indian'} · {fir.complainant_occupation || 'Citizen'}</span>
                </div>
                <div className="col-span-2">
                  <span className="text-slate-500 block text-[10px]">Residential Address</span>
                  <span className="text-slate-300">{fir.complainant_address || 'Address not recorded'}</span>
                </div>
              </div>
            </div>

            {/* Police Station Jurisdiction & Incident Location */}
            <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-3">
              <h4 className="text-xs font-bold uppercase tracking-wider text-indigo-400 flex items-center gap-1.5">
                <MapPin className="w-4 h-4" /> Police Jurisdiction & Incident Locus
              </h4>
              <div className="grid grid-cols-2 gap-2 text-slate-300">
                <div>
                  <span className="text-slate-500 block text-[10px]">Police Station</span>
                  <span className="font-semibold text-white">{fir.police_station || 'Central Station'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">District & State</span>
                  <span>{fir.district || 'City'}, {fir.state || 'State'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Distance from PS</span>
                  <span>{fir.distance_from_ps || 'Approx 2-3 km'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Incident Date & Time</span>
                  <span className="font-mono text-amber-300">{fir.incident_date_time || 'Recorded'}</span>
                </div>
                <div className="col-span-2">
                  <span className="text-slate-500 block text-[10px]">Exact Place of Occurrence</span>
                  <span className="text-slate-300">{fir.incident_place || 'Not explicitly detailed'}</span>
                </div>
              </div>
            </div>
          </div>

          {/* Legal Offences, Charges & Suspects */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {/* Legal Classification */}
            <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-2">
              <h4 className="text-xs font-bold uppercase tracking-wider text-amber-400 flex items-center gap-1.5">
                <Scale className="w-4 h-4" /> BNS Acts & Sections
              </h4>
              <div className="p-3 bg-slate-900 rounded-xl border border-slate-800 font-mono text-amber-300 text-xs">
                {fir.acts_sections || 'Bharatiya Nyaya Sanhita, 2023'}
              </div>
              <div className="text-[11px] text-slate-400 flex items-center gap-2">
                <span>Crime Category:</span>
                <span className="font-semibold text-white px-2 py-0.5 rounded bg-slate-800 border border-slate-700">
                  {fir.crime_type || 'General Offence'}
                </span>
              </div>
            </div>

            {/* Suspects & Stolen Property */}
            <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-2">
              <h4 className="text-xs font-bold uppercase tracking-wider text-rose-400 flex items-center gap-1.5">
                <AlertTriangle className="w-4 h-4" /> Suspects & Property Damage
              </h4>
              <div className="text-slate-300">
                <span className="text-slate-500 block text-[10px]">Suspect Particulars</span>
                <p className="font-medium text-slate-200 mt-0.5">{fir.suspect_details || 'Unknown persons'}</p>
              </div>
              <div className="pt-2 border-t border-slate-800/80 grid grid-cols-2 gap-2">
                <div>
                  <span className="text-slate-500 block text-[10px]">Stolen Property</span>
                  <span className="font-medium">{fir.stolen_properties || 'None reported'}</span>
                </div>
                <div>
                  <span className="text-slate-500 block text-[10px]">Estimated Value</span>
                  <span className="font-mono font-bold text-emerald-400">
                    {fir.total_value ? `₹${fir.total_value}` : 'Nil'}
                  </span>
                </div>
              </div>
            </div>
          </div>

          {/* Full Chronological First Information Narrative */}
          <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 space-y-2">
            <h4 className="text-xs font-bold uppercase tracking-wider text-slate-300 flex items-center gap-1.5">
              <FileText className="w-4 h-4 text-blue-400" /> First Information Statement / Narrative
            </h4>
            <div className="p-4 rounded-xl bg-slate-900 border border-slate-800/80 text-slate-200 leading-relaxed font-sans whitespace-pre-wrap select-text text-xs max-h-56 overflow-y-auto">
              {fir.description || 'No detailed narrative stored.'}
            </div>
          </div>

          {/* Evidence Attachments & Official Documents */}
          <div className="p-4 rounded-2xl bg-slate-950/60 border border-slate-800 flex flex-col sm:flex-row items-center justify-between gap-3">
            <div className="flex items-center space-x-3">
              <div className="p-2 rounded-xl bg-amber-500/10 border border-amber-500/20 text-amber-400">
                <Paperclip className="w-5 h-5" />
              </div>
              <div>
                <span className="font-semibold text-white block">Official Police Documents & Evidence</span>
                <span className="text-[11px] text-slate-400">
                  {fir.evidence_id ? 'Digital Evidence Attached (GridFS)' : 'No physical evidence uploaded'}
                </span>
              </div>
            </div>

            <div className="flex items-center space-x-2">
              {/* Evidence Download */}
              {fir.evidence_id && (
                <a
                  href={ApiService.getEvidenceUrl(fir.evidence_id)}
                  target="_blank"
                  rel="noreferrer"
                  className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-700 font-semibold text-xs transition"
                >
                  <Download className="w-3.5 h-3.5 text-blue-400" />
                  <span>Download Evidence</span>
                </a>
              )}

              {/* Official PDF */}
              {fir.pdf_file && (
                <a
                  href={ApiService.getPdfUrl(fir.pdf_file)}
                  target="_blank"
                  rel="noreferrer"
                  className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-blue-600 hover:bg-blue-500 text-white font-semibold text-xs transition shadow-lg shadow-blue-600/30"
                >
                  <FileText className="w-3.5 h-3.5" />
                  <span>View Official PDF</span>
                </a>
              )}
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="p-4 bg-slate-950 border-t border-slate-800 flex items-center justify-between text-xs text-slate-400">
          <span>FIR Registry ID: <strong className="text-white font-mono">{fir.fir_id}</strong></span>
          <button
            onClick={onClose}
            className="px-4 py-2 rounded-xl bg-slate-800 hover:bg-slate-700 text-slate-200 font-semibold transition"
          >
            Close Dossier
          </button>
        </div>
      </div>
    </div>
  );
};

