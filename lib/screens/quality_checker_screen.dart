import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import 'citizen_attestation_screen.dart';
import 'result_screen.dart';

class QualityCheckerScreen extends StatefulWidget {
  final String? initialStatement;
  final String? originalStatement;
  final String? translatedText;
  final Map<String, dynamic>? firData;
  final String? draftId;
  final String? email;

  const QualityCheckerScreen({
    super.key,
    this.initialStatement,
    this.originalStatement,
    this.translatedText,
    this.firData,
    this.draftId,
    this.email,
  });

  @override
  State<QualityCheckerScreen> createState() => _QualityCheckerScreenState();
}

class _QualityCheckerScreenState extends State<QualityCheckerScreen> {
  late TextEditingController _draftCtrl;
  late TextEditingController _followUpNoteCtrl;
  Map<String, dynamic>? _report;
  Map<String, dynamic>? _savedDraftVersion;
  bool _analyzing = false;
  bool _savingVersion = false;
  bool _userApproved = false;
  String? _draftId;

  @override
  void initState() {
    super.initState();
    _draftCtrl = TextEditingController(text: widget.initialStatement ?? '');
    _followUpNoteCtrl = TextEditingController();
    _draftId = widget.draftId;
    if (_draftCtrl.text.trim().isNotEmpty) {
      _runQualityCheck();
    }
  }

