import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';

class PortalFinderScreen extends StatefulWidget {
  final String? initialState;

  const PortalFinderScreen({super.key, this.initialState});

  @override
  State<PortalFinderScreen> createState() => _PortalFinderScreenState();
}

class _PortalFinderScreenState extends State<PortalFinderScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _portals = [];
  bool _loading = true;
  String? _selectedCategory;
  String? _notice;
  String? _checkingPortalId;

  @override
  void initState() {
    super.initState();
    if (widget.initialState != null && widget.initialState!.isNotEmpty) {
      _searchCtrl.text = widget.initialState!;
    }
    _fetchPortals();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchPortals() async {
    setState(() => _loading = true);
    final res = await ApiService.getOfficialPortals(
      category: _selectedCategory,
      query: _searchCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['status'] == 'success' && res['portals'] is List) {
        _portals = List<Map<String, dynamic>>.from(res['portals']);
        _notice = res['important_notice']?.toString();
      }
    });
  }

  Future<void> _checkHealth(String portalId) async {
    setState(() => _checkingPortalId = portalId);
    final res = await ApiService.checkPortalHealth(portalId);
    if (!mounted) return;
    setState(() => _checkingPortalId = null);

    if (res['status'] == 'success') {
      final ok = res['is_accessible'] == true;
      final note = res['note']?.toString() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? "Portal reachable ($note)" : "Portal reachability notice: $note"),
          backgroundColor: ok ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
        ),
      );
      _fetchPortals();
    }
  }

  Future<void> _openPortalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Open in browser: $url")),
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
          "Official Police Portals",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: const Color(0xFFFEF3C7),
            child: Text(
              _notice ??
                  "Online portal complaints, e-Lost reports, and petitions do NOT automatically constitute an officially registered FIR under Section 173 BNSS. Service availability varies by State/UT.",
              style: const TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _fetchPortals(),
                  decoration: InputDecoration(
                    hintText: "Search State, UT, National Portal, or Cyber Crime...",
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send_rounded),
                      onPressed: _fetchPortals,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _catChip("All", null),
                      const SizedBox(width: 6),
                      _catChip("State Police Citizen Portal", "State Police Citizen Portal"),
                      const SizedBox(width: 6),
                      _catChip("National Portal", "National Police Citizen Portal"),
                      const SizedBox(width: 6),
                      _catChip("Cyber Crime", "National Cyber Crime Reporting Portal"),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _portals.isEmpty
                    ? const Center(child: Text("No matching portals found."))
                    : RefreshIndicator(
                        onRefresh: _fetchPortals,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _portals.length,
                          itemBuilder: (_, idx) => _buildPortalCard(_portals[idx]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _catChip(String label, String? catValue) {
    final selected = _selectedCategory == catValue;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) {
        setState(() => _selectedCategory = catValue);
        _fetchPortals();
      },
    );
  }

  Widget _buildPortalCard(Map<String, dynamic> p) {
    final services = List<String>.from(p['supported_services'] ?? const []);
    final bool isChecking = _checkingPortalId == p['portal_id'];
    final bool? accessible = p['is_accessible'] as bool?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p['state'] ?? '',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFB45309)),
                      ),
                      Text(
                        p['portal_name'] ?? '',
                        style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15.5, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    p['verified_status'] == 'verified' ? "Verified" : "Reference",
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF065F46)),
                  ),
                  backgroundColor: const Color(0xFFD1FAE5),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              p['official_url'] ?? '',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF1D4ED8), decoration: TextDecoration.underline),
            ),
            if (services.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: services
                    .map((s) => Chip(
                          label: Text(s, style: const TextStyle(fontSize: 10.5)),
                          backgroundColor: const Color(0xFFF1F5F9),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
            if ((p['note'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(p['note'], style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
            ],
            const SizedBox(height: 8),
            Text(
              "Last Verified: ${p['last_verified_date'] ?? 'N/A'}  •  Source: ${p['source_reference'] ?? 'MHA Digital Police'}",
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            if (accessible != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  "Live Status: ${accessible ? 'Reachable' : 'Restricted/Timeout'} (${p['accessibility_note'] ?? ''})",
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accessible ? const Color(0xFF059669) : const Color(0xFFD97706)),
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B0F19),
                      foregroundColor: const Color(0xFFF5B82A),
                    ),
                    onPressed: () => _openPortalUrl(p['official_url'] ?? ''),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text("Open Official Site"),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: isChecking ? null : () => _checkHealth(p['portal_id']),
                  child: isChecking
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text("Verify Live"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
