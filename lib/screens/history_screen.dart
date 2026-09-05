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

  void loadHistory() async {
    try {
      var data = await ApiService.getMyFIRs(widget.email);
      if(mounted){
        setState(() {
          firList = data;
          loading = false;
        });
      }
    } catch(e) {
      if(mounted){
        setState(() => loading = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Widget _buildStatusChip(String? status) {
    status = status ?? "Pending";
    bool isRejected = status == 'Rejected';
    bool isApproved = status == 'Approved' || status == 'Confirmed';
    
    Color chipColor = Colors.orange;
    if (isRejected) chipColor = Colors.red;
    if (isApproved) chipColor = Colors.green;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: chipColor.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: chipColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("history_title".tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : firList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history_toggle_off, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text("No FIRs found.", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: firList.length,
                  itemBuilder: (context, index) {
                    var fir = firList[index];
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
                              MaterialPageRoute(builder: (_) => FIRDetailScreen(fir: fir)),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Icon
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.gavel_rounded, color: Theme.of(context).colorScheme.primary),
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
                                              fir["crime_type"] ?? "unknown".tr,
                                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          _buildStatusChip(fir["status"]),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        "${"id_label".tr}${fir["fir_id"] ?? 'N/A'}",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "${"date_label".tr}${fir["date"] ?? 'N/A'}",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                                      ),
                                      if (fir["status"] == "Rejected") ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withOpacity(0.05),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.red.withOpacity(0.3)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.error_outline, color: Colors.red, size: 16),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  "rejected_notice".tr,
                                                  style: TextStyle(color: Colors.red[800], fontSize: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      ]
                                    ],
                                  ),
                                ),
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
}
