import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';

class FIRDetailScreen extends StatefulWidget {
  final Map fir;
  final bool isAdmin;

  const FIRDetailScreen({
    super.key,
    required this.fir,
    this.isAdmin = false,
  });

  @override
  State<FIRDetailScreen> createState() => _FIRDetailScreenState();
}

class _FIRDetailScreenState extends State<FIRDetailScreen> {
  Map? _profile;
  bool _loadingProfile = false;

  Map get fir => widget.fir;

  @override
  void initState() {
    super.initState();
    if (widget.isAdmin && fir["email"] != null) {
      _fetchComplainantProfile(fir["email"]);
    }
  }

  Future<void> _fetchComplainantProfile(String email) async {
    setState(() => _loadingProfile = true);
    final res = await ApiService.getProfile(email);
    setState(() {
      _loadingProfile = false;
      if (res["status"] == "success") {
        _profile = res["profile"] as Map;
      }
    });
  }

  Widget _buildStatusChip(String? status) {
    status = status ?? "Pending";
    bool isRejected = status == 'Rejected';
    bool isApproved = status == 'Approved' || status == 'Confirmed';
    
    Color chipColor = Colors.orange;
    if (isRejected) chipColor = Colors.red;
    if (isApproved) chipColor = Colors.green;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: chipColor.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: chipColor,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildComplainantProfileCard() {
    if (_loadingProfile) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_profile == null) return const SizedBox.shrink();
    final p = _profile!;

    Widget _docTile(String label, String? docId, bool? verified) {
      final Color badgeColor = verified == true ? Colors.green : Colors.red;
      final IconData badgeIcon = verified == true ? Icons.verified_rounded : Icons.cancel_rounded;
      final String badgeText = verified == true ? "Verified" : (verified == null ? "Not Uploaded" : "Invalid");
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(width: 8),
              if (verified != null) Icon(badgeIcon, color: badgeColor, size: 16),
              if (verified != null) const SizedBox(width: 4),
              if (verified != null) Text(badgeText, style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          if (docId != null && docId.isNotEmpty)
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => Scaffold(
                    backgroundColor: Colors.black,
                    appBar: AppBar(
                      backgroundColor: Colors.black, 
                      title: Text(label, style: const TextStyle(color: Colors.white)), 
                      iconTheme: const IconThemeData(color: Colors.white),
                    ),
                    body: Center(
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 5.0,
                        child: Image.network("${ApiService.baseUrl}/evidence/$docId"),
                      ),
                    ),
                  )
                ));
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  "${ApiService.baseUrl}/evidence/$docId",
                  height: 90, width: double.infinity, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 90, color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 60, width: double.infinity,
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
              alignment: Alignment.center,
              child: Text("No $label uploaded", style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ),
        ],
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.badge_outlined, size: 20),
              SizedBox(width: 8),
              Text("Complainant Profile", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(p["name"] ?? "—", style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.cake_outlined, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text("DOB: ${p['dob'] ?? '—'}"),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(p["phone"] ?? "—"),
            ],
          ),
          const SizedBox(height: 14),
          _docTile("Aadhaar Card", p["aadhaar_id"], p["aadhaar_verified"]),
          const SizedBox(height: 12),
          _docTile("PAN Card", p["pan_id"], p["pan_verified"]),
        ],
      ),
    );
  }

  Widget _buildField(String label, String value, {bool indent = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.0, left: indent ? 24.0 : 12.0, right: 12.0),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.4),
          children: [
            TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(text: value),
          ]
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("FIR Details", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Admin: Complainant Profile Section
              if (widget.isAdmin) _buildComplainantProfileCard(),
              if (widget.isAdmin) const SizedBox(height: 16),
              // Header Info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      fir["crime_type"] ?? "Crime Type Unknown",
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  _buildStatusChip(fir["status"]),
                ],
              ),
              const SizedBox(height: 24),
              
              // Official Document UI Layout
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black54, width: 1),
                    color: Colors.white,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      const Text(
                        "FORM – IF1 - (Integrated Form)\nFIRST INFORMATION REPORT\n(Under Section 154 Cr.P.C)",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, height: 1.4, letterSpacing: 0.5),
                      ),
                      const Padding(
                         padding: EdgeInsets.symmetric(vertical: 12.0),
                         child: Divider(color: Colors.black26),
                      ),
                      
                      _buildField("1. Date: ", fir["date"] ?? "N/A"),
                      _buildField("2. Acts & Sections: ", fir["acts_and_sections"] ?? "Not Specified"),
                      _buildField("3. (a) Occurrence of Offence: ", fir["occurrence_day_date_time"] ?? "Unknown"),
                      _buildField("   (b) Information received at P.S. Date: ", fir["date"] ?? "Unknown"),
                      _buildField("4. Type of information: ", "Written / Portal UI"),
                      _buildField("5. Place of occurrence:", ""),
                      _buildField("(a) Direction/Distance: ", fir["place_of_occurrence_direction_distance"] ?? "Unknown", indent: true),
                      _buildField("(b) Address: ", fir["place_of_occurrence_address"] ?? fir["place"] ?? "Unknown", indent: true),
                      
                      _buildField("6. Complainant / information:", ""),
                      _buildField("(a) Name: ", fir["complainant_name"] ?? fir["name"] ?? "Unknown", indent: true),
                      _buildField("(b) Father's / Husband's Name: ", fir["complainant_father_husband_name"] ?? "Not Specified", indent: true),
                      _buildField("(c) Date / Year of Birth: ", fir["complainant_dob_year"] ?? fir["age"] ?? "Not Specified", indent: true),
                      _buildField("(d) Nationality: ", fir["complainant_nationality"] ?? "Indian", indent: true),
                      _buildField("(e) Occupation: ", fir["complainant_occupation"] ?? "Not Specified", indent: true),
                      _buildField("(f) Address: ", fir["complainant_address"] ?? fir["address"] ?? "Not Specified", indent: true),

                      _buildField("7. Suspect details:", ""),
                      _buildField("", fir["suspect_details"] ?? fir["respondent"] ?? "Unknown", indent: true),

                      _buildField("8. Reasons for delay in reporting:", ""),
                      _buildField("", fir["reasons_for_delay"] ?? "None stated", indent: true),

                      _buildField("9. Particulars of properties stolen:", ""),
                      _buildField("", fir["stolen_properties"] ?? "None", indent: true),
                      
                      _buildField("10. Total value of stolen properties: ", fir["total_value_stolen"] ?? "N/A"),
                      _buildField("11. Inquest Report / U.D. Case No.: ", fir["inquest_report_ud_case"] ?? "None"),

                      _buildField("12. F.I.R. Contents:", ""),
                      Padding(
                        padding: const EdgeInsets.only(left: 12.0, top: 2.0, bottom: 16.0, right: 8.0),
                        child: Text(
                          fir["fir_contents"] ?? fir["description"] ?? "No description available.",
                          style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.black87),
                          textAlign: TextAlign.justify,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                    ]
                  )
                ),
              ),
              
              const SizedBox(height: 32),

              // Attached Evidence Display
              if (fir["evidence_id"] != null && fir["evidence_id"] != "None") ...[
                const Text("Attached Evidence", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    "${ApiService.baseUrl}/evidence/${fir["evidence_id"]}",
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) => Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        border: Border.all(color: Colors.grey[300]!)
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.perm_media, size: 48, color: Colors.grey),
                          const SizedBox(height: 12),
                          const Text(
                            "Audio or Video Evidence Attached.", 
                            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.open_in_new),
                            label: const Text("Open Evidence File"),
                            onPressed: () async {
                              final Uri uri = Uri.parse("${ApiService.baseUrl}/evidence/${fir["evidence_id"]}");
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            },
                          )
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],

              // Download PDF Button
              if (fir["fir_id"] != null && fir["fir_id"].toString().isNotEmpty)
                PrimaryButton(
                  onPressed: () async {
                    String url = ApiService.getPdfUrl(fir["fir_id"]);
                    final Uri uri = Uri.parse(url);
                    try {
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } else {
                        throw Exception("Cannot connect to Android Download Manager");
                      }
                    } catch (e) {
                      print("PDF Download Error: $e");
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Error: $e"),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  text: "Download FIR Document",
                  icon: Icons.picture_as_pdf,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
