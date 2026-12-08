import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/security_dialogs.dart';
import 'result_screen.dart';

class CitizenAttestationScreen extends StatefulWidget {
  final String? draftId;
  final int draftVersion;
  final String? draftContent;
  final Map<String, dynamic>? structuredData;
  final String? incidentSummary;
  final String? email;
  final bool popWithReceipt;
  final Map<String, dynamic>? classification;
  final Map<String, dynamic>? qualityReport;

  const CitizenAttestationScreen({
    super.key,
    this.draftId,
    this.draftVersion = 1,
    this.draftContent,
    this.structuredData,
    this.incidentSummary,
    this.email,
    this.popWithReceipt = false,
    this.classification,
    this.qualityReport,
  });

  @override
  State<CitizenAttestationScreen> createState() =>
      _CitizenAttestationScreenState();
}

class _CitizenAttestationScreenState extends State<CitizenAttestationScreen> {
  static const String _declarationText =
      "I confirm the FIR/complaint I am filing is true, and I understand that knowingly providing false information may have legal consequences.";

  late TextEditingController _summaryCtrl;
  late TextEditingController _draftCtrl;
  bool _consentGiven = false;
  bool _submitting = false;
  String _userEmail = '';

  Map<String, dynamic>? _attestationReceipt;

  @override
  void initState() {
    super.initState();
    _userEmail = (widget.email ?? '').trim();
    _draftCtrl = TextEditingController(text: widget.draftContent ?? '');
    _summaryCtrl = TextEditingController(
      text: widget.incidentSummary ??
          (widget.draftContent != null && widget.draftContent!.length > 260
              ? "${widget.draftContent!.substring(0, 260)}..."
              : widget.draftContent ?? ''),
    );
    if (widget.draftId != null) {
      _checkExistingAttestation();
    }
  }

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _draftCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkExistingAttestation() async {
    final res = await ApiService.getAttestationByDraft(widget.draftId!);
    if (!mounted) return;
    if (res['status'] == 'success' && res['attestation'] is Map) {
      if (res['re_confirmation_required'] == true) {
        _showSnack(
          "Your complaint draft changed since the previous declaration. Please submit a fresh confirmation for this version.",
          isWarning: true,
        );
      } else if (res['valid_for_latest_draft'] == true) {
        setState(() {
          _attestationReceipt = Map<String, dynamic>.from(res['attestation']);
        });
      }
    }
  }

