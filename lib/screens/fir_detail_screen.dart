import 'package:flutter/material.dart';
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
    if (!mounted) return;
    setState(() {
      _loadingProfile = false;
      if (res["status"] == "success") {
        _profile = res["profile"] as Map;
      }
    });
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplainantProfileCard() {
    if (_loadingProfile) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(color: Color(0xFFF5B82A))),
      );
    }
    if (_profile == null) return const SizedBox.shrink();
    final p = _profile!;

    Widget docTile(String label, String? docId, bool? verified) {
      final Color badgeColor = verified == true ? const Color(0xFF059669) : const Color(0xFFDC2626);
      final IconData badgeIcon = verified == true ? Icons.verified_rounded : Icons.cancel_rounded;
      final String badgeText = verified == true ? "Verified" : (verified == null ? "Not Uploaded" : "Invalid");

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
              ),
              const SizedBox(width: 8),
              if (verified != null) ...[
                Icon(badgeIcon, color: badgeColor, size: 15),
                const SizedBox(width: 4),
                Text(badgeText, style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ],
          ),
          const SizedBox(height: 6),
          if (docId != null && docId.isNotEmpty)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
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
                    ),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  "${ApiService.baseUrl}/evidence/$docId",
                  height: 95,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 80,
                    color: const Color(0xFFF1F5F9),
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 50,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              alignment: Alignment.center,
              child: Text("No $label uploaded", style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
            ),
        ],
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.badge_outlined, size: 20, color: Color(0xFF0F172A)),
              SizedBox(width: 8),
              Text(
                "Complainant Verified Dossier",
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text(p["name"] ?? "—", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.cake_outlined, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text("DOB: ${p['dob'] ?? '—'}", style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text("Contact: ${p['phone'] ?? '—'}", style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ],
          ),
          const SizedBox(height: 14),
          docTile("Aadhaar Card", p["aadhaar_id"], p["aadhaar_verified"]),
          const SizedBox(height: 12),
          docTile("PAN Card", p["pan_id"], p["pan_verified"]),
        ],
      ),
    );
  }

  Widget _buildFieldRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : "—",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 14.0, bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0F172A)),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = fir;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: Text(
          "FIR #${fir["fir_id"] ?? ''}",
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Admin Complainant Profile section
              if (widget.isAdmin) ...[
                _buildComplainantProfileCard(),
                const SizedBox(height: 16),
              ],

              // Header Title & Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      fir["crime_type"] ?? "Crime Type Unknown",
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  _buildStatusChip(fir["status"]),
                ],
              ),
              const SizedBox(height: 16),

              // Official Document Form Card
              GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Image.asset("assets/images/logo.png", width: 44, height: 44),
                          const SizedBox(height: 8),
                          const Text(
                            "FORM – IF1 (Integrated Form)",
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const Text(
                            "FIRST INFORMATION REPORT\nUnder Section 173 B.N.S.S., 2023",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B0F19),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    const Divider(color: Color(0xFFE2E8F0)),

                    // Section 1
                    _buildSectionHeader("1. Occurrence of Offence", Icons.event_note_rounded),
                    _buildFieldRow("Date of Report:", d["date"] ?? "N/A"),
                    _buildFieldRow("Acts & Sections (BNS 2023):", d["acts_and_sections"] ?? "Not Specified"),
                    _buildFieldRow("Day / Time:", d["occurrence_day_date_time"] ?? "Unknown"),
                    _buildFieldRow("Type of Info:", "Written / Digital Portal"),

                    const Divider(height: 24, color: Color(0xFFF1F5F9)),

                    // Section 2
                    _buildSectionHeader("2. Place of Occurrence", Icons.location_on_outlined),
                    _buildFieldRow("Direction/Distance:", d["place_of_occurrence_direction_distance"] ?? "Local Area"),
                    _buildFieldRow("Full Address:", d["place_of_occurrence_address"] ?? d["place"] ?? "Unknown"),

                    const Divider(height: 24, color: Color(0xFFF1F5F9)),

                    // Section 3
                    _buildSectionHeader("3. Complainant Information", Icons.person_outline_rounded),
                    _buildFieldRow("Name:", d["complainant_name"] ?? d["name"] ?? "Citizen"),
                    _buildFieldRow("Parent / Spouse:", d["complainant_father_husband_name"] ?? "Not Specified"),
                    _buildFieldRow("DOB / Year:", d["complainant_dob_year"] ?? d["age"] ?? "Not Specified"),
                    _buildFieldRow("Nationality:", d["complainant_nationality"] ?? "Indian"),
                    _buildFieldRow("Occupation:", d["complainant_occupation"] ?? "Not Specified"),
                    _buildFieldRow("Address:", d["complainant_address"] ?? d["address"] ?? "Not Specified"),

                    const Divider(height: 24, color: Color(0xFFF1F5F9)),

                    // Section 4
                    _buildSectionHeader("4. Suspect & Property Details", Icons.shield_outlined),
                    _buildFieldRow("Suspect(s):", d["suspect_details"] ?? d["respondent"] ?? "Unknown"),
                    _buildFieldRow("Reporting Delay:", d["reasons_for_delay"] ?? "None stated"),
                    _buildFieldRow("Stolen Property:", d["stolen_properties"] ?? "None"),
                    _buildFieldRow("Total Value Stolen:", d["total_value_stolen"] ?? "N/A"),

                    const Divider(height: 24, color: Color(0xFFF1F5F9)),

                    // Section 5
                    _buildSectionHeader("5. Statement of Facts", Icons.notes_rounded),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        d["fir_contents"] ?? d["description"] ?? "No description available.",
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF0F172A),
                        ),
                        textAlign: TextAlign.justify,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Attached Evidence Display
              if (fir["evidence_id"] != null && fir["evidence_id"] != "None") ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Attached Evidence Media",
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          "${ApiService.baseUrl}/evidence/${fir["evidence_id"]}",
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.perm_media_rounded, size: 36, color: Color(0xFF64748B)),
                                const SizedBox(height: 8),
                                const Text(
                                  "Audio / Video Evidence Attached",
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: const Text("Open Media in External Player"),
                                  onPressed: () async {
                                    final Uri uri = Uri.parse("${ApiService.baseUrl}/evidence/${fir["evidence_id"]}");
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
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
                        throw Exception("Cannot launch browser/download manager");
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Error launching PDF: $e"),
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                        );
                      }
                    }
                  },
                  text: "Download Official FIR Document (PDF)",
                  icon: Icons.picture_as_pdf_rounded,
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
