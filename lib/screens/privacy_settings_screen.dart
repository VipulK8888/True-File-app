import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../widgets/glass_card.dart';

class PrivacySettingsScreen extends StatefulWidget {
  final String email;

  const PrivacySettingsScreen({super.key, required this.email});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  Map<String, dynamic>? _policy;
  Map<String, dynamic> _consent = {
    "allow_ai_drafting": true,
    "allow_location_lookup": false,
    "allow_optional_kyc_storage": false,
    "allow_encrypted_recording_storage": false,
    "allow_model_training": false,
  };
  List<Map<String, dynamic>> _auditLogs = [];
  bool _loading = true;
  bool _savingConsent = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacyData();
  }

  Future<void> _loadPrivacyData() async {
    setState(() => _loading = true);
    final pol = await ApiService.getPrivacyPolicy();
    final con = await ApiService.getPrivacyConsent();
    final logs = await ApiService.getMyAuditLogs(limit: 25);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (pol['status'] == 'success' && pol['policy'] is Map) {
        _policy = Map<String, dynamic>.from(pol['policy']);
      }
      if (con['status'] == 'success' && con['consent'] is Map) {
        _consent = Map<String, dynamic>.from(con['consent']);
      }
      if (logs['status'] == 'success' && logs['logs'] is List) {
        _auditLogs = List<Map<String, dynamic>>.from(logs['logs']);
      }
    });
  }

  Future<void> _updateConsentKey(String key, bool value) async {
    setState(() {
      _consent[key] = value;
      _savingConsent = true;
    });
    final res = await ApiService.updatePrivacyConsent(_consent);
    if (!mounted) return;
    setState(() => _savingConsent = false);
    if (res['status'] != 'success') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Failed to update consent'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteOptionalKyc() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Optional KYC Data?"),
        content: const Text(
          "This permanently deletes stored Aadhaar and PAN files and verification flags. Complaint drafting remains completely available without KYC.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete KYC"),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final res = await ApiService.deleteOptionalKyc();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? 'Optional KYC deleted'),
        backgroundColor: res['status'] == 'success' ? const Color(0xFF10B981) : Colors.red,
      ),
    );
    _loadPrivacyData();
  }

  Future<void> _deleteAccountCompletely() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Erase Account & All Stored Data?"),
        content: const Text(
          "WARNING: This permanently removes your account, complaint drafts, AI chats, Zero FIR notes, encrypted declaration recordings, and optional KYC files. This cannot be undone.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Permanently Erase"),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final res = await ApiService.deleteMyAccountAndData();
    if (!mounted) return;
    if (res['status'] == 'success') {
      await SecurityService.clearLastActiveEmail();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/welcome', (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Deletion failed'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final retentionRules = (_policy?['retention_rules'] as List?) ?? [];
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        foregroundColor: Colors.white,
        title: const Text(
          "Privacy, Consent & Data Control",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPrivacyData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Zero-Mandatory-KYC & No-AI-Training Guarantees",
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _policy?['mandatory_kyc_policy'] ??
                                "Aadhaar and PAN verification are completely optional for complaint drafting.",
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _policy?['ai_training_policy'] ??
                                "Citizen statements and declaration recordings are NEVER used to train AI models by default.",
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF065F46), fontWeight: FontWeight.w600),
                          ),
                          if (retentionRules.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            const Text("Retention Summary:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            for (final r in retentionRules)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text("• $r", style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "Granular Privacy Consents",
                                  style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                              ),
                              if (_savingConsent)
                                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("AI Complaint Drafting Assistance", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            value: _consent['allow_ai_drafting'] == true,
                            onChanged: (v) => _updateConsentKey('allow_ai_drafting', v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Optional Location / Jurisdiction Lookup", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            value: _consent['allow_location_lookup'] == true,
                            onChanged: (v) => _updateConsentKey('allow_location_lookup', v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Optional KYC Document Storage", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            value: _consent['allow_optional_kyc_storage'] == true,
                            onChanged: (v) => _updateConsentKey('allow_optional_kyc_storage', v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Encrypted Declaration Recording Storage", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            value: _consent['allow_encrypted_recording_storage'] == true,
                            onChanged: (v) => _updateConsentKey('allow_encrypted_recording_storage', v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Share Anonymized Model Training (Opt-In)", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            subtitle: const Text("Strictly OFF by default", style: TextStyle(fontSize: 11.5)),
                            value: _consent['allow_model_training'] == true,
                            onChanged: (v) => _updateConsentKey('allow_model_training', v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "Data Deletion & Erasure Controls",
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB45309),
                              side: const BorderSide(color: Color(0xFFF59E0B)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _deleteOptionalKyc,
                            icon: const Icon(Icons.badge_outlined),
                            label: const Text("Delete Optional KYC (Aadhaar / PAN)"),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _deleteAccountCompletely,
                            icon: const Icon(Icons.delete_forever_rounded),
                            label: const Text("Erase Account & All Drafts / Recordings"),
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
                            "Personal Security Audit Trail",
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          if (_auditLogs.isEmpty)
                            const Text("No security audit events logged yet.", style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)))
                          else
                            for (final log in _auditLogs.take(12))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  "• ${log['action']} (${log['resource_type']}) — ${log['created_at'] ?? ''}",
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