  Future<void> _submitAttestation() async {
    if (_draftCtrl.text.trim().isEmpty) {
      _showSnack("Draft text cannot be empty before submitting attestation.", isError: true);
      return;
    }
    if (!_consentGiven) {
      _showSnack("Please tick the self-declaration checkbox first.", isError: true);
      return;
    }

    if (_userEmail.isEmpty) {
      final sess = await SecurityService.getUserSession();
      _userEmail = sess?['email']?.trim() ?? '';
    }
    if (!mounted) return;
    final hasToken = await SessionTokenReauthDialog.ensureToken(
      context,
      email: _userEmail,
    );
    if (!hasToken || !mounted) return;

    setState(() => _submitting = true);

    try {
      final activeDraftId = (widget.draftId != null && widget.draftId!.isNotEmpty)
          ? widget.draftId!
          : "DRAFT-${DateTime.now().millisecondsSinceEpoch}";

      var res = await ApiService.createAttestation(
        draftId: activeDraftId,
        draftVersion: widget.draftVersion,
        draftContent: _draftCtrl.text.trim(),
        structuredData: widget.structuredData,
        incidentSummary: _summaryCtrl.text.trim(),
        declarationType: 'text',
        declarationStatement: _declarationText,
        consentGiven: _consentGiven,
      );
      if (res['status_code'] == 401 && mounted) {
        final refreshed = await SessionTokenReauthDialog.promptLogin(
          context,
          email: _userEmail,
        );
        if (refreshed) {
          res = await ApiService.createAttestation(
            draftId: activeDraftId,
            draftVersion: widget.draftVersion,
            draftContent: _draftCtrl.text.trim(),
            structuredData: widget.structuredData,
            incidentSummary: _summaryCtrl.text.trim(),
            declarationType: 'text',
            declarationStatement: _declarationText,
            consentGiven: _consentGiven,
          );
        }
      }

      if (!mounted) return;
      if (res['status'] == 'success' && res['attestation'] is Map) {
        final receipt = Map<String, dynamic>.from(res['attestation']);
        setState(() {
          _attestationReceipt = receipt;
        });
        _showSnack("Self-declaration verified! Official portal copy button is now unlocked.");
        if (widget.popWithReceipt) {
          Navigator.pop(context, receipt);
        } else {
          final em = widget.email ?? await SecurityService.getLastActiveEmail() ?? 'guest';
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ResultScreen(
                firText: _draftCtrl.text.trim(),
                firData: widget.structuredData ?? {},
                description: _draftCtrl.text.trim(),
                email: em,
                draftId: receipt['draft_id']?.toString(),
                draftVersion: int.tryParse(receipt['draft_version'].toString()) ?? 1,
                declarationReference: receipt['declaration_reference']?.toString(),
                classification: widget.classification,
                qualityReport: widget.qualityReport,
              ),
            ),
          );
        }
      } else {
        _showSnack(res['message'] ?? 'Attestation failed.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteMyAttestation() async {
    final ref = _attestationReceipt?['declaration_reference']?.toString();
    if (ref == null) return;
    final res = await ApiService.deleteAttestation(ref);
    if (!mounted) return;
    if (res['status'] == 'success') {
      setState(() => _attestationReceipt = null);
      _showSnack("Declaration deleted permanently.");
    } else {
      _showSnack(res['message'] ?? 'Delete failed', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false, bool isWarning = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFEF4444)
            : isWarning
                ? const Color(0xFFF59E0B)
                : const Color(0xFF10B981),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        foregroundColor: Colors.white,
        title: const Text(
          "Citizen Attestation (CAS)",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Text(
                "Self-Attested Declaration: Cryptographically binds your confirmation checkbox to this exact draft version via SHA-256.",
                style: TextStyle(fontSize: 12.5, color: Color(0xFF065F46), height: 1.4),
              ),
            ),
            const SizedBox(height: 14),

            if (_attestationReceipt != null) _buildReceiptCard(_attestationReceipt!),

            // 1. Concise Incident Summary & Corrections
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "1. Review Incident Summary (Draft v${widget.draftVersion})",
                    style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _summaryCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: "Concise Incident Summary",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (widget.draftContent == null || widget.draftContent!.isEmpty) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _draftCtrl,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: "Full Complaint Draft Text",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 2. Legal Accountability Warning & Declaration Statement
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.gavel_rounded, color: Color(0xFFDC2626), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Legal Accountability & Warning: Knowingly making a false complaint or providing false information to public authorities may invite prosecution under BNS 2023 (Sections 217 / 248). Honest mistakes or uncertain details do not violate the law.",
                      style: TextStyle(fontSize: 12, color: Color(0xFF991B1B), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),

            GlassCard(
              padding: const EdgeInsets.all(16),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "2. Citizen Declaration Statement",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _declarationText,
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF1E293B), height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3. Explicit Consent Checkbox & Submit
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _consentGiven,
                    onChanged: (v) => setState(() => _consentGiven = v ?? false),
                    title: const Text(
                      "I confirm the FIR/complaint I am filing is true, and I consent to bind my citizen declaration hash to this exact draft version.",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    onPressed: _submitting ? null : _submitAttestation,
                    isLoading: _submitting,
                    text: "Sign & Generate Declaration Hash",
                    icon: Icons.fingerprint_rounded,
                  ),
                  if (_attestationReceipt != null) ...[
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B0F19),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        final em = widget.email ?? await SecurityService.getLastActiveEmail() ?? 'guest';
                        if (!context.mounted) return;
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ResultScreen(
                              firText: _draftCtrl.text.trim(),
                              firData: widget.structuredData ?? {},
                              description: _draftCtrl.text.trim(),
                              email: em,
                              draftId: _attestationReceipt!['draft_id']?.toString(),
                              draftVersion: int.tryParse(_attestationReceipt!['draft_version'].toString()) ?? 1,
                              declarationReference: _attestationReceipt!['declaration_reference']?.toString(),
                              classification: widget.classification,
                              qualityReport: widget.qualityReport,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded),
                      label: const Text("Proceed to Draft Preview & Export"),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(Map<String, dynamic> receipt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF22C55E), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: Color(0xFF15803D)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Attestation Recorded: ${receipt['declaration_reference']}",
                  style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF14532D)),
                ),
              ),
              IconButton(
                tooltip: "Delete My Declaration",
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                onPressed: _deleteMyAttestation,
              ),
            ],
          ),
          Text("Draft Binding: ${receipt['draft_id']} (v${receipt['draft_version']})", style: const TextStyle(fontSize: 12)),
          Text("SHA-256: ${receipt['document_hash']}", style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
          Text("Type: ${receipt['declaration_type']} • Timestamp: ${receipt['timestamp']}", style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
