import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../utils/localization.dart';

class ProfileScreen extends StatefulWidget {
  final String email;
  final String name;

  const ProfileScreen({super.key, required this.email, required this.name});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();

  PlatformFile? _aadhaarFile;
  PlatformFile? _panFile;

  bool? _aadhaarVerified;
  bool? _panVerified;
  String? _existingAadhaarId;
  String? _existingPanId;
  String? _verificationFailureReason;

  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.name;
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getProfile(widget.email);
    setState(() => _isLoading = false);
    if (res["status"] == "success" || res["status"] == "done") {
      final p = res["profile"] as Map;
      _nameController.text = p["name"] ?? widget.name;
      _dobController.text = p["dob"] ?? "";
      _phoneController.text = p["phone"] ?? "";
      _aadhaarVerified = p["aadhaar_verified"];
      _panVerified = p["pan_verified"];
      _existingAadhaarId = p["aadhaar_id"];
      _existingPanId = p["pan_id"];
      _verificationFailureReason = p["verification_failure_reason"];
    }
  }

  Future<void> _pickDocument(String type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        if (type == "aadhaar") {
          _aadhaarFile = result.files.first;
          _aadhaarVerified = null; // Reset until saved
        } else {
          _panFile = result.files.first;
          _panVerified = null;
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty ||
        _dobController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all personal details.")),
      );
      return;
    }

    // Both documents are mandatory
    final bool hasAadhaar = _aadhaarFile != null ||
        (_existingAadhaarId != null && _existingAadhaarId!.isNotEmpty);
    final bool hasPan = _panFile != null ||
        (_existingPanId != null && _existingPanId!.isNotEmpty);

    if (!hasAadhaar || !hasPan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !hasAadhaar && !hasPan
                ? "Both Aadhaar Card and PAN Card are required."
                : !hasAadhaar
                    ? "Aadhaar Card is required. Please upload it."
                    : "PAN Card is required. Please upload it.",
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final res = await ApiService.saveProfile(
        email: widget.email,
        name: _nameController.text.trim(),
        dob: _dobController.text.trim(),
        phone: _phoneController.text.trim(),
        aadhaarFile: _aadhaarFile,
        panFile: _panFile,
      );

      if (res["status"] == "processing" || res["status"] == "success") {
        final jobId = res["job_id"];
        final startTime = DateTime.now();
        int pollCount = 0;
        const int maxPolls = 20;
        const pollInterval = Duration(seconds: 4);

        while (pollCount < maxPolls) {
          pollCount++;
          await Future.delayed(pollInterval);
          
          final pollRes = await ApiService.checkVerificationStatus(jobId);
          print("DEBUG POLL [$pollCount/$maxPolls]: $pollRes");

          if (pollRes["status"] == "success") {
            final p = pollRes["profile"] as Map;
            setState(() {
              _isSaving = false;
              _aadhaarVerified = p["aadhaar_verified"] == true;
              _panVerified = p["pan_verified"] == true;
              _existingAadhaarId = p["aadhaar_id"];
              _existingPanId = p["pan_id"];
              _verificationFailureReason = p["verification_failure_reason"];
              _aadhaarFile = null;
              _panFile = null;
            });
            
            if (mounted) {
              // ALWAYS show success if status is "success", even if docs are invalid
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("✅ Profile Saved Successfully"),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 4),
                ),
              );
            }
            return;
          } else if (pollRes["status"] == "error") {
            setState(() => _isSaving = false);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("❌ ${pollRes['message'] ?? 'Verification failed'}"),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
          // if "processing" or "not_found", keep looping
        }

        // Handle case where 20 attempts were reached
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("⚠️ Verification taking longer than expected. Please refresh later."),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else if (res["status"] == "error") {
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['message'] ?? "Save failed"), backgroundColor: Colors.red),
          );
        }
      } else {
        setState(() => _isSaving = false);
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        String errMsg = "An error occurred. Please try again.";
        if (e.toString().contains("SocketException") || e.toString().contains("ClientException")) {
            errMsg = "Network error. Please check your connection.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errMsg), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildVerificationBadge(bool? verified) {
    if (verified == null) return const SizedBox.shrink();
    if (verified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.green.shade400),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.verified_rounded, color: Colors.green, size: 16),
            SizedBox(width: 4),
            Text("Verified", style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.shade400),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.cancel_rounded, color: Colors.red, size: 16),
            SizedBox(width: 4),
            Text("Invalid", style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }
  }

  Widget _buildDocumentTile({
    required String label,
    required String docType,
    PlatformFile? file,
    bool? verified,
    String? existingId,
  }) {
    final bool hasExisting = existingId != null && existingId.isNotEmpty;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(label.contains("Aadhaar") ? Icons.credit_card : Icons.badge, size: 20),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const Spacer(),
              _buildVerificationBadge(verified),
            ],
          ),
          const SizedBox(height: 10),
          if (file != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                color: Colors.grey.shade100,
                child: Image.memory(
                  file.bytes!,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(file.name, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ] else if (hasExisting) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                color: Colors.grey.shade100,
                child: Image.network(
                  "${ApiService.baseUrl}/evidence/$existingId",
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                  ),
                ),
              ),
            ),
          ] else ...[
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
              ),
              alignment: Alignment.center,
              child: Text("no_doc_uploaded".tr, style: const TextStyle(color: Colors.grey)),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.upload_file, size: 16),
            label: Text("${"upload".tr} $label"),
            onPressed: () => _pickDocument(docType),
            style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 40)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isProfileComplete =
        _aadhaarVerified == true && _panVerified == true;

    return Scaffold(
      appBar: AppBar(
        title: Text("identity_verification".tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, isProfileComplete),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Status Banner
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isProfileComplete
                          ? Colors.green.withOpacity(0.12)
                          : Colors.orange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isProfileComplete ? Colors.green.shade400 : Colors.orange.shade400,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isProfileComplete ? Icons.check_circle : Icons.warning_amber_rounded,
                          color: isProfileComplete ? Colors.green : Colors.orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isProfileComplete
                                ? "profile_complete_msg".tr
                                : "profile_incomplete_msg".tr,
                            style: TextStyle(
                              color: isProfileComplete ? Colors.green.shade700 : Colors.orange.shade800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Personal Details
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Personal Details",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: "Full Name",
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _dobController,
                          decoration: InputDecoration(
                            labelText: "dob_hint".tr,
                            prefixIcon: const Icon(Icons.cake_outlined),
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.datetime,
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime(1995),
                              firstDate: DateTime(1930),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              _dobController.text =
                                  "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
                            }
                          },
                          readOnly: true,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: "Phone Number",
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // DOB Mismatch Error Banner
                  if (_verificationFailureReason != null && _verificationFailureReason!.isNotEmpty)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade400),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.gpp_bad_rounded, color: Colors.red.shade600, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Verification Failed",
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700, fontSize: 13),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _verificationFailureReason!,
                                  style: TextStyle(color: Colors.red.shade800, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Aadhaar Card
                  _buildDocumentTile(
                    label: "Aadhaar Card",
                    docType: "aadhaar",
                    file: _aadhaarFile,
                    verified: _aadhaarVerified,
                    existingId: _existingAadhaarId,
                  ),

                  const SizedBox(height: 12),

                  // PAN Card
                  _buildDocumentTile(
                    label: "PAN Card",
                    docType: "pan",
                    file: _panFile,
                    verified: _panVerified,
                    existingId: _existingPanId,
                  ),

                  const SizedBox(height: 24),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(_isSaving ? "Verifying documents, please wait..." : "Save & Verify Profile"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSaving ? null : _saveProfile,
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
