import 'package:flutter/material.dart';
import '../services/api_service.dart';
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

  @override
  void initState() {
    super.initState();
    loadAllFIRs();
  }

  Future<void> loadAllFIRs() async {
    try {
      var data = await ApiService.getAllFIRs();
      if(mounted) {
        setState(() {
          firs = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if(mounted){
        setState(() => isLoading = false);
      }
    }
  }

  Widget _buildStatusChip(String? status) {
    status = status ?? "Pending";
    bool isRejected = status == 'Rejected';
    bool isApproved = status == 'Approved' || status == 'Confirmed';
    
    Color chipColor = Colors.orange;
    if (isRejected) chipColor = Colors.red;
    if (isApproved) chipColor = Colors.green;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: chipColor.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: chipColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
                Navigator.pushReplacementNamed(context, "/login");
            },
            tooltip: "Logout",
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : firs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text("No FIR records found.", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: firs.length,
                  itemBuilder: (context, index) {
                    var fir = firs[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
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
                              MaterialPageRoute(builder: (_) => FIRDetailScreen(fir: fir, isAdmin: true)),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Icon
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(Icons.admin_panel_settings, color: Colors.amber[900]),
                                    ),
                                    const SizedBox(width: 16),
                                    // Content
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  fir["crime_type"] ?? "Unknown",
                                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              _buildStatusChip(fir["status"]),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Icon(Icons.person, size: 14, color: Colors.grey[600]),
                                              const SizedBox(width: 4),
                                              Text("${fir["name"]} • ID: ${fir["fir_id"] ?? 'N/A'}", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(Icons.email, size: 14, color: Colors.grey[600]),
                                              const SizedBox(width: 4),
                                              Text("${fir["email"]}", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                // Approval Actions
                                if ((fir["status"] ?? "Pending") == "Pending") ...[
                                  const SizedBox(height: 16),
                                  const Divider(),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _updateStatus(fir["fir_id"], "Rejected"),
                                        icon: const Icon(Icons.close, color: Colors.red),
                                        label: const Text("Reject", style: TextStyle(color: Colors.red)),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => _updateStatus(fir["fir_id"], "Approved"),
                                        icon: const Icon(Icons.check),
                                        label: const Text("Approve"),
                                      ),
                                    ],
                                  )
                                ]
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  void _updateStatus(String firId, String status) async {
    setState(() => isLoading = true);
    try {
      var result = await ApiService.updateFirStatus(firId, status);
      if (mounted) {
        if (result["status"] == "success") {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("FIR $status successfully")));
          loadAllFIRs();
        } else {
           setState(() => isLoading = false);
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update FIR")));
        }
      }
    } catch(e) {
      if (mounted) {
         setState(() => isLoading = false);
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Server Error")));
      }
    }
  }
}
