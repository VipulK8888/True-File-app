import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';
import '../widgets/primary_button.dart';
import '../widgets/glass_card.dart';

class ResultScreen extends StatefulWidget {
  final String firText;
  final Map<String, dynamic> firData;
  final String description;
  final String email;

  const ResultScreen({
    super.key,
    required this.firText,
    this.firData = const {},
    required this.description,
    required this.email,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  String firId = "";
  bool isConfirming = false;
  PlatformFile? _evidenceFile;

  Future<void> _pickEvidence() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      withData: true,
    );
    if (result != null) {
      setState(() {
        _evidenceFile = result.files.first;
      });
    }
  }

  void confirmFIR() async {
    setState(() => isConfirming = true);

    try {
      var response = await ApiService.confirmFIR(
        widget.firData,
        widget.description,
        widget.email,
        evidenceFile: _evidenceFile,
      );

      if (!mounted) return;
      setState(() => isConfirming = false);

      if (response["status"] == "success") {
        setState(() {
          firId = response["fir_id"];
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("✅ FIR Filed Successfully! Case ID: $firId"),
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to confirm FIR. Please check inputs."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isConfirming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Server Error: $e"),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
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

  @override
  Widget build(BuildContext context) {
    final d = widget.firData;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: const Text(
          "Official FIR Preview",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFFF5B82A)),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Review notice pill
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFFEF3C7),
              child: Row(
                children: const [
                  Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Review all legal fields below before confirming submission to Police Desk.",
                      style: TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

            // Document Scroll View
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Official Form IF-1 Card
                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Form Header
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0B0F19),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),
                          const Divider(color: Color(0xFFE2E8F0)),

                          // Section 1: Date & Offence
                          _buildSectionHeader("1. Occurrence of Offence", Icons.event_note_rounded),
                          _buildFieldRow("Date of Report:", d["date"] ?? "N/A"),
                          _buildFieldRow("Acts & Sections (BNS 2023):", d["acts_and_sections"] ?? "Not Specified"),
                          _buildFieldRow("Day / Time:", d["occurrence_day_date_time"] ?? "Unknown"),
                          _buildFieldRow("Type of Info:", "Written / Digital Citizen Portal"),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          // Section 2: Place of Occurrence
                          _buildSectionHeader("2. Place of Occurrence", Icons.location_on_outlined),
                          _buildFieldRow("Direction/Distance:", d["place_of_occurrence_direction_distance"] ?? "Local Area"),
                          _buildFieldRow("Full Address:", d["place_of_occurrence_address"] ?? d["place"] ?? "Unknown"),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          // Section 3: Complainant Information
                          _buildSectionHeader("3. Complainant Information", Icons.person_outline_rounded),
                          _buildFieldRow("Name:", d["complainant_name"] ?? d["name"] ?? "Citizen"),
                          _buildFieldRow("Parent / Spouse:", d["complainant_father_husband_name"] ?? "Not Specified"),
                          _buildFieldRow("DOB / Year:", d["complainant_dob_year"] ?? d["age"] ?? "Not Specified"),
                          _buildFieldRow("Nationality:", d["complainant_nationality"] ?? "Indian"),
                          _buildFieldRow("Occupation:", d["complainant_occupation"] ?? "Not Specified"),
                          _buildFieldRow("Address:", d["complainant_address"] ?? d["address"] ?? "Not Specified"),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          // Section 4: Suspect & Stolen Property
                          _buildSectionHeader("4. Suspect & Property Details", Icons.shield_outlined),
                          _buildFieldRow("Suspect(s):", d["suspect_details"] ?? d["respondent"] ?? "Unknown"),
                          _buildFieldRow("Reporting Delay:", d["reasons_for_delay"] ?? "None stated"),
                          _buildFieldRow("Stolen Property:", d["stolen_properties"] ?? "None"),
                          _buildFieldRow("Total Value Stolen:", d["total_value_stolen"] ?? "N/A"),

                          const Divider(height: 24, color: Color(0xFFF1F5F9)),

                          // Section 5: FIR Contents Narrative
                          _buildSectionHeader("5. Statement of Facts (Contents)", Icons.notes_rounded),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              d["fir_contents"] ?? d["description"] ?? widget.firText,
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

                    // Evidence Attachment Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _evidenceFile != null ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _evidenceFile != null
                                  ? const Color(0xFF10B981).withValues(alpha: 0.12)
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _evidenceFile != null ? Icons.attach_file_rounded : Icons.add_photo_alternate_outlined,
                              color: _evidenceFile != null ? const Color(0xFF059669) : const Color(0xFF64748B),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Evidence Attachment",
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _evidenceFile != null
                                      ? _evidenceFile!.name
                                      : "Optional: Attach supporting photo, video, or audio",
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: _evidenceFile != null ? const Color(0xFF059669) : const Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (_evidenceFile != null)
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Color(0xFFEF4444), size: 20),
                              onPressed: () => setState(() => _evidenceFile = null),
                            )
                          else
                            ElevatedButton(
                              onPressed: _pickEvidence,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0B0F19),
                                foregroundColor: const Color(0xFFF5B82A),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                elevation: 0,
                              ),
                              child: const Text("Attach", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: isConfirming ? null : () => Navigator.pop(context),
                      child: const Text(
                        "Edit Details",
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      onPressed: isConfirming ? null : confirmFIR,
                      text: "Confirm & File FIR",
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: isConfirming,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
