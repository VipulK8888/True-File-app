import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/glass_card.dart';

class ZeroFirScreen extends StatefulWidget {
  final String? email;
  final int initialTab;
  final String? linkedDraftId;
  final String? prefillReceivingStation;
  final String? prefillTransferDestination;

  const ZeroFirScreen({
    super.key,
    this.email,
    this.initialTab = 0,
    this.linkedDraftId,
    this.prefillReceivingStation,
    this.prefillTransferDestination,
  });

  @override
  State<ZeroFirScreen> createState() => _ZeroFirScreenState();
}

class _ZeroFirScreenState extends State<ZeroFirScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _guide;
  List<Map<String, dynamic>> _records = [];
  bool _loadingGuide = true;
  bool _loadingRecords = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _loadGuide();
    _loadRecords();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadGuide() async {
    final res = await ApiService.getZeroFirGuide();
    if (!mounted) return;
    setState(() {
      _loadingGuide = false;
      if (res['status'] == 'success' && res['guide'] is Map) {
        _guide = Map<String, dynamic>.from(res['guide']);
      }
    });
  }

  Future<void> _loadRecords() async {
    setState(() => _loadingRecords = true);
    final res = await ApiService.getZeroFirRecords();
    if (!mounted) return;
    setState(() {
      _loadingRecords = false;
      if (res['status'] == 'success' && res['records'] is List) {
        _records = List<Map<String, dynamic>>.from(res['records']);
      }
    });
  }

  Future<void> _openTrackerDialog({Map<String, dynamic>? existing}) async {
    final recvCtrl = TextEditingController(
      text: existing?['receiving_police_station'] ?? widget.prefillReceivingStation ?? '',
    );
    final numCtrl = TextEditingController(text: existing?['zero_fir_number'] ?? '');
    final dateCtrl = TextEditingController(text: existing?['date_of_registration'] ?? '');
    final destCtrl = TextEditingController(
      text: existing?['transfer_destination'] ?? widget.prefillTransferDestination ?? '',
    );
    final refCtrl = TextEditingController(text: existing?['transfer_reference'] ?? '');
    final ackCtrl = TextEditingController(text: existing?['acknowledgement_info'] ?? '');
    final notesCtrl = TextEditingController(text: existing?['notes'] ?? '');
    String statusVal = existing?['current_status'] ?? 'Manually Logged';
    bool saving = false;

    const statusOptions = [
      'Manually Logged',
      'Submitted at Receiving Station',
      'Zero FIR Registered',
      'Transferred to Competent Station',
      'Re-registered at Competent Station',
    ];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text(existing == null ? "Log Zero FIR Record" : "Update Zero FIR Record"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Note: Entries are tagged as Manually Entered citizen logs (no live Police CCTNS verification).",
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
                ),
                const SizedBox(height: 10),
                CustomTextField(controller: recvCtrl, labelText: "Receiving Police Station *"),
                const SizedBox(height: 8),
                CustomTextField(controller: numCtrl, labelText: "Zero FIR Number (e.g. 0/2026)"),
                const SizedBox(height: 8),
                CustomTextField(controller: dateCtrl, labelText: "Date of Registration"),
                const SizedBox(height: 8),
                CustomTextField(controller: destCtrl, labelText: "Transfer Destination Station"),
                const SizedBox(height: 8),
                CustomTextField(controller: refCtrl, labelText: "Transfer Reference / Dispatch No."),
                const SizedBox(height: 8),
                CustomTextField(controller: ackCtrl, labelText: "Acknowledgement Information"),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: statusOptions.contains(statusVal) ? statusVal : statusOptions.first,
                  decoration: const InputDecoration(
                    labelText: "Current Status",
                    border: OutlineInputBorder(),
                  ),
                  items: statusOptions.map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) {
                    if (v != null) setDState(() => statusVal = v);
                  },
                ),
                const SizedBox(height: 8),
                CustomTextField(controller: notesCtrl, labelText: "Personal Notes", maxLines: 3),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (recvCtrl.text.trim().isEmpty) return;
                      setDState(() => saving = true);
                      final payload = {
                        "linked_draft_id": widget.linkedDraftId ?? existing?['linked_draft_id'] ?? '',
                        "receiving_police_station": recvCtrl.text.trim(),
                        "zero_fir_number": numCtrl.text.trim(),
                        "date_of_registration": dateCtrl.text.trim(),
                        "transfer_destination": destCtrl.text.trim(),
                        "transfer_reference": refCtrl.text.trim(),
                        "acknowledgement_info": ackCtrl.text.trim(),
                        "current_status": statusVal,
                        "notes": notesCtrl.text.trim(),
                      };
                      final res = existing == null
                          ? await ApiService.createZeroFirRecord(payload)
                          : await ApiService.updateZeroFirRecord(existing['record_id'], payload);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res['status'] == 'success') {
                        _loadRecords();
                      } else if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(res['message'] ?? 'Save failed'), backgroundColor: Colors.red),
                        );
                      }
                    },
              child: Text(saving ? "Saving..." : "Save"),
            ),
          ],
        ),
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
        title: const Text("Zero FIR Assistant", style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFF5B82A),
          labelColor: const Color(0xFFF5B82A),
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_rounded), text: "Rights & Step Guide"),
            Tab(icon: Icon(Icons.track_changes_rounded), text: "Zero FIR Tracker"),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFFFFFBEB),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFFB45309), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "GUIDANCE ONLY: TRUEFILE does NOT independently register, approve, or transfer an official FIR.",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGuideTab(),
                _buildTrackerTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFF5B82A),
        foregroundColor: const Color(0xFF0B0F19),
        onPressed: () {
          _tabController.animateTo(1);
          _openTrackerDialog();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text("Log Zero FIR"),
      ),
    );
  }

  Widget _buildGuideTab() {
    if (_loadingGuide) {
      return const Center(child: CircularProgressIndicator());
    }
    final steps = (_guide?['workflow_steps'] as List?) ?? [];
    final sections = (_guide?['sections'] as List?) ?? [];

    return SingleChildScrollView(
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
                  "Step-by-Step Zero FIR Flow (BNSS 2023)",
                  style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < steps.length; i++) ...[
                  _workflowStepCard(steps[i]),
                  if (i < steps.length - 1)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Icon(Icons.arrow_downward_rounded, color: Color(0xFFF5B82A), size: 22),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final sec in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  title: Text(
                    sec['heading'] ?? '',
                    style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontSize: 14.5),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        sec['content'] ?? '',
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.5),
                      ),
                    ),
                    if (sec['id'] == 'official_references') ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.open_in_new, size: 15),
                            label: const Text("India Code BNSS 2023"),
                            onPressed: () => launchUrl(Uri.parse("https://www.indiacode.nic.in/handle/123456789/20099")),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.open_in_new, size: 15),
                            label: const Text("MHA Digital Police"),
                            onPressed: () => launchUrl(Uri.parse("https://digitalpolice.gov.in/")),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _workflowStepCard(dynamic step) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: const Color(0xFF0B0F19),
            child: Text(
              "${step['step']}",
              style: const TextStyle(color: Color(0xFFF5B82A), fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(step['detail'] ?? '', style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackerTab() {
    if (_loadingRecords) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _loadRecords,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: const Text(
              "All tracker logs below are Manually Entered personal notes unless replaced by an authorized government integration.",
              style: TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
            ),
          ),
          if (_records.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.note_alt_outlined, size: 42, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 8),
                  const Text("No Zero FIR logs recorded yet.", style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text(
                    "Tap 'Log Zero FIR' after approaching a receiving police station to keep transfer receipts and reference numbers organized.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else
            for (final rec in _records)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rec['receiving_police_station'] ?? 'Unknown Station',
                              style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (act) async {
                              if (act == 'edit') {
                                _openTrackerDialog(existing: rec);
                              } else if (act == 'delete') {
                                await ApiService.deleteZeroFirRecord(rec['record_id']);
                                _loadRecords();
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text("Edit Entry")),
                              PopupMenuItem(value: 'delete', child: Text("Delete Entry")),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Chip(
                            label: const Text("MANUALLY ENTERED", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                            backgroundColor: const Color(0xFFFEF3C7),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(rec['officially_verified'] == true ? "OFFICIALLY VERIFIED" : "UNVERIFIED BY POLICE API", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                            backgroundColor: const Color(0xFFF1F5F9),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(rec['current_status'] ?? 'Logged', style: const TextStyle(fontSize: 10)),
                            backgroundColor: const Color(0xFFE0F2FE),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if ((rec['zero_fir_number'] ?? '').toString().isNotEmpty)
                        Text("Zero FIR No.: ${rec['zero_fir_number']}  |  Date: ${rec['date_of_registration'] ?? 'N/A'}", style: const TextStyle(fontSize: 12.5)),
                      if ((rec['transfer_destination'] ?? '').toString().isNotEmpty)
                        Text("Transfer Destination: ${rec['transfer_destination']}", style: const TextStyle(fontSize: 12.5)),
                      if ((rec['transfer_reference'] ?? '').toString().isNotEmpty)
                        Text("Transfer Reference: ${rec['transfer_reference']}", style: const TextStyle(fontSize: 12.5)),
                      if ((rec['acknowledgement_info'] ?? '').toString().isNotEmpty)
                        Text("Acknowledgement: ${rec['acknowledgement_info']}", style: const TextStyle(fontSize: 12.5)),
                      if ((rec['notes'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text("Notes: ${rec['notes']}", style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
                        ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
