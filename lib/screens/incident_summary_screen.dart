import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import 'chatbot_screen.dart';
import 'citizen_attestation_screen.dart';

class IncidentSummaryScreen extends StatefulWidget {
  final String draftText;
  final String originalStatement;
  final Map<String, dynamic> firData;
  final Map<String, dynamic>? qualityReport;
  final Map<String, dynamic>? classification;
  final String? draftId;
  final String email;
  final String userName;
  final bool canPopToChatbot;

  const IncidentSummaryScreen({
    super.key,
    required this.draftText,
    required this.originalStatement,
    this.firData = const {},
    this.qualityReport,
    this.classification,
    this.draftId,
    required this.email,
    this.userName = 'Citizen',
    this.canPopToChatbot = false,
  });

  @override
  State<IncidentSummaryScreen> createState() => _IncidentSummaryScreenState();
}

class _IncidentSummaryScreenState extends State<IncidentSummaryScreen> {
  bool _confirming = false;

  Map<String, dynamic> get _cls {
    if (widget.classification != null && widget.classification!.isNotEmpty) {
      return widget.classification!;
    }
    final qrCls = widget.qualityReport?['classification'];
    if (qrCls is Map) {
      return Map<String, dynamic>.from(qrCls);
    }
    return {};
  }

  Future<void> _confirmAndOpenDeclaration() async {
    setState(() => _confirming = true);
    String effectiveDraftId = widget.draftId ?? "DRAFT-${DateTime.now().millisecondsSinceEpoch}";
    int draftVersion = 1;

    try {
      final res = await ApiService.saveDraftVersion(
        draftId: widget.draftId,
        content: widget.draftText,
        structuredData: widget.firData,
        originalStatement: widget.originalStatement,
        qualityReport: widget.qualityReport,
        userApproved: true,
        changeSummary: "Citizen confirmed concise incident summary prior to self-declaration",
      );
      if (res['status'] == 'success' && res['draft'] is Map) {
        effectiveDraftId = res['draft']['draft_id']?.toString() ?? effectiveDraftId;
        draftVersion = int.tryParse(res['draft']['version'].toString()) ?? 1;
      }
    } catch (_) {
      // Allow offline/local continuation if token not active; attestation screen preserves text
    }

    if (!mounted) return;
    setState(() => _confirming = false);

    final summaryText = (_cls['concise_incident_summary']?.toString().isNotEmpty == true)
        ? _cls['concise_incident_summary'].toString()
        : widget.draftText;

    // Open Checkbox Self-Declaration Screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CitizenAttestationScreen(
          draftId: effectiveDraftId,
          draftVersion: draftVersion,
          draftContent: widget.draftText,
          structuredData: widget.firData,
          incidentSummary: summaryText,
          email: widget.email,
          classification: _cls,
          qualityReport: widget.qualityReport,
        ),
      ),
    );
  }

  void _editWithAI() {
    if (widget.canPopToChatbot) {
      Navigator.pop(context, {'revise': true});
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatbotScreen(
            email: widget.email,
            userName: widget.userName,
            initialDraftToRevise: widget.draftText,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cls = _cls;
    final bool isUnnecessaryFir = cls['is_unnecessary_fir'] == true;
    final String unnecessaryWarning = cls['unnecessary_fir_warning']?.toString() ?? '';
    final String crimeBranch = cls['crime_branch']?.toString() ?? (widget.firData['crime_type']?.toString() ?? 'Police Complaint / Zero FIR');
    final String branchReason = cls['branch_reason']?.toString() ?? 'Recommended complaint authority based on your incident details.';
    final String helpline = cls['helpline']?.toString() ?? '112';
    final List portals = (cls['recommended_portals'] as List?) ?? [];
    final String summaryText = (cls['concise_incident_summary']?.toString().isNotEmpty == true)
        ? cls['concise_incident_summary'].toString()
        : widget.draftText;

    final List missing = (widget.qualityReport?['missing_information'] as List?) ?? [];
    final List contradictions = (widget.qualityReport?['contradictory_information'] as List?) ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        foregroundColor: Colors.white,
        title: const Text(
          "Review Incident Summary",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step banner explaining what happens next (Copy is gated behind Self-Declaration)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.fact_check_outlined, color: Color(0xFF1D4ED8), size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Step 1 of 2: Confirm this summary below. Complete the self-declaration checkbox next to unlock the official portal copy button.",
                        style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Prominent Warning if filing an Unnecessary FIR
              if (isUnnecessaryFir)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.report_problem_rounded, color: Color(0xFFDC2626), size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Unnecessary FIR Warning",
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        unnecessaryWarning.isNotEmpty
                            ? unnecessaryWarning
                            : "WARNING: Filing a criminal Police FIR for this issue may be unnecessary. Check the suggested alternative branch below.",
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF7F1D1D), height: 1.45, fontWeight: FontWeight.w600),
                      ),
                      if ((cls['unnecessary_fir_consequences'] as List?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        const Text("Consequences you may face if filed unnecessarily:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B))),
                        const SizedBox(height: 4),
                        for (final c in (cls['unnecessary_fir_consequences'] as List))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text("• $c", style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D), height: 1.35)),
                          ),
                      ],
                    ],
                  ),
                ),

              // Intelligent Branch Classification & Official Portal Recommendation
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Complaint Branch & Recommended Official Portal",
                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.account_balance_outlined, size: 16, color: Color(0xFF0B0F19)),
                          label: Text(crimeBranch, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          backgroundColor: const Color(0xFFFEF3C7),
                        ),
                        Chip(
                          label: Text("Helpline: $helpline", style: const TextStyle(fontSize: 11.5)),
                          backgroundColor: const Color(0xFFE0F2FE),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(branchReason, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.4)),
                    if (portals.isNotEmpty) ...[
                      const Divider(height: 20),
                      const Text(
                        "Suggested Official Government Website(s):",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 6),
                      for (final p in portals)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p['portal_name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              Text(p['official_url']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF1D4ED8))),
                              if ((p['note'] ?? '').toString().isNotEmpty)
                                Text(p['note'].toString(), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Concise Incident Summary Card
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.summarize_outlined, color: Color(0xFF0B0F19), size: 20),
                        SizedBox(width: 8),
                        Text(
                          "Concise Incident Summary",
                          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        summaryText,
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A), height: 1.5),
                      ),
                    ),
                    if (contradictions.isNotEmpty || missing.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Background Quality Notes:",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF92400E)),
                            ),
                            for (final c in contradictions)
                              Text("• Contradiction check: $c", style: const TextStyle(fontSize: 11.5, color: Color(0xFF991B1B))),
                            for (final m in missing.take(3))
                              Text("• Optional detail to clarify if known: $m", style: const TextStyle(fontSize: 11.5, color: Color(0xFF78350F))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Confirm -> Checkbox Self-Declaration
              PrimaryButton(
                onPressed: _confirming ? null : _confirmAndOpenDeclaration,
                isLoading: _confirming,
                text: "Confirm Summary is Correct (Proceed to Declaration)",
                icon: Icons.fact_check_rounded,
              ),
              const SizedBox(height: 10),

              // Reject -> Edit / Make Changes using AI
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFF0B0F19), width: 1.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _confirming ? null : _editWithAI,
                icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF0B0F19)),
                label: const Text(
                  "Not Correct? Make Changes Using AI",
                  style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFF0B0F19)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
