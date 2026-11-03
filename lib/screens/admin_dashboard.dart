import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import 'fir_detail_screen.dart';

class AdminDashboard extends StatefulWidget {
  final String email;
  final String name;

  const AdminDashboard({
    super.key,
    required this.email,
    required this.name,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<dynamic> firs = [];
  bool isLoading = true;
  String _selectedFilter = "All";
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    loadAllFIRs();
  }

  Future<void> loadAllFIRs() async {
    try {
      var data = await ApiService.getAllFIRs();
      if (mounted) {
        setState(() {
          firs = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  List<dynamic> get _filteredFirs {
    return firs.where((f) {
      final s = (f["status"] ?? "Pending").toString().toLowerCase();
      bool matchesFilter = true;
      if (_selectedFilter == "Pending") matchesFilter = s == "pending";
      if (_selectedFilter == "Approved") matchesFilter = s == "approved" || s == "confirmed";
      if (_selectedFilter == "Rejected") matchesFilter = s == "rejected";

      if (!matchesFilter) return false;

      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final name = (f["name"] ?? "").toString().toLowerCase();
      final id = (f["fir_id"] ?? "").toString().toLowerCase();
      final crime = (f["crime_type"] ?? "").toString().toLowerCase();

      return name.contains(q) || id.contains(q) || crime.contains(q);
    }).toList();
  }

  int get _countPending => firs.where((f) => (f["status"] ?? "Pending").toString().toLowerCase() == "pending").length;
  int get _countApproved => firs.where((f) {
        final s = (f["status"] ?? "").toString().toLowerCase();
        return s == "approved" || s == "confirmed";
      }).length;
  int get _countRejected => firs.where((f) => (f["status"] ?? "").toString().toLowerCase() == "rejected").length;

  void _updateStatus(String firId, String status) async {
    setState(() => isLoading = true);
    try {
      var result = await ApiService.updateFirStatus(firId, status);
      if (mounted) {
        if (result["status"] == "success") {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("FIR #$firId marked as $status"),
              backgroundColor: status == "Approved" ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            ),
          );
          loadAllFIRs();
        } else {
          setState(() => isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Failed to update status"), backgroundColor: Color(0xFFEF4444)),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Server Error updating FIR"), backgroundColor: Color(0xFFEF4444)),
        );
      }
    }
  }

  Widget _buildStatBox(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              "$count",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0B0F19) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF0B0F19) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          "$label ($count)",
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? const Color(0xFFF5B82A) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String? status) {
    status = status ?? "Pending";
    final isRejected = status.toLowerCase() == 'rejected';
    final isApproved = status.toLowerCase() == 'approved' || status.toLowerCase() == 'confirmed';

    Color fg = const Color(0xFFD97706);
    Color bg = const Color(0xFFFEF3C7);

    if (isRejected) {
      fg = const Color(0xFFDC2626);
      bg = const Color(0xFFFEE2E2);
    } else if (isApproved) {
      fg = const Color(0xFF059669);
      bg = const Color(0xFFD1FAE5);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredFirs;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.admin_panel_settings_rounded, color: Color(0xFFF5B82A), size: 22),
            SizedBox(width: 8),
            Text(
              "Police Desk Admin",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFFF5B82A),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFFF5B82A)),
            tooltip: 'Refresh',
            onPressed: () {
              setState(() => isLoading = true);
              loadAllFIRs();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            onPressed: () async {
              await SecurityService.clearUserSession();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
              }
            },
            tooltip: "Logout",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Stats summary row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  _buildStatBox("Total", firs.length, const Color(0xFF0F172A)),
                  const SizedBox(width: 8),
                  _buildStatBox("Pending", _countPending, const Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  _buildStatBox("Approved", _countApproved, const Color(0xFF059669)),
                  const SizedBox(width: 8),
                  _buildStatBox("Rejected", _countRejected, const Color(0xFFDC2626)),
                ],
              ),
            ),

            // Search input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: "Search by ID, Name, Crime Type...",
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFF5B82A), width: 1.5),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip("All", firs.length),
                    const SizedBox(width: 8),
                    _buildFilterChip("Pending", _countPending),
                    const SizedBox(width: 8),
                    _buildFilterChip("Approved", _countApproved),
                    const SizedBox(width: 8),
                    _buildFilterChip("Rejected", _countRejected),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Records List
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFF5B82A)))
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.inbox_rounded, size: 48, color: Color(0xFF94A3B8)),
                              SizedBox(height: 12),
                              Text(
                                "No FIR cases match the criteria.",
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            var fir = filtered[index];
                            final isPending = (fir["status"] ?? "Pending").toString().toLowerCase() == "pending";

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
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
                                      MaterialPageRoute(
                                        builder: (_) => FIRDetailScreen(fir: fir, isAdmin: true),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    fir["crime_type"] ?? "Offence Details",
                                                    style: const TextStyle(
                                                      fontFamily: 'Outfit',
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0F172A),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    "Case ID: ${fir["fir_id"] ?? 'N/A'}",
                                                    style: const TextStyle(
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
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            const Icon(Icons.person_outline_rounded, size: 14, color: Color(0xFF64748B)),
                                            const SizedBox(width: 4),
                                            Text(
                                              fir["name"] ?? "Citizen",
                                              style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A), fontWeight: FontWeight.w500),
                                            ),
                                            const SizedBox(width: 12),
                                            const Icon(Icons.email_outlined, size: 14, color: Color(0xFF64748B)),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                fir["email"] ?? "",
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (isPending) ...[
                                          const SizedBox(height: 12),
                                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                          const SizedBox(height: 10),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                                  side: const BorderSide(color: Color(0xFFEF4444)),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                onPressed: () => _updateStatus(fir["fir_id"], "Rejected"),
                                                icon: const Icon(Icons.close_rounded, size: 15, color: Color(0xFFDC2626)),
                                                label: const Text(
                                                  "Reject",
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    color: Color(0xFFDC2626),
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(0xFF10B981),
                                                  foregroundColor: Colors.white,
                                                  elevation: 0,
                                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                onPressed: () => _updateStatus(fir["fir_id"], "Approved"),
                                                icon: const Icon(Icons.check_rounded, size: 15),
                                                label: const Text(
                                                  "Approve",
                                                  style: TextStyle(
                                                    fontFamily: 'Outfit',
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ],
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
