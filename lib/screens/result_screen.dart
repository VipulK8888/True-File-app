import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import 'citizen_attestation_screen.dart';
import 'jurisdiction_assistant_screen.dart';
import 'pdf_viewer_screen.dart';

class ResultScreen extends StatefulWidget {
  final String firText;
  final Map<String, dynamic> firData;
  final String description;
  final String email;
  final String? draftId;
  final int draftVersion;
  final String? declarationReference;
  final Map<String, dynamic>? classification;
  final Map<String, dynamic>? qualityReport;

  const ResultScreen({
    super.key,
    required this.firText,
    this.firData = const {},
    required this.description,
    required this.email,
    this.draftId,
    this.draftVersion = 1,
    this.declarationReference,
    this.classification,
    this.qualityReport,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const String _mandatoryDisclaimer =
      "CITIZEN-PREPARED COMPLAINT DRAFT – NOT AN OFFICIALLY REGISTERED FIR.";

  String firId = "";
  bool isConfirming = false;
  bool isExporting = false;
  PlatformFile? _evidenceFile;

  String? _declarationReference;
  Map<String, dynamic>? _jurisdictionInfo;
  Map<String, dynamic>? _classification;

  // Export options
  String _exportLang = 'en';
  String _exportVariant = 'detailed';
  bool _includeDeclaration = true;
  bool _includeEvidenceIndex = true;

  bool get _isAttested =>
      _declarationReference != null && _declarationReference!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _declarationReference = widget.declarationReference;
    _classification = widget.classification;
    if (_classification == null && widget.description.trim().isNotEmpty) {
      _loadBackgroundClassification();
    }
  }

  @override
  void didUpdateWidget(covariant ResultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.declarationReference != oldWidget.declarationReference) {
      _declarationReference = widget.declarationReference;
    }
    if (widget.classification != oldWidget.classification && widget.classification != null) {
      _classification = widget.classification;
    }
  }

  Future<void> _loadBackgroundClassification() async {
    try {
      final res = await ApiService.checkComplaintQuality(
        statement: widget.description,
        originalStatement: widget.description,
        structuredData: widget.firData,
      );
      if (!mounted) return;
      if (res['classification'] is Map) {
        setState(() {
          _classification = Map<String, dynamic>.from(res['classification']);
        });
      }
    } catch (_) {}
  }

