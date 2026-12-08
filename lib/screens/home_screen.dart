import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../services/security_service.dart';
import 'manual_draft_screen.dart';
import 'chatbot_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'security_settings_screen.dart';
import 'jurisdiction_assistant_screen.dart';
import 'zero_fir_screen.dart';
import 'portal_finder_screen.dart';
import 'legal_awareness_screen.dart';
import 'privacy_settings_screen.dart';
import '../utils/localization.dart';

class HomeScreen extends StatefulWidget {
  final String email;
  final String name;

  const HomeScreen({
    super.key,
    required this.email,
    required this.name,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isProfileComplete = false;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _checkProfileStatus();
  }

  Future<void> _checkProfileStatus() async {
    // 1. Load local profile image first for instant rendering
    await SecurityService.getProfileImage(widget.email);

    final res = await ApiService.getProfile(widget.email);
    if (!mounted) return;
    if (res["status"] == "success") {
      final p = res["profile"] as Map;

      // Sync server image into local notifier if not yet cached
      final serverImg = p["profile_image"] ?? p["photo_url"];
      if (serverImg != null && serverImg.toString().isNotEmpty) {
        if (SecurityService.profileImageNotifier.value == null) {
          await SecurityService.saveProfileImage(widget.email, serverImg.toString());
        }
      }

      final bool complete =
          (p["aadhaar_verified"] == true) && (p["pan_verified"] == true) &&
          (p["aadhaar_id"] ?? "").toString().isNotEmpty &&
          (p["pan_id"] ?? "").toString().isNotEmpty &&
          (p["dob"] ?? "").isNotEmpty && (p["phone"] ?? "").isNotEmpty;
      setState(() {
        _isProfileComplete = complete;
        _isLoadingProfile = false;
      });
    } else {
      setState(() {
        _isProfileComplete = false;
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _callSOS(BuildContext context) async {
    final Uri url = Uri.parse('tel:100');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Emergency call not supported on this device. Please dial 100 manually."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  void _showLanguageBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "choose_lang".tr,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _langOptionTile("English", "en", "Default (India)"),
                _langOptionTile("हिंदी (Hindi)", "hi", "भारतीय राजभाषा"),
                _langOptionTile("मराठी (Marathi)", "mr", "महाराष्ट्र राज्यभाषा"),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _langOptionTile(String title, String code, String subtitle) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLocals.currentLocale,
      builder: (context, current, _) {
        final isSelected = current == code;
        return ListTile(
          onTap: () {
            AppLocals.changeLocale(code);
            Navigator.pop(context);
          },
          leading: Icon(
            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: const Color(0xFF0F172A),
            ),
          ),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          tileColor: isSelected ? const Color(0xFFF1F5F9) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );
      },
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Sign Out", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Are you sure you want to sign out of TrueFile?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await SecurityService.clearUserSession();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
              }
            },
            child: const Text("Sign Out"),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackInitial() {
    return Center(
      child: Text(
        widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Color(0xFFF5B82A),
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
                ),
              );
              _checkProfileStatus();
            },
            child: ValueListenableBuilder<String?>(
              valueListenable: SecurityService.profileImageNotifier,
              builder: (context, profileImg, _) {
                Widget avatarContent;
                if (profileImg != null && profileImg.isNotEmpty) {
                  if (profileImg.startsWith('http://') || profileImg.startsWith('https://')) {
                    avatarContent = Image.network(
                      profileImg,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildFallbackInitial(),
                    );
                  } else {
                    try {
                      String cleanB64 = profileImg;
                      if (cleanB64.contains(',')) {
                        cleanB64 = cleanB64.split(',').last;
                      }
                      avatarContent = Image.memory(
                        base64Decode(cleanB64),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildFallbackInitial(),
                      );
                    } catch (_) {
                      avatarContent = _buildFallbackInitial();
                    }
                  }
                } else {
                  avatarContent = _buildFallbackInitial();
                }

                return Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFF5B82A), width: 1.5),
                        color: const Color(0xFF1E293B),
                      ),
                      child: ClipOval(child: avatarContent),
                    ),
                    if (_isProfileComplete)
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF0B0F19), width: 2),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset("assets/images/logo.png", width: 22, height: 22),
            const SizedBox(width: 8),
            const Text(
              "TrueFile",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Color(0xFFF5B82A),
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          // Language selector chip
          ValueListenableBuilder<String>(
            valueListenable: AppLocals.currentLocale,
            builder: (context, lang, _) {
              return TextButton.icon(
                onPressed: _showLanguageBottomSheet,
                icon: const Icon(Icons.language_rounded, size: 16, color: Color(0xFFF5B82A)),
                label: Text(
                  lang.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFF5B82A),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70, size: 20),
            tooltip: "logout".tr,
            onPressed: _confirmLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting Section
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Welcome,",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          widget.name,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
                        ),
                      );
                      _checkProfileStatus();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isProfileComplete
                            ? const Color(0xFF10B981).withValues(alpha: 0.12)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _isProfileComplete
                              ? const Color(0xFF10B981).withValues(alpha: 0.4)
                              : const Color(0xFFF59E0B).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isProfileComplete ? Icons.verified_user_rounded : Icons.pending_actions_rounded,
                            size: 14,
                            color: _isProfileComplete ? const Color(0xFF059669) : const Color(0xFFD97706),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _isProfileComplete ? "KYC Verified" : "KYC Pending",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _isProfileComplete ? const Color(0xFF059669) : const Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // KYC Alert Banner (if not verified)
              if (!_isLoadingProfile && !_isProfileComplete) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.shield_outlined, color: Color(0xFFD97706), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              "Optional Profile KYC",
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              "Drafting works without KYC. Add Aadhaar/PAN only if submitting via official portals.",
                              style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
                            ),
                          );
                          _checkProfileStatus();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          "Optional Setup",
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // HERO CARD: AI Draft FIR (The Highlight Feature)
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F19), // Deep Obsidian
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFF5B82A).withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatbotScreen(email: widget.email, userName: widget.name),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5B82A).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFFF5B82A),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            "ai_draft".tr,
                                            style: const TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF5B82A),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            "RECOMMENDED",
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF0B0F19),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "ai_sub".tr,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            "Speak or chat in your language. Adaptive AI asks relevant follow-ups, preserves uncertain facts, checks quality, and structures your Citizen Complaint Draft (BNS / Sec. 173 BNSS 2023).",
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFCBD5E1),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5B82A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.mic_rounded, color: Color(0xFF0B0F19), size: 18),
                                SizedBox(width: 8),
                                Text(
                                  "Start AI FIR Assistant",
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0B0F19),
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(Icons.arrow_forward_rounded, color: Color(0xFF0B0F19), size: 16),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // Section Title: Quick Actions
              const Text(
                "Quick Services",
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),

              // Citizen Tools & Services Grid
              Row(
                children: [
                  Expanded(
                    child: _buildServiceCard(
                      title: "manual_draft".tr,
                      subtitle: "manual_sub".tr,
                      icon: Icons.edit_note_rounded,
                      iconBg: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF2563EB),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ManualDraftScreen(email: widget.email, name: widget.name),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildServiceCard(
                      title: "smart_jurisdiction".tr,
                      subtitle: "smart_jurisdiction_sub".tr,
                      icon: Icons.map_rounded,
                      iconBg: const Color(0xFFF0FDFA),
                      iconColor: const Color(0xFF0D9488),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => JurisdictionAssistantScreen(email: widget.email),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildServiceCard(
                      title: "zero_fir".tr,
                      subtitle: "zero_fir_sub".tr,
                      icon: Icons.transfer_within_a_station_rounded,
                      iconBg: const Color(0xFFFFFBEB),
                      iconColor: const Color(0xFFD97706),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ZeroFirScreen(email: widget.email),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildServiceCard(
                      title: "official_portals".tr,
                      subtitle: "official_portals_sub".tr,
                      icon: Icons.public_rounded,
                      iconBg: const Color(0xFFEEF2FF),
                      iconColor: const Color(0xFF4F46E5),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PortalFinderScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildServiceCard(
                      title: "legal_awareness".tr,
                      subtitle: "legal_awareness_sub".tr,
                      icon: Icons.gavel_rounded,
                      iconBg: const Color(0xFFF1F5F9),
                      iconColor: const Color(0xFF0F172A),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LegalAwarenessScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildServiceCard(
                      title: "history".tr,
                      subtitle: "history_sub".tr,
                      icon: Icons.folder_shared_outlined,
                      iconBg: const Color(0xFFF0FDF4),
                      iconColor: const Color(0xFF16A34A),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HistoryScreen(email: widget.email),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildServiceCard(
                      title: "my_profile".tr,
                      subtitle: "Optional KYC & Account",
                      icon: Icons.badge_outlined,
                      iconBg: const Color(0xFFF5F3FF),
                      iconColor: const Color(0xFF7C3AED),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
                          ),
                        ).then((_) => _checkProfileStatus());
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildServiceCard(
                      title: "privacy_controls".tr,
                      subtitle: "privacy_controls_sub".tr,
                      icon: Icons.privacy_tip_rounded,
                      iconBg: const Color(0xFFE0F2FE),
                      iconColor: const Color(0xFF0284C7),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          builder: (ctx) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFFD97706)),
                                  title: const Text("App Security & Locks", style: TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: const Text("PIN, Pattern, Fingerprint & Password"),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SecuritySettingsScreen(email: widget.email, name: widget.name),
                                      ),
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF0284C7)),
                                  title: const Text("Privacy, Consent & Erasure", style: TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: const Text("AI training opt-out, KYC deletion & audit logs"),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PrivacySettingsScreen(email: widget.email),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildServiceCard(
                title: "Emergency SOS",
                subtitle: "Direct Call Police 100 / 112",
                icon: Icons.emergency_rounded,
                iconBg: const Color(0xFFFEF2F2),
                iconColor: const Color(0xFFDC2626),
                borderColor: const Color(0xFFFCA5A5).withValues(alpha: 0.6),
                onTap: () => _callSOS(context),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required VoidCallback onTap,
    Color? borderColor,
  }) {
    return Container(
      height: 138,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
