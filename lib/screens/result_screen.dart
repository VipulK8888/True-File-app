import 'dart:io';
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
    // pickFiles allows the user to select video, image, or audio
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any, // Allows all files including Audio, Video, Image
      allowMultiple: false,
      withData: true, // Crucial for Web to fetch bytes
    );
    if (result != null) {
      setState(() {
        _evidenceFile = result.files.first;
      });
    }
  }

  // ==============================
  // ✅ CONFIRM FIR
  // ==============================
  void confirmFIR() async {
    setState(() => isConfirming = true);

    try {
      var response = await ApiService.confirmFIR(widget.firData, widget.description, widget.email, evidenceFile: _evidenceFile);
      
      if(!mounted) return;
      setState(() => isConfirming = false);

      if (response["status"] == "success") {
        setState(() {
          firId = response["fir_id"];
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("FIR Confirmed Successfully!\nID: $firId"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Go back to Home
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text("Failed to confirm FIR")),
        );
      }
    } catch(e) {
      if(!mounted) return;
      setState(() => isConfirming = false);
      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text("Server Error: $e")),
      );
    }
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

  // ==============================
  // UI
  // ==============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("FIR Draft Preview", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                   const Icon(Icons.info_outline, color: Colors.amber),
                   const SizedBox(width: 12),
                   Expanded(
                     child: Text(
                       "Please review the AI-generated FIR draft before confirming.",
                       style: TextStyle(color: Colors.amber[900]),
                     ),
                   )
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Official Document UI Layout
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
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
                          
                          _buildField("1. Date: ", widget.firData["date"] ?? "N/A"),
                          _buildField("2. Acts & Sections: ", widget.firData["acts_and_sections"] ?? "Not Specified"),
                          _buildField("3. (a) Occurrence of Offence: ", widget.firData["occurrence_day_date_time"] ?? "Unknown"),
                          _buildField("   (b) Information received at P.S. Date: ", widget.firData["date"] ?? "Unknown"),
                          _buildField("4. Type of information: ", "Written / Portal UI"),
                          _buildField("5. Place of occurrence:", ""),
                          _buildField("(a) Direction/Distance: ", widget.firData["place_of_occurrence_direction_distance"] ?? "Unknown", indent: true),
                          _buildField("(b) Address: ", widget.firData["place_of_occurrence_address"] ?? widget.firData["place"] ?? "Unknown", indent: true),
                          
                          _buildField("6. Complainant / information:", ""),
                          _buildField("(a) Name: ", widget.firData["complainant_name"] ?? widget.firData["name"] ?? "Unknown", indent: true),
                          _buildField("(b) Father's / Husband's Name: ", widget.firData["complainant_father_husband_name"] ?? "Not Specified", indent: true),
                          _buildField("(c) Date / Year of Birth: ", widget.firData["complainant_dob_year"] ?? widget.firData["age"] ?? "Not Specified", indent: true),
                          _buildField("(d) Nationality: ", widget.firData["complainant_nationality"] ?? "Indian", indent: true),
                          _buildField("(e) Occupation: ", widget.firData["complainant_occupation"] ?? "Not Specified", indent: true),
                          _buildField("(f) Address: ", widget.firData["complainant_address"] ?? widget.firData["address"] ?? "Not Specified", indent: true),

                          _buildField("7. Suspect details:", ""),
                          _buildField("", widget.firData["suspect_details"] ?? widget.firData["respondent"] ?? "Unknown", indent: true),

                          _buildField("8. Reasons for delay in reporting:", ""),
                          _buildField("", widget.firData["reasons_for_delay"] ?? "None stated", indent: true),

                          _buildField("9. Particulars of properties stolen:", ""),
                          _buildField("", widget.firData["stolen_properties"] ?? "None", indent: true),
                          
                          _buildField("10. Total value of stolen properties: ", widget.firData["total_value_stolen"] ?? "N/A"),
                          _buildField("11. Inquest Report / U.D. Case No.: ", widget.firData["inquest_report_ud_case"] ?? "None"),

                          _buildField("12. F.I.R. Contents:", ""),
                          Padding(
                            padding: const EdgeInsets.only(left: 12.0, top: 2.0, bottom: 16.0, right: 8.0),
                            child: Text(
                              widget.firData["fir_contents"] ?? widget.firData["description"] ?? widget.firText,
                              style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.black87),
                              textAlign: TextAlign.justify,
                            ),
                          ),
                          
                          const SizedBox(height: 8),
                        ]
                      )
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
              
              // Evidence Attachment Section
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.attach_file, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Attach Evidence (Optional)", style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            _evidenceFile != null ? _evidenceFile!.name : "Photos or Videos to support your FIR", 
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (_evidenceFile != null)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => setState(() => _evidenceFile = null),
                      )
                    else
                      ElevatedButton(
                        onPressed: _pickEvidence,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[50],
                          foregroundColor: Colors.blue[700],
                          elevation: 0,
                        ),
                        child: const Text("Select"),
                      )
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: Colors.red[400]!, width: 2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        "Discard",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red[400]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      onPressed: confirmFIR,
                      text: "Confirm FIR",
                      icon: Icons.check_circle_outline,
                      isLoading: isConfirming,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