  Future<void> _pickEvidence() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      withData: true,
    );
    if (result != null) {
      setState(() => _evidenceFile = result.files.first);
    }
  }

  Future<void> _attachJurisdiction() async {
    final d = widget.firData;
    final selected = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => JurisdictionAssistantScreen(
          email: widget.email,
          initialIncidentAddress: (d["place_of_occurrence_address"] ?? d["place"] ?? "").toString(),
          initialIncidentDateTime: (d["occurrence_day_date_time"] ?? "").toString(),
          returnSelectionOnConfirm: true,
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _jurisdictionInfo = selected);
    }
  }

  Future<void> _openAttestation() async {
    final summary =
        "${widget.firData['crime_type'] ?? 'Complaint'} at ${widget.firData['place_of_occurrence_address'] ?? 'stated site'}";
    final receipt = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => CitizenAttestationScreen(
          draftId: widget.draftId,
          draftVersion: widget.draftVersion,
          draftContent: widget.description,
          structuredData: widget.firData,
          incidentSummary: summary,
          email: widget.email,
          popWithReceipt: true,
          classification: _classification,
          qualityReport: widget.qualityReport,
        ),
      ),
    );
    if (receipt != null && receipt['declaration_reference'] != null && mounted) {
      setState(() {
        _declarationReference = receipt['declaration_reference']?.toString();
      });
    }
  }

  Future<void> _copyForOfficialPortal() async {
    if (!_isAttested) return;
    setState(() => isExporting = true);
    String portalText = _classification?['official_portal_copy_text']?.toString() ?? '';
    try {
      final res = await ApiService.exportComplaintPortalFormat(
        firData: widget.firData,
        description: widget.description,
        draftId: widget.draftId ?? (firId.isNotEmpty ? firId : null),
        declarationReference: _declarationReference,
        email: widget.email,
      );
      if (res['status'] == 'success' && res['content'] != null) {
        portalText = res['content'].toString();
      }
    } catch (_) {}

    if (portalText.trim().isEmpty) {
      portalText = widget.description;
    }

    if (!mounted) return;
    setState(() => isExporting = false);
    await Clipboard.setData(ClipboardData(text: portalText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Official-portal complaint format copied! Paste it directly on the suggested government portal."),
        backgroundColor: Color(0xFF10B981),
      ),
    );
  }

  List<Map<String, dynamic>> _buildEvidenceIndex() {
    if (_evidenceFile == null) return const [];
    return [
      {
        "title": _evidenceFile!.name,
        "type": _evidenceFile!.extension ?? "attachment",
        "notes": "Citizen-attached file (${_evidenceFile!.size} bytes)",
      }
    ];
  }

  String? _recommendedStationText() {
    final rec = _jurisdictionInfo?['recommended_competent_station'];
    if (rec is Map) {
      return "${rec['police_station'] ?? ''} (${rec['city_town'] ?? ''})";
    }
    return null;
  }

  String? _intendedReportingText() {
    final markers = _jurisdictionInfo?['map_markers'];
    if (markers is Map && markers['reporting_station'] is Map) {
      return markers['reporting_station']['label']?.toString();
    }
    return null;
  }

  Future<void> _exportAsText({bool copyOnly = false}) async {
    setState(() => isExporting = true);
    final res = await ApiService.exportComplaintText(
      firData: widget.firData,
      description: widget.description,
      language: _exportLang,
      variant: _exportVariant,
      includeDeclaration: _includeDeclaration,
      includeEvidenceIndex: _includeEvidenceIndex,
      draftId: widget.draftId ?? (firId.isNotEmpty ? firId : null),
      declarationReference: _declarationReference,
      intendedReportingStation: _intendedReportingText(),
      recommendedStation: _recommendedStationText(),
      evidenceIndex: _buildEvidenceIndex(),
      email: widget.email,
    );
    if (!mounted) return;
    setState(() => isExporting = false);

    if (res['status'] == 'success' && res['content'] != null) {
      final content = res['content'].toString();
      await Clipboard.setData(ClipboardData(text: content));
      if (!mounted) return;
      if (copyOnly) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Citizen Complaint Draft copied to clipboard with non-FIR disclaimer."),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Exported Plain Text Draft"),
            content: SingleChildScrollView(
              child: SelectableText(content, style: const TextStyle(fontSize: 12.5, height: 1.4)),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: content));
                  Navigator.pop(ctx);
                },
                child: const Text("Copy & Close"),
              ),
            ],
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Export failed'), backgroundColor: const Color(0xFFEF4444)),
      );
    }
  }

  Future<void> _exportAsPdf() async {
    setState(() => isExporting = true);
    final bytes = await ApiService.exportComplaintPdfBytes(
      firData: widget.firData,
      description: widget.description,
      language: _exportLang,
      variant: _exportVariant,
      includeDeclaration: _includeDeclaration,
      includeEvidenceIndex: _includeEvidenceIndex,
      draftId: widget.draftId ?? (firId.isNotEmpty ? firId : null),
      declarationReference: _declarationReference,
      intendedReportingStation: _intendedReportingText(),
      recommendedStation: _recommendedStationText(),
      evidenceIndex: _buildEvidenceIndex(),
      email: widget.email,
    );
    if (!mounted) return;
    setState(() => isExporting = false);

    if (bytes == null || bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PDF generation failed."), backgroundColor: Color(0xFFEF4444)),
      );
      return;
    }

    final dir = await getApplicationDocumentsDirectory();
    final fname = "TrueFile_CitizenDraft_${_exportVariant}_$_exportLang.pdf";
    final file = File("${dir.path}/$fname");
    await file.writeAsBytes(bytes, flush: true);

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PDFViewerScreen(
          fileName: fname,
          localFilePath: file.path,
        ),
      ),
    );
  }

  void confirmFIR() async {
    setState(() => isConfirming = true);

    try {
      final response = await ApiService.confirmFIR(
        widget.firData,
        widget.description,
        widget.email,
        evidenceFile: _evidenceFile,
        draftId: widget.draftId,
        draftVersion: widget.draftVersion,
        declarationReference: _declarationReference,
        jurisdictionInfo: _jurisdictionInfo,
      );

      if (!mounted) return;
      setState(() => isConfirming = false);

      if (response["status"] == "success") {
        setState(() {
          firId = response["fir_id"]?.toString() ?? "";
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Citizen Complaint Draft saved cleanly (Ref: $firId). Take this draft to a police station or official portal for registration."),
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response["message"] ?? "Failed to save draft. Please check inputs."),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isConfirming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Server Error: $e"), backgroundColor: const Color(0xFFEF4444)),
      );
    }
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 14.0, bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0F172A)),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : "—",
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.firData;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: const Text(
          "Citizen Complaint Draft",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFFF5B82A)),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isAttested)
            IconButton(
              tooltip: "Copy for Official Website",
              icon: const Icon(Icons.copy_rounded, color: Colors.white),
              onPressed: isExporting ? null : _copyForOfficialPortal,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Mandatory Citizen-Draft Disclaimer Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: const Color(0xFFFEE2E2),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _mandatoryDisclaimer,
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF991B1B), fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),

            // Document Scroll View
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Background Classification, Recommended Official Portal & Gated Copy Panel
                    if (_classification?['is_unnecessary_fir'] == true)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEF4444)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _classification?['unnecessary_fir_warning']?.toString() ??
                                  "WARNING: Filing an FIR for this matter may be unnecessary.",
                              style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), fontWeight: FontWeight.w700),
                            ),
                            if ((_classification?['unnecessary_fir_consequences'] as List?)?.isNotEmpty == true) ...[
                              const SizedBox(height: 6),
                              for (final c in (_classification!['unnecessary_fir_consequences'] as List))
                                Text("• $c", style: const TextStyle(fontSize: 11.5, color: Color(0xFF7F1D1D), height: 1.35)),
                            ],
                          ],
                        ),
                      ),

                    if (_classification != null)
                      GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Branch: ${_classification!['crime_branch'] ?? 'Police Complaint'}",
                              style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0B0F19)),
                            ),
                            const SizedBox(height: 4),
                            if ((_classification!['recommended_portals'] as List?)?.isNotEmpty == true) ...[
                              Text(
                                "Suggested Official Portal: ${(_classification!['recommended_portals'] as List).first['portal_name']} (${(_classification!['recommended_portals'] as List).first['official_url']})",
                                style: const TextStyle(fontSize: 12, color: Color(0xFF1D4ED8), fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (_isAttested) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF10B981),
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: isExporting ? null : _copyForOfficialPortal,
                                      icon: const Icon(Icons.copy_rounded, size: 17),
                                      label: const Text("Copy Official Format"),
                                    ),
                                  ),
                                  if ((_classification!['recommended_portals'] as List?)?.isNotEmpty == true) ...[
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          final url = (_classification!['recommended_portals'] as List).first['official_url']?.toString() ?? 'https://digitalpolice.gov.in/';
                                          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                                        },
                                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                        label: const Text("Open Portal"),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFFDE68A)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      "Copy Button Locked: Complete your Checkbox Self-Declaration to unlock the official-website copy button.",
                                      style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 8),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF0B0F19),
                                        foregroundColor: const Color(0xFFF5B82A),
                                      ),
                                      onPressed: _openAttestation,
                                      icon: const Icon(Icons.verified_user_rounded, size: 18),
                                      label: const Text("Complete Self-Declaration Now"),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Jurisdiction & Declaration Status Chips (Quality Check ran in background)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.map_outlined, size: 16),
                          label: Text(_jurisdictionInfo == null ? "Check Jurisdiction" : "Jurisdiction Attached"),
                          backgroundColor: _jurisdictionInfo != null ? const Color(0xFFDCFCE7) : null,
                          onPressed: _attachJurisdiction,
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.verified_user_outlined, size: 16),
                          label: Text(_declarationReference == null ? "Self-Declaration" : "Attested: $_declarationReference"),
                          backgroundColor: _declarationReference != null ? const Color(0xFFDCFCE7) : null,
                          onPressed: _openAttestation,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Non-Official Citizen Draft Card (NO police emblems/seals)
                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  "CITIZEN-PREPARED WRITTEN COMPLAINT DRAFT",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0B0F19),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  "Prepared via TrueFile Assistant for submission to Police / Official Portal",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                                if (widget.draftId != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      "Draft ID: ${widget.draftId} (v${widget.draftVersion})",
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Color(0xFFE2E8F0)),

                          _buildSectionHeader("1. Incident Reference & Preliminary Info", Icons.event_note_rounded),
                          _buildFieldRow("Date Prepared:", d["date"]?.toString() ?? "N/A"),
                          _buildFieldRow("Suggested Provisions:", d["acts_and_sections"]?.toString() ?? "Subject to police officer verification"),
                          _buildFieldRow("Occurrence Time:", d["occurrence_day_date_time"]?.toString() ?? "Not specified"),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          _buildSectionHeader("2. Place of Occurrence & Jurisdiction", Icons.location_on_outlined),
                          _buildFieldRow("Direction/Distance:", d["place_of_occurrence_direction_distance"]?.toString() ?? "Not specified"),
                          _buildFieldRow("Incident Address:", (d["place_of_occurrence_address"] ?? d["place"] ?? "Not specified").toString()),
                          if (_recommendedStationText() != null)
                            _buildFieldRow("Likely Competent PS:", _recommendedStationText()!),
                          if (_intendedReportingText() != null)
                            _buildFieldRow("Intended Reporting PS:", _intendedReportingText()!),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          _buildSectionHeader("3. Complainant Information", Icons.person_outline_rounded),
                          _buildFieldRow("Name:", (d["complainant_name"] ?? d["name"] ?? "Citizen").toString()),
                          _buildFieldRow("Parent / Spouse:", (d["complainant_father_husband_name"] ?? "Not Specified").toString()),
                          _buildFieldRow("DOB / Year:", (d["complainant_dob_year"] ?? d["age"] ?? "Not Specified").toString()),
                          _buildFieldRow("Address:", (d["complainant_address"] ?? d["address"] ?? "Not Specified").toString()),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          _buildSectionHeader("4. Suspect & Property Details", Icons.shield_outlined),
                          _buildFieldRow("Suspect(s):", (d["suspect_details"] ?? d["respondent"] ?? "Unknown").toString()),
                          _buildFieldRow("Reporting Delay:", (d["reasons_for_delay"] ?? "None stated").toString()),
                          _buildFieldRow("Stolen Property:", (d["stolen_properties"] ?? "None").toString()),
                          _buildFieldRow("Estimated Loss:", (d["total_value_stolen"] ?? "N/A").toString()),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          _buildSectionHeader("5. Citizen Account of Facts", Icons.notes_rounded),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              (d["fir_contents"] ?? d["description"] ?? widget.firText).toString(),
                              style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF0F172A)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "Signature of Citizen / Complainant: ________________________",
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Evidence Attachment Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _evidenceFile != null ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _evidenceFile != null ? Icons.attach_file_rounded : Icons.add_photo_alternate_outlined,
                            color: _evidenceFile != null ? const Color(0xFF059669) : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _evidenceFile != null
                                  ? _evidenceFile!.name
                                  : "Optional: Attach supporting photo, document, audio, or video",
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _evidenceFile != null ? const Color(0xFF059669) : const Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_evidenceFile != null)
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Color(0xFFEF4444)),
                              onPressed: () => setState(() => _evidenceFile = null),
                            )
                          else
                            ElevatedButton(
                              onPressed: _pickEvidence,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0B0F19),
                                foregroundColor: const Color(0xFFF5B82A),
                              ),
                              child: const Text("Attach"),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Multi-Format Export Controls (Phase H)
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Export Complaint Draft (PDF / Text)",
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _exportLang,
                                  decoration: const InputDecoration(labelText: "Language", border: OutlineInputBorder(), isDense: true),
                                  items: const [
                                    DropdownMenuItem(value: 'en', child: Text("English")),
                                    DropdownMenuItem(value: 'hi', child: Text("Hindi (हिन्दी)")),
                                    DropdownMenuItem(value: 'mr', child: Text("Marathi (मराठी)")),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => _exportLang = v);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _exportVariant,
                                  decoration: const InputDecoration(labelText: "Format Variant", border: OutlineInputBorder(), isDense: true),
                                  items: const [
                                    DropdownMenuItem(value: 'detailed', child: Text("Detailed")),
                                    DropdownMenuItem(value: 'concise', child: Text("Concise Summary")),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => _exportVariant = v);
                                  },
                                ),
                              ),
                            ],
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            value: _includeDeclaration,
                            onChanged: (v) => setState(() => _includeDeclaration = v ?? true),
                            title: const Text("Include Citizen Declaration Reference & Hash", style: TextStyle(fontSize: 12.5)),
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            value: _includeEvidenceIndex,
                            onChanged: (v) => setState(() => _includeEvidenceIndex = v ?? true),
                            title: const Text("Include Evidence Attachment Index", style: TextStyle(fontSize: 12.5)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (_isAttested) ...[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: isExporting ? null : () => _exportAsText(copyOnly: false),
                                    icon: const Icon(Icons.text_snippet_outlined, size: 18),
                                    label: const Text("View / Copy Text"),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0B0F19),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: isExporting ? null : _exportAsPdf,
                                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                                  label: Text(isExporting ? "Working..." : "Export PDF"),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: isConfirming ? null : () => Navigator.pop(context),
                      child: const Text("Edit Details", style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      onPressed: isConfirming ? null : confirmFIR,
                      text: "Save Citizen Draft",
                      icon: Icons.save_alt_rounded,
                      isLoading: isConfirming,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
