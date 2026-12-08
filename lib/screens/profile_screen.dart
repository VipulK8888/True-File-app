import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/security_dialogs.dart';
import '../utils/localization.dart';
import 'privacy_settings_screen.dart';
import 'security_settings_screen.dart';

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

  bool _hasPin = false;
  bool _hasPattern = false;
  bool _hasFp = false;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _profileImage;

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

    // 1. Check local image cache
    final localPhoto = await SecurityService.getProfileImage(widget.email);
    if (localPhoto != null && localPhoto.isNotEmpty && mounted) {
      setState(() => _profileImage = localPhoto);
    }

    final res = await ApiService.getProfile(widget.email);
    final hasPin = await SecurityService.isPinSet(widget.email);
    final hasPattern = await SecurityService.isPatternSet(widget.email);
    final hasFp = await SecurityService.isFingerprintEnabled(widget.email);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _hasPin = hasPin;
      _hasPattern = hasPattern;
      _hasFp = hasFp;
    });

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

      // Sync server image if not cached locally
      final serverPhoto = p["profile_image"] ?? p["photo_url"];
      if (serverPhoto != null && serverPhoto.toString().isNotEmpty) {
        if (_profileImage == null && mounted) {
          setState(() => _profileImage = serverPhoto.toString());
          SecurityService.saveProfileImage(widget.email, serverPhoto.toString());
        }
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              "Profile Photo",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Take a picture or choose from your phone's gallery",
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2563EB)),
              ),
              title: const Text("Take Photo", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text("Use camera for instant photo", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 6),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.photo_library_rounded, color: Color(0xFF16A34A)),
              ),
              title: const Text("Choose from Gallery", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text("Select image from your gallery", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadImage(ImageSource.gallery);
              },
            ),
            if (_profileImage != null && _profileImage!.isNotEmpty) ...[
              const SizedBox(height: 6),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                ),
                title: const Text("Remove Photo", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFEF4444))),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);

      final bytes = await picked.readAsBytes();
      final base64String = base64Encode(bytes);

      // 1. Instantly update local UI and shared preferences
      setState(() {
        _profileImage = base64String;
        _isUploadingPhoto = false;
      });
      await SecurityService.saveProfileImage(widget.email, base64String);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Profile photo updated successfully!"),
          backgroundColor: Color(0xFF10B981),
          duration: Duration(seconds: 2),
        ),
      );

      // 2. Upload to server asynchronously
      ApiService.uploadProfileImage(
        email: widget.email,
        imageBase64: base64String,
      ).then((res) {
        debugPrint("Uploaded profile image: ${res['status']}");
      }).catchError((e) {
        debugPrint("Upload profile image note: $e");
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error picking image: $e"),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _profileImage = null);
    await SecurityService.removeProfileImage(widget.email);
    ApiService.uploadProfileImage(email: widget.email, imageBase64: "");

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Profile photo removed"),
          duration: Duration(seconds: 2),
        ),
      );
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
          _aadhaarVerified = null;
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
        const SnackBar(
          content: Text("Please fill in all personal details."),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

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
          backgroundColor: const Color(0xFFEF4444),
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
        int pollCount = 0;
        const int maxPolls = 20;
        const pollInterval = Duration(seconds: 4);

        while (pollCount < maxPolls) {
          pollCount++;
          await Future.delayed(pollInterval);

          final pollRes = await ApiService.checkVerificationStatus(jobId);

          if (pollRes["status"] == "success") {
            final p = pollRes["profile"] as Map;
            if (mounted) {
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

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("✅ Profile & Identity Saved Successfully"),
                  backgroundColor: Color(0xFF10B981),
                  duration: Duration(seconds: 4),
                ),
              );
            }
            return;
          } else if (pollRes["status"] == "error") {
            if (mounted) {
              setState(() => _isSaving = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("❌ ${pollRes['message'] ?? 'Verification failed'}"),
                  backgroundColor: const Color(0xFFEF4444),
                ),
              );
            }
            return;
          }
        }

        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("⚠️ Verification taking longer than expected. Please refresh in a moment."),
              backgroundColor: Color(0xFFF59E0B),
            ),
          );
        }
      } else if (res["status"] == "error") {
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['message'] ?? "Save failed"), backgroundColor: const Color(0xFFEF4444)),
          );
        }
      } else {
        if (mounted) setState(() => _isSaving = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Network error: Unable to connect to server."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Widget _buildVerificationBadge(bool? verified) {
    if (verified == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
        ),
        child: const Text("Pending", style: TextStyle(color: Color(0xFFD97706), fontSize: 11, fontWeight: FontWeight.bold)),
      );
    }
    if (verified) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.verified_rounded, color: Color(0xFF059669), size: 14),
            SizedBox(width: 4),
            Text("Verified", style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 14),
            SizedBox(width: 4),
            Text("Invalid", style: TextStyle(color: Color(0xFFDC2626), fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }
  }

  Widget _buildSecurityCard() {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5B82A).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded, color: Color(0xFF0F172A), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "App Security & Locks",
                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                    ),
                    Text(
                      "Fingerprint, PIN, Pattern & Password",
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildLockBadge("PIN", _hasPin),
              _buildLockBadge("Pattern", _hasPattern),
              _buildLockBadge("Fingerprint", _hasFp),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SecuritySettingsScreen(
                          email: widget.email,
                          name: widget.name,
                        ),
                      ),
                    );
                    _loadProfile();
                  },
                  icon: const Icon(Icons.security_rounded, size: 16, color: Color(0xFF0F172A)),
                  label: const Text(
                    "Manage Locks",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => ChangePasswordDialog.show(context, email: widget.email),
                  icon: const Icon(Icons.password_rounded, size: 16, color: Color(0xFFF5B82A)),
                  label: const Text(
                    "Password",
                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFF5B82A)),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B0F19),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLockBadge(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFD1FAE5) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? const Color(0xFF10B981).withValues(alpha: 0.4) : const Color(0xFFCBD5E1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 12,
            color: active ? const Color(0xFF059669) : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? const Color(0xFF059669) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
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
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(label.contains("Aadhaar") ? Icons.credit_card_rounded : Icons.badge_rounded, size: 20, color: const Color(0xFF0F172A)),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
              ),
              const Spacer(),
              _buildVerificationBadge(verified),
            ],
          ),
          const SizedBox(height: 12),
          if (file != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF8FAFC),
                child: Image.memory(
                  file.bytes!,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(file.name, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ] else if (hasExisting) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF8FAFC),
                child: Image.network(
                  "${ApiService.baseUrl}/evidence/$existingId",
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Icon(Icons.image_not_supported_rounded, size: 36, color: Colors.grey),
                  ),
                ),
              ),
            ),
          ] else ...[
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.cloud_upload_outlined, color: Color(0xFF94A3B8), size: 20),
                  SizedBox(width: 8),
                  Text("No document uploaded yet", style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.upload_file_rounded, size: 16, color: Color(0xFF0F172A)),
            label: Text(
              hasExisting || file != null ? "Replace $label" : "Upload $label",
              style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
            ),
            onPressed: () => _pickDocument(docType),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeaderCard() {
    Widget avatarWidget;
    if (_profileImage != null && _profileImage!.isNotEmpty) {
      if (_profileImage!.startsWith('http://') || _profileImage!.startsWith('https://')) {
        avatarWidget = Image.network(
          _profileImage!,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildAvatarFallback(),
        );
      } else {
        try {
          String cleanB64 = _profileImage!;
          if (cleanB64.contains(',')) {
            cleanB64 = cleanB64.split(',').last;
          }
          avatarWidget = Image.memory(
            base64Decode(cleanB64),
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildAvatarFallback(),
          );
        } catch (_) {
          avatarWidget = _buildAvatarFallback();
        }
      }
    } else {
      avatarWidget = _buildAvatarFallback();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0F19), // Deep Obsidian
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Circular Avatar with Camera Badge
          GestureDetector(
            onTap: _showImagePickerOptions,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFF5B82A), width: 2.5),
                    color: const Color(0xFF1E293B),
                  ),
                  child: ClipOval(
                    child: _isUploadingPhoto
                        ? const Center(child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2.5))
                        : avatarWidget,
                  ),
                ),
                // Camera Button Badge
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5B82A),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF0B0F19), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Color(0xFF0B0F19),
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // User Name & Email
          Text(
            _nameController.text.isNotEmpty ? _nameController.text : widget.name,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.email,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),

          // "Upload / Change Photo" action chip
          InkWell(
            onTap: _showImagePickerOptions,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF5B82A).withValues(alpha: 0.4)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_rounded, size: 13, color: Color(0xFFF5B82A)),
                  SizedBox(width: 6),
                  Text(
                    "Upload / Change Photo",
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF5B82A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarFallback() {
    final initial = widget.name.isNotEmpty ? widget.name[0].toUpperCase() : 'U';
    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 38,
          fontWeight: FontWeight.bold,
          color: Color(0xFFF5B82A),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isProfileComplete = _aadhaarVerified == true && _panVerified == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        title: Text(
          "identity_verification".tr,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFFF5B82A)),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context, isProfileComplete),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF5B82A)))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    // Profile Photo & User Header
                    _buildProfileHeaderCard(),
                    const SizedBox(height: 16),

                    // Status Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isProfileComplete ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isProfileComplete ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isProfileComplete ? Icons.verified_user_rounded : Icons.pending_actions_rounded,
                            color: isProfileComplete ? const Color(0xFF059669) : const Color(0xFFD97706),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isProfileComplete ? "profile_complete_msg".tr : "profile_incomplete_msg".tr,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isProfileComplete ? const Color(0xFF065F46) : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Personal Details Card
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Personal Details",
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _nameController,
                            labelText: "Full Legal Name",
                            prefixIcon: Icons.person_outline_rounded,
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _dobController,
                            labelText: "dob_hint".tr,
                            prefixIcon: Icons.cake_outlined,
                            readOnly: true,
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
                          ),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _phoneController,
                            labelText: "Mobile Phone Number",
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Security & Biometric Lock Card
                    _buildSecurityCard(),

                    const SizedBox(height: 16),

                    // Verification Failure Alert
                    if (_verificationFailureReason != null && _verificationFailureReason!.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFEF4444)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Verification Feedback",
                                    style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Color(0xFF991B1B), fontSize: 13),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _verificationFailureReason!,
                                    style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Aadhaar Card Upload Tile
                    _buildDocumentTile(
                      label: "Aadhaar Card",
                      docType: "aadhaar",
                      file: _aadhaarFile,
                      verified: _aadhaarVerified,
                      existingId: _existingAadhaarId,
                    ),

                    const SizedBox(height: 14),

                    // PAN Card Upload Tile
                    _buildDocumentTile(
                      label: "PAN Card",
                      docType: "pan",
                      file: _panFile,
                      verified: _panVerified,
                      existingId: _existingPanId,
                    ),

                    const SizedBox(height: 24),

                    // Save CTA Button
                    PrimaryButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      text: _isSaving ? "Verifying documents with AI..." : "Save Optional KYC & Profile",
                      icon: Icons.verified_user_rounded,
                      isLoading: _isSaving,
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PrivacySettingsScreen(email: widget.email),
                          ),
                        ).then((_) => _loadProfile());
                      },
                      icon: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF0F172A)),
                      label: const Text(
                        "Privacy Controls & Delete Optional KYC",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
    );
  }
}
