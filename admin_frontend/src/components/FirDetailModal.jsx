import React, { useState } from 'react';
import { 
  X, 
  Shield, 
  MapPin, 
  User, 
  FileText, 
  Download, 
  Printer, 
  Paperclip,
  Scale,
  AlertTriangle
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
      setUpdateMsg('Status & endorsement saved.');
      setTimeout(() => setUpdateMsg(''), 3000);
    } catch (e) {
      setUpdateMsg(`Error: ${e.message}`);
    } finally {
      setIsUpdating(false);
    }
  };

  const status = (fir.status || 'Pending').toString();
  const sLow = status.toLowerCase();
  const isPending = sLow === 'pending';
  const isApproved = sLow === 'approved' || sLow === 'confirmed';
  const isRejected = sLow === 'rejected';

  return (
    <div className="fixed inset-0 z-50 overflow-y-auto bg-slate-900/50 backdrop-blur-sm flex items-center justify-center p-4 sm:p-6">
      <div className="relative w-full max-w-4xl bg-white border border-[#E2E8F0] rounded-[24px] shadow-2xl overflow-hidden flex flex-col max-h-[92vh]">
        {/* Header — Deep Obsidian with TrueFile Gold */}
        <div className="p-5 bg-[#0B0F19] text-white flex items-center justify-between sticky top-0 z-10">
          <div className="flex items-center space-x-3">
            <div className="p-2 rounded-xl bg-white/10 border border-[#F5B82A]/40 text-[#F5B82A]">
              <Shield className="w-5 h-5" />
            </div>
            <div>
              <div className="flex items-center space-x-3">
                <h3 className="text-lg font-bold text-white font-mono">{fir.fir_id}</h3>
                <span
                  className={`text-[11px] px-2.5 py-0.5 rounded-full font-bold uppercase tracking-wider font-outfit ${
                    isApproved
                      ? 'bg-[#10B981] text-white'
                      : isRejected
                      ? 'bg-[#EF4444] text-white'
                      : 'bg-[#F5B82A] text-[#0B0F19]'
                  }`}
                >
                  {fir.status || 'Pending Review'}
                </span>
              </div>
              <p className="text-[11px] text-[#94A3B8] font-medium mt-0.5">
                Citizen-Prepared Complaint Draft · B.N.S.S. Sec 173 Reference · Submitted {fir.date}
              </p>
            </div>
          </div>

          <div className="flex items-center space-x-2">
            <button
              onClick={() => window.print()}
              className="p-2 rounded-xl bg-white/10 hover:bg-white/20 text-slate-200 transition"
              title="Print Dossier"
            >
              <Printer className="w-4 h-4" />
            </button>
            <button
              onClick={onClose}
              className="p-2 rounded-xl bg-white/10 hover:bg-white/20 text-slate-300 hover:text-white transition"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        {/* Scrollable Content */}
        <div className="p-6 overflow-y-auto space-y-5 text-xs text-[#0F172A]">
          <div className="p-3 rounded-xl bg-[#FEF2F2] border border-[#FECACA] text-[#991B1B] font-semibold flex items-center justify-between gap-2">
            <span>CITIZEN-PREPARED COMPLAINT DRAFT – Not an officially registered FIR until formally recorded by Police Officer.</span>
            {fir.declaration_reference && (
              <span className="font-mono text-[11px] bg-white px-2 py-0.5 rounded border border-[#FECACA] shrink-0">
                CAS Ref: {fir.declaration_reference} (Media Private)
              </span>
            )}
          </div>
          {/* Police Action Panel */}
          <div className="p-4 rounded-[18px] bg-[#F8FAFC] border border-[#E2E8F0] space-y-3">
            <div className="flex items-center justify-between">
              <span className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
                <Scale className="w-4 h-4 text-[#D97706]" />
                Police Administrative Action & Case Verdict
              </span>
              {updateMsg && (
                <span className="text-xs text-[#059669] font-semibold">{updateMsg}</span>
              )}
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div>
                <label className="block text-[11px] font-semibold text-[#64748B] mb-1 font-outfit">Case Status</label>
                <select
                  value={selectedStatus}
                  onChange={(e) => setSelectedStatus(e.target.value)}
                  className="w-full bg-white border border-[#E2E8F0] rounded-xl px-3 py-2 text-xs text-[#0F172A] focus:outline-none focus:border-[#0B0F19] font-outfit"
                >
                  <option value="Pending">Pending Review</option>
                  <option value="Approved">Approved & Registered</option>
                  <option value="Rejected">Rejected / Dismissed</option>
                </select>
              </div>

              <div>
                <label className="block text-[11px] font-semibold text-[#64748B] mb-1 font-outfit">Investigating Officer (IO)</label>
                <input
                  type="text"
                  value={officer}
                  onChange={(e) => setOfficer(e.target.value)}
                  placeholder="Officer Name / Badge #"
                  className="w-full bg-white border border-[#E2E8F0] rounded-xl px-3 py-2 text-xs text-[#0F172A] focus:outline-none focus:border-[#0B0F19]"
                />
              </div>

              <div className="flex items-end">
                <button
                  onClick={handleStatusSubmit}
                  disabled={isUpdating}
                  className="w-full bg-[#0B0F19] hover:bg-slate-800 text-white font-outfit font-bold py-2 px-4 rounded-xl transition duration-150 shadow-sm disabled:opacity-50 text-xs border border-[#F5B82A]/30"
                >
                  <span className="text-[#F5B82A]">{isUpdating ? 'Saving...' : 'Apply Status Update'}</span>
                </button>
              </div>
            </div>

            <div>
              <label className="block text-[11px] font-semibold text-[#64748B] mb-1 font-outfit">Officer Endorsement / Case Remarks</label>
              <input
                type="text"
                value={remarks}
                onChange={(e) => setRemarks(e.target.value)}
                placeholder="e.g. Complainant verified; case assigned to Station Crime Branch."
                className="w-full bg-white border border-[#E2E8F0] rounded-xl px-3 py-2 text-xs text-[#0F172A] focus:outline-none focus:border-[#0B0F19]"
              />
            </div>
          </div>

          {/* Grid: Complainant & Jurisdiction */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {/* Complainant Card */}
            <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] space-y-3">
              <h4 className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
                <User className="w-4 h-4 text-[#D97706]" /> Complainant / Informant (Sec 173)
              </h4>
              <div className="grid grid-cols-2 gap-2">
                <div>
                  <span className="text-[#64748B] block text-[10px]">Full Name</span>
                  <span className="font-semibold text-[#0F172A] font-outfit">{fir.complainant_name || fir.name || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Father / Husband Name</span>
                  <span className="font-medium text-[#0F172A]">{fir.complainant_father_husband || fir.complainant_father_husband_name || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Phone</span>
                  <span className="font-mono text-[#059669] font-medium">{fir.complainant_phone || fir.contact || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Email</span>
                  <span className="font-mono text-[#0F172A] truncate block">{fir.email || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">DOB / Age</span>
                  <span className="text-[#0F172A]">{fir.complainant_dob_year || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Nationality / Occupation</span>
                  <span className="text-[#0F172A]">{fir.complainant_nationality || 'Indian'} · {fir.complainant_occupation || 'Citizen'}</span>
                </div>
                <div className="col-span-2">
                  <span className="text-[#64748B] block text-[10px]">Residential Address</span>
                  <span className="text-[#0F172A]">{fir.complainant_address || fir.address || 'Address not recorded'}</span>
                </div>
              </div>
            </div>

            {/* Police Station Jurisdiction & Location */}
            <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] space-y-3">
              <h4 className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
                <MapPin className="w-4 h-4 text-[#D97706]" /> Police Jurisdiction & Incident Locus
              </h4>
              <div className="grid grid-cols-2 gap-2">
                <div>
                  <span className="text-[#64748B] block text-[10px]">Police Station</span>
                  <span className="font-semibold text-[#0F172A] font-outfit">{fir.police_station || fir.place || 'Central Station'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">District & State</span>
                  <span className="text-[#0F172A]">{fir.district || 'City'}, {fir.state || 'State'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Distance from PS</span>
                  <span className="text-[#0F172A]">{fir.distance_from_ps || fir.place_of_occurrence_direction_distance || 'Approx 2-3 km'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Incident Date & Time</span>
                  <span className="font-mono text-[#D97706] font-semibold">{fir.incident_date_time || fir.occurrence_day_date_time || 'Recorded'}</span>
                </div>
                <div className="col-span-2">
                  <span className="text-[#64748B] block text-[10px]">Exact Place of Occurrence</span>
                  <span className="text-[#0F172A]">{fir.incident_place || fir.place_of_occurrence_address || fir.place || 'Not explicitly detailed'}</span>
                </div>
              </div>
            </div>
          </div>

          {/* Legal Offences, Charges & Suspects */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {/* Legal Classification */}
            <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] space-y-2">
              <h4 className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
                <Scale className="w-4 h-4 text-[#D97706]" /> BNS Acts & Penal Sections
              </h4>
              <div className="p-3 bg-[#F8FAFC] rounded-xl border border-[#E2E8F0] font-mono text-[#B45309] text-xs font-semibold">
                {fir.acts_sections || fir.acts_and_sections || 'Bharatiya Nyaya Sanhita, 2023'}
              </div>
              <div className="text-[11px] text-[#64748B] flex items-center gap-2">
                <span>Crime Classification:</span>
                <span className="font-semibold text-[#0F172A] px-2 py-0.5 rounded bg-[#F1F5F9] border border-[#E2E8F0] font-outfit">
                  {fir.crime_type || 'General Offence'}
                </span>
              </div>
            </div>

            {/* Suspects & Stolen Property */}
            <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] space-y-2">
              <h4 className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
                <AlertTriangle className="w-4 h-4 text-[#DC2626]" /> Suspects & Property Damage
              </h4>
              <div>
                <span className="text-[#64748B] block text-[10px]">Suspect Particulars</span>
                <p className="font-medium text-[#0F172A] mt-0.5">{fir.suspect_details || 'Unknown persons'}</p>
              </div>
              <div className="pt-2 border-t border-[#F1F5F9] grid grid-cols-2 gap-2">
                <div>
                  <span className="text-[#64748B] block text-[10px]">Stolen Property</span>
                  <span className="font-medium text-[#0F172A]">{fir.stolen_properties || 'None reported'}</span>
                </div>
                <div>
                  <span className="text-[#64748B] block text-[10px]">Estimated Value</span>
                  <span className="font-mono font-bold text-[#059669]">
                    {fir.total_value ? `₹${fir.total_value}` : (fir.total_value_stolen || 'Nil')}
                  </span>
                </div>
              </div>
            </div>
          </div>

          {/* Incident Narrative */}
          <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] space-y-2">
            <h4 className="text-xs font-bold uppercase tracking-wider text-[#0F172A] flex items-center gap-1.5 font-outfit">
              <FileText className="w-4 h-4 text-[#0B0F19]" /> First Information Narrative Statement
            </h4>
            <div className="p-4 rounded-xl bg-[#F8FAFC] border border-[#E2E8F0] text-[#0F172A] leading-relaxed font-sans whitespace-pre-wrap select-text text-xs max-h-56 overflow-y-auto">
              {fir.description || fir.fir_contents || 'No detailed narrative stored.'}
            </div>
          </div>

          {/* Evidence Attachments */}
          <div className="p-4 rounded-[18px] bg-white border border-[#E2E8F0] flex flex-col sm:flex-row items-center justify-between gap-3">
            <div className="flex items-center space-x-3">
              <div className="p-2 rounded-xl bg-[#FEF3C7] text-[#B45309] border border-[#FDE68A]">
                <Paperclip className="w-5 h-5" />
              </div>
              <div>
                <span className="font-semibold text-[#0F172A] block font-outfit">Official Attachments & Evidence</span>
                <span className="text-[11px] text-[#64748B]">
                  {fir.evidence_id ? 'Digital Media Stored in GridFS' : 'No digital evidence uploaded'}
                </span>
              </div>
            </div>

            <div className="flex items-center space-x-2">
              {fir.evidence_id && (
                <a
                  href={ApiService.getEvidenceUrl(fir.evidence_id)}
                  target="_blank"
                  rel="noreferrer"
                  className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-[#F8FAFC] hover:bg-[#F1F5F9] text-[#0F172A] border border-[#E2E8F0] font-semibold text-xs font-outfit transition"
                >
                  <Download className="w-3.5 h-3.5 text-[#0F172A]" />
                  <span>Download Evidence</span>
                </a>
              )}

              {(fir.pdf_file || fir.fir_id) && (
                <a
                  href={ApiService.getPdfUrl(fir.pdf_file || `${fir.fir_id}.pdf`)}
                  target="_blank"
                  rel="noreferrer"
                  className="flex items-center space-x-1.5 px-3 py-2 rounded-xl bg-[#0B0F19] hover:bg-slate-800 text-[#F5B82A] font-semibold text-xs font-outfit transition shadow-sm border border-[#F5B82A]/30"
                >
                  <FileText className="w-3.5 h-3.5" />
                  <span>View Official PDF</span>
                </a>
              )}
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="p-4 bg-[#F8FAFC] border-t border-[#E2E8F0] flex items-center justify-between text-xs text-[#64748B]">
          <span className="font-outfit">FIR Reference: <strong className="text-[#0F172A] font-mono">{fir.fir_id}</strong></span>
          <button
            onClick={onClose}
            className="px-4 py-2 rounded-xl bg-white hover:bg-slate-100 text-[#0F172A] border border-[#E2E8F0] font-semibold font-outfit transition"
          >
            Close Dossier
          </button>
        </div>
      </div>
    </div>
  );
};
