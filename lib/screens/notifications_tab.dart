import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'fir_detail_screen.dart';

class NotificationsTab extends StatefulWidget {
  final String email;

  const NotificationsTab({super.key, required this.email});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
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

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (firList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text("No notifications yet.", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: firList.length,
      itemBuilder: (context, index) {
        var fir = firList[index];
        String status = fir["status"] ?? "Pending";
        String firId = fir["fir_id"] ?? "N/A";
        String date = fir["date"] ?? "";

        // Determine Notification Appearance based on Status
        IconData iconData;
        Color iconColor;
        Color bgColor;
        String title;
        String subtitle;

        if (status == "Approved" || status == "Confirmed") {
          iconData = Icons.check_circle;
          iconColor = Colors.green;
          bgColor = Colors.green.withValues(alpha: 0.05);
          title = "FIR Approved";
          subtitle = "Your FIR ($firId) submitted on $date has been approved by the police administration.";
        } else if (status == "Rejected") {
          iconData = Icons.error;
          iconColor = Colors.red;
          bgColor = Colors.red.withValues(alpha: 0.05);
          title = "FIR Rejected";
          subtitle = "Your FIR ($firId) submitted on $date was rejected. Please tap to view and re-apply with valid details.";
        } else {
          iconData = Icons.access_time_filled;
          iconColor = Colors.orange;
          bgColor = Colors.orange.withValues(alpha: 0.05);
          title = "FIR Pending Review";
          subtitle = "Your FIR ($firId) submitted on $date is currently under review by the administration.";
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: iconColor.withValues(alpha: 0.3)),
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
                    Icon(iconData, color: iconColor, size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: iconColor)),
                          const SizedBox(height: 4),
                          Text(subtitle, style: TextStyle(color: Colors.grey[800], fontSize: 14, height: 1.4)),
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
    );
  }
}
