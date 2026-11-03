import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'fir_detail_screen.dart';
import '../utils/localization.dart';

class HistoryScreen extends StatefulWidget {
  final String email;

  const HistoryScreen({super.key, required this.email});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List firList = [];
  bool loading = true;
  String _selectedFilter = "All";

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  void loadHistory() async {
    try {
      var data = await ApiService.getMyFIRs(widget.email);
      if (mounted) {
        setState(() {
          firList = data;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  List get _filteredList {
    if (_selectedFilter == "All") return firList;
    return firList.where((f) {
      final s = (f["status"] ?? "Pending").toString().toLowerCase();
      if (_selectedFilter == "Pending") return s == "pending";
      if (_selectedFilter == "Approved") return s == "approved" || s == "confirmed";
      if (_selectedFilter == "Rejected") return s == "rejected";
      return true;
    }).toList();
  }

  Widget _buildStatusChip(String? status) {
    status = status ?? "Pending";
    final isRejected = status.toLowerCase() == 'rejected';
    final isApproved = status.toLowerCase() == 'approved' || status.toLowerCase() == 'confirmed';

    Color fg = const Color(0xFFD97706);
    Color bg = const Color(0xFFFEF3C7);
    IconData icon = Icons.access_time_rounded;

    if (isRejected) {
      fg = const Color(0xFFDC2626);
      bg = const Color(0xFFFEE2E2);
      icon = Icons.cancel_outlined;
    } else if (isApproved) {
      fg = const Color(0xFF059669);
      bg = const Color(0xFFD1FAE5);
      icon = Icons.check_circle_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0B0F19) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF0B0F19) : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? const Color(0xFFF5B82A) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayList = _filteredList;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: Text(
          "history_title".tr,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
            color: Color(0xFFF5B82A),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFFF5B82A)),
            tooltip: 'Refresh',
            onPressed: () {
              setState(() => loading = true);
              loadHistory();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip("All"),
                    const SizedBox(width: 8),
                    _buildFilterChip("Pending"),
                    const SizedBox(width: 8),
                    _buildFilterChip("Approved"),
                    const SizedBox(width: 8),
                    _buildFilterChip("Rejected"),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Content List
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFF5B82A)))
                  : displayList.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.folder_open_rounded, size: 48, color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "No FIR records found in '$_selectedFilter'",
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Complaints filed via AI or Manual drafting will appear here.",
                                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: displayList.length,
                          itemBuilder: (context, index) {
                            var fir = displayList[index];
                            final isRejected = (fir["status"] ?? "").toString().toLowerCase() == 'rejected';

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isRejected
                                      ? const Color(0xFFFCA5A5).withValues(alpha: 0.6)
                                      : const Color(0xFFE2E8F0),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => FIRDetailScreen(fir: fir)),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0B0F19),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.gavel_rounded,
                                                color: Color(0xFFF5B82A),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    fir["crime_type"] ?? "Incident Report",
                                                    style: const TextStyle(
                                                      fontFamily: 'Outfit',
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F172A),
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    "Case ID: ${fir["fir_id"] ?? 'N/A'}",
                                                    style: const TextStyle(
                                                      fontFamily: 'Outfit',
                                                      fontSize: 12,
                                                      color: Color(0xFF64748B),
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _buildStatusChip(fir["status"]),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.calendar_today_outlined, size: 13, color: Color(0xFF94A3B8)),
                                                const SizedBox(width: 5),
                                                Text(
                                                  fir["date"] ?? 'N/A',
                                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                                ),
                                              ],
                                            ),
                                            Row(
                                              children: const [
                                                Text(
                                                  "View Details",
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                                SizedBox(width: 4),
                                                Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF0F172A)),
                                              ],
                                            ),
                                          ],
                                        ),
                                        if (isRejected) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF2F2),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: const Color(0xFFFCA5A5)),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.info_outline_rounded, color: Color(0xFFDC2626), size: 15),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    "rejected_notice".tr,
                                                    style: const TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
