import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';

class LegalAwarenessScreen extends StatefulWidget {
  const LegalAwarenessScreen({super.key});

  @override
  State<LegalAwarenessScreen> createState() => _LegalAwarenessScreenState();
}

class _LegalAwarenessScreenState extends State<LegalAwarenessScreen> {
  final _questionCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _provisions = [];
  bool _loading = true;
  bool _asking = false;
  Map<String, dynamic>? _qaResult;
  String? _selectedAct;

  @override
  void initState() {
    super.initState();
    _loadProvisions();
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProvisions() async {
    setState(() => _loading = true);
    final res = await ApiService.getLegalAwareness(
      act: _selectedAct,
      query: _searchCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['status'] == 'success' && res['provisions'] is List) {
        _provisions = List<Map<String, dynamic>>.from(res['provisions']);
      }
    });
  }

  Future<void> _askQuestion() async {
    final q = _questionCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => _asking = true);
    final res = await ApiService.askLegalAwareness(q);
    if (!mounted) return;
    setState(() {
      _asking = false;
      if (res['status'] == 'success') {
        _qaResult = res;
      }
    });
    if (res['status'] != 'success') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Unable to query legal assistant'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        foregroundColor: Colors.white,
        title: const Text(
          "Legal Awareness (BNSS / BNS)",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Safeguard card: Honest mistake vs false information
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Citizen Safeguard Notice",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFF065F46)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Grounded in verified BNSS 2023 & BNS 2023 statutory text only. An honest mistake, uncertain recollection, or lack of immediate evidence does NOT automatically mean a complaint is false.",
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF065F46), height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Grounded Q&A Card
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Ask Verified Legal Question (Cited Only)",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _questionCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: "e.g., What if police refuse Zero FIR? Difference between complaint and FIR? Can e-FIR be filed online?",
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B0F19),
                      foregroundColor: const Color(0xFFF5B82A),
                    ),
                    onPressed: _asking ? null : _askQuestion,
                    icon: _asking
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5B82A)))
                        : const Icon(Icons.gavel_rounded, size: 18),
                    label: Text(_asking ? "Searching Verified Statutes..." : "Get Grounded Answer"),
                  ),
                  if (_qaResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _qaResult!['answer']?.toString() ?? '',
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B), height: 1.5),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: ((_qaResult!['citations'] as List?) ?? []).map((c) {
                              return ActionChip(
                                avatar: const Icon(Icons.link, size: 14),
                                label: Text("${c['section']}", style: const TextStyle(fontSize: 11)),
                                onPressed: () => launchUrl(Uri.parse(c['source_url'] ?? 'https://www.indiacode.nic.in/')),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Filter & Search Verified Provisions
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _loadProvisions(),
                    decoration: InputDecoration(
                      hintText: "Filter sections (173, 174, 217, e-FIR...)",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String?>(
                  icon: const Icon(Icons.filter_list_rounded),
                  onSelected: (v) {
                    setState(() => _selectedAct = v);
                    _loadProvisions();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: null, child: Text("All Laws")),
                    PopupMenuItem(value: "BNSS", child: Text("BNSS 2023")),
                    PopupMenuItem(value: "BNS", child: Text("BNS 2023")),
                    PopupMenuItem(value: "Concept", child: Text("Core Concepts")),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else
              for (final p in _provisions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      title: Text(
                        "${p['section']}: ${p['title']}",
                        style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        p['act'] ?? '',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFFB45309)),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(p['simple_explanation'] ?? '', style: const TextStyle(fontSize: 13.5, height: 1.45)),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Summary: ${p['approved_summary'] ?? ''}",
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                          ),
                        ),
                        if ((p['applicable_conditions'] as List?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          const Align(alignment: Alignment.centerLeft, child: Text("Conditions:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5))),
                          for (final cond in (p['applicable_conditions'] as List))
                            Align(alignment: Alignment.centerLeft, child: Text("• $cond", style: const TextStyle(fontSize: 12.5))),
                        ],
                        if ((p['exceptions'] as List?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          const Align(alignment: Alignment.centerLeft, child: Text("Exceptions / Safeguards:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF065F46)))),
                          for (final ex in (p['exceptions'] as List))
                            Align(alignment: Alignment.centerLeft, child: Text("• $ex", style: const TextStyle(fontSize: 12.5))),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Verified: ${p['last_verified_date'] ?? 'N/A'}",
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                            TextButton.icon(
                              onPressed: () => launchUrl(Uri.parse(p['source_url'] ?? 'https://www.indiacode.nic.in/')),
                              icon: const Icon(Icons.open_in_new, size: 15),
                              label: const Text("Official India Code"),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