  @override
  void dispose() {
    _draftCtrl.dispose();
    _followUpNoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _runQualityCheck() async {
    final text = _draftCtrl.text.trim();
    if (text.isEmpty) {
      _showSnack("Please enter or paste your complaint statement first.", isError: true);
      return;
    }
    setState(() => _analyzing = true);
    final res = await ApiService.checkComplaintQuality(
      statement: text,
      originalStatement: widget.originalStatement ?? text,
      translatedText: widget.translatedText,
    );
    if (!mounted) return;
    setState(() {
      _analyzing = false;
      if (res['status'] == 'success' && res['quality_report'] is Map) {
        _report = Map<String, dynamic>.from(res['quality_report']);
      }
    });
    if (res['status'] != 'success') {
      _showSnack(res['message'] ?? 'Quality analysis failed', isError: true);
    }
  }

  void _appendClarificationToDraft() {
    final extra = _followUpNoteCtrl.text.trim();
    if (extra.isEmpty) return;
    setState(() {
      _draftCtrl.text = "${_draftCtrl.text.trim()}\n\nAdditional Clarification: $extra";
      _followUpNoteCtrl.clear();
      _userApproved = false;
    });
    _runQualityCheck();
  }

  Future<void> _saveVersionAndProceed({required bool goToAttestation}) async {
    if (!_userApproved) {
      _showSnack("Please review and check the user-approval box before finalizing.", isError: true);
      return;
    }
    final content = _draftCtrl.text.trim();
    if (content.isEmpty) return;

    setState(() => _savingVersion = true);
    final res = await ApiService.saveDraftVersion(
      draftId: _draftId,
      content: content,
      structuredData: widget.firData,
      originalStatement: widget.originalStatement ?? content,
      qualityReport: _report,
      userApproved: true,
      changeSummary: "Reviewed and approved after AI Complaint Quality Check",
    );
    if (!mounted) return;
    setState(() => _savingVersion = false);

    if (res['status'] != 'success' || res['draft'] == null) {
      _showSnack(res['message'] ?? 'Could not save approved draft version (please ensure you are signed in).', isError: true);
      return;
    }

    final draftDoc = Map<String, dynamic>.from(res['draft']);
    _savedDraftVersion = draftDoc;
    _draftId = draftDoc['draft_id']?.toString();

    final resolvedEmail = widget.email ?? await SecurityService.getLastActiveEmail() ?? 'guest';
    if (!mounted) return;

    final summary = "${widget.firData?['crime_type'] ?? 'Complaint'} reported at ${widget.firData?['place_of_occurrence_address'] ?? 'stated incident site'} (${widget.firData?['occurrence_day_date_time'] ?? 'date/time per draft'}).";

    if (goToAttestation) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CitizenAttestationScreen(
            draftId: draftDoc['draft_id'].toString(),
            draftVersion: int.tryParse(draftDoc['version'].toString()) ?? 1,
            draftContent: content,
            structuredData: widget.firData ?? {},
            incidentSummary: summary,
            email: resolvedEmail,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            firText: content,
            firData: widget.firData ?? {},
            description: content,
            email: resolvedEmail,
            draftId: draftDoc['draft_id'].toString(),
            draftVersion: int.tryParse(draftDoc['version'].toString()) ?? 1,
          ),
        ),
      );
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? const Color(0xFFEF4444) : const Color(0xFF10B981)),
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
          "Complaint Quality Checker",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Guardrail Banner: NO Truthfulness Score
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.fact_check_outlined, color: Color(0xFF1D4ED8), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Checks structural clarity, facts vs assumptions, missing context, and contradictions ONLY. AI does NOT assign a truthfulness score or judge whether an event occurred.",
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF1E3A8A), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Citizen Complaint Draft Statement",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _draftCtrl,
                    maxLines: 6,
                    onChanged: (_) => setState(() => _userApproved = false),
                    decoration: InputDecoration(
                      hintText: "Review or edit your incident statement here. TrueFile preserves uncertainties such as 'around' or 'unknown'...",
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    onPressed: _analyzing ? null : _runQualityCheck,
                    isLoading: _analyzing,
                    text: "Run AI Quality & Completeness Check",
                    icon: Icons.manage_search_rounded,
                  ),
                ],
              ),
            ),

            if (_report != null) ...[
              const SizedBox(height: 16),
              _buildQualityReport(_report!),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityReport(Map<String, dynamic> rep) {
    final factsMap = (rep['facts_vs_assumptions'] as Map?) ?? {};
    final observedFacts = List<String>.from(factsMap['observed_facts'] ?? const []);
    final assumptions = List<String>.from(factsMap['assumptions_or_speculation'] ?? const []);
    final confirmed = List<String>.from(rep['confirmed_details'] ?? const []);
    final missing = List<String>.from(rep['missing_information'] ?? const []);
    final contradictions = List<String>.from(rep['contradictory_information'] ?? const []);
    final unclear = List<String>.from(rep['unclear_statements'] ?? const []);
    final unsupported = List<String>.from(rep['unsupported_allegations'] ?? const []);
    final transWarn = List<String>.from(rep['translation_warnings'] ?? const []);
    final followUps = List<String>.from(rep['adaptive_follow_up_questions'] ?? const []);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if ((rep['preserved_original_statement'] ?? '').toString().isNotEmpty)
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Preserved Original User Statement", style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Text(
                  rep['preserved_original_statement'].toString(),
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        _reportListCard("1. Important Details Confirmed", confirmed, const Color(0xFF10B981), Icons.check_circle_outline),
        _reportListCard("2. Observed Facts", observedFacts, const Color(0xFF0284C7), Icons.visibility_outlined),
        _reportListCard("3. Assumptions / Speculative Phrasing (Marked)", assumptions, const Color(0xFFF59E0B), Icons.psychology_outlined),
        _reportListCard("4. Missing Information (Optional to Add)", missing, const Color(0xFF6366F1), Icons.help_outline_rounded),
        _reportListCard("5. Contradictory Information", contradictions, const Color(0xFFEF4444), Icons.compare_arrows_rounded),
        _reportListCard("6. Unclear Statements", unclear, const Color(0xFFD97706), Icons.edit_note_rounded),
        _reportListCard("7. Unsupported Allegations / Accusations", unsupported, const Color(0xFFDC2626), Icons.gavel_outlined),
        if (transWarn.isNotEmpty)
          _reportListCard("8. Translation Warnings", transWarn, const Color(0xFF9333EA), Icons.translate_rounded),

        if (followUps.isNotEmpty) ...[
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Adaptive Clarifying Questions", style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 6),
                for (final q in followUps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text("• $q", style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B))),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: _followUpNoteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: "Add Clarification (or state 'Unknown')",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _appendClarificationToDraft,
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text("Append to Draft & Re-check"),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _userApproved,
                onChanged: (v) => setState(() => _userApproved = v ?? false),
                title: const Text(
                  "I have reviewed the quality check, corrected any inaccuracies, and approve finalizing this complaint draft version.",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              if (_savedDraftVersion != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    "Saved ${_savedDraftVersion!['draft_id']} (v${_savedDraftVersion!['version']}) • SHA-256: ${_savedDraftVersion!['sha256_hash'].toString().substring(0, 14)}...",
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF059669)),
                  ),
                ),
              const SizedBox(height: 8),
              PrimaryButton(
                onPressed: _savingVersion ? null : () => _saveVersionAndProceed(goToAttestation: true),
                isLoading: _savingVersion,
                text: "Approve Draft & Proceed to Citizen Attestation",
                icon: Icons.verified_user_rounded,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _savingVersion ? null : () => _saveVersionAndProceed(goToAttestation: false),
                icon: const Icon(Icons.preview_rounded),
                label: const Text("Approve & Skip Directly to Draft Export"),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reportListCard(String title, List<String> items, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (items.isEmpty)
              const Text("None flagged.", style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)))
            else
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text("• $item", style: const TextStyle(fontSize: 13, color: Color(0xFF334155))),
                ),
          ],
        ),
      ),
    );
  }
}
