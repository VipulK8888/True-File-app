import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import 'manual_draft_screen.dart';
import 'chatbot_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _checkProfileStatus();
  }

  Future<void> _checkProfileStatus() async {
    final res = await ApiService.getProfile(widget.email);
    if (res["status"] == "success") {
      final p = res["profile"] as Map;
      final bool complete =
          (p["aadhaar_verified"] == true) && (p["pan_verified"] == true) &&
          (p["aadhaar_id"] ?? "").toString().isNotEmpty &&
          (p["pan_id"] ?? "").toString().isNotEmpty &&
          (p["dob"] ?? "").isNotEmpty && (p["phone"] ?? "").isNotEmpty;
      if (mounted) setState(() => _isProfileComplete = complete);
    } else {
      if (mounted) setState(() => _isProfileComplete = false);
    }
  }

  Future<void> _callSOS(BuildContext context) async {
    final Uri url = Uri.parse('tel:100'); // Central Emergency Number in India
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Action not supported on this device. Please dial 100 manually.")),
        );
      }
    }
  }

  Widget _buildListButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      shadowColor: gradientColors.last.withOpacity(0.3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 36, color: Colors.white),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFF5B82A), // Gold text
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Color(0xFFF5B82A), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 70, // gives the avatar plenty of room on the left
        leading: GestureDetector(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
              ),
            );
            _checkProfileStatus(); // Check for completion badge upon returning
          },
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(left: 12.0),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
                      ],
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.secondary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  if (_isProfileComplete)
                    Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        title: Text("dashboard".tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: "logout".tr,
            onPressed: () => Navigator.pushReplacementNamed(context, "/login"),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
                child: Text(
                  "Welcome, ${widget.name}",
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildListButton(
                    title: "manual_draft".tr,
                    subtitle: "manual_sub".tr,
                    icon: Icons.edit_document,
                    gradientColors: const [Color(0xFF261A05), Color(0xFF0A0A0A)], // Dark Bronze to Black
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ManualDraftScreen(email: widget.email, name: widget.name)),
                    ),
                  ),
                  _buildListButton(
                    title: "ai_draft".tr,
                    subtitle: "ai_sub".tr,
                    icon: Icons.smart_toy,
                    gradientColors: const [Color(0xFF33240A), Color(0xFF140F05)], // Mid Bronze to Deep Bronze
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChatbotScreen(email: widget.email, userName: widget.name)),
                    ),
                  ),
                  _buildListButton(
                    title: "history".tr,
                    subtitle: "history_sub".tr,
                    icon: Icons.history,
                    gradientColors: const [Color(0xFF4D3812), Color(0xFF1A1306)], // Metallic Amber to Bronze
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => HistoryScreen(email: widget.email)),
                    ),
                  ),
                  _buildListButton(
                    title: "sos".tr,
                    subtitle: "sos_sub".tr,
                    icon: Icons.emergency,
                    gradientColors: const [Color(0xFF991B1B), Color(0xFFDC2626)], // Deep Crimson
                    onTap: () => _callSOS(context),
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
