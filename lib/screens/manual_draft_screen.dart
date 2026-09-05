import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/api_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/glass_card.dart';
import 'chatbot_screen.dart';
import 'profile_screen.dart';
import '../utils/localization.dart';

class ManualDraftScreen extends StatefulWidget {
  final String email;
  final String name;

  const ManualDraftScreen({
    super.key,
    required this.email,
    required this.name,
  });

  @override
  State<ManualDraftScreen> createState() => _ManualDraftScreenState();
}

class _ManualDraftScreenState extends State<ManualDraftScreen> with SingleTickerProviderStateMixin {
  TextEditingController originalController = TextEditingController();
  TextEditingController englishController = TextEditingController();

  late stt.SpeechToText speech;
  bool isListening = false;
  bool isGenerating = false;

  // Animation controller for mic pulsing effect
  late AnimationController _pulseController;
  bool _isProfileComplete = false;

  @override
  void initState() {
    super.initState();
    speech = stt.SpeechToText();
    _pulseController = AnimationController(
       vsync: this,
       duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _checkProfileStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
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

  // ==============================
  // 🎤 START / STOP LISTENING
  // ==============================
  void toggleListening() async {
    if (!isListening) {
      try {
        bool available = await speech.initialize(
          onError: (val) => print('onError: $val'),
          onStatus: (val) => print('onStatus: $val'),
        );
        if (available) {
          setState(() => isListening = true);
          speech.listen(
            onResult: (result) {
              setState(() {
                originalController.text = result.recognizedWords;
              });
            },
            localeId: "hi_IN", // Force Hindi Recognition
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Speech recognition not available or permission denied.")),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Microphone access is required.")),
        );
      }
    } else {
      speech.stop();
      setState(() => isListening = false);
    }
  }

  // ==============================
  // 🌍 TRANSLATE
  // ==============================
  bool isTranslating = false;

  void translateText() async {
    String text = originalController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter or speak incident details first.")),
      );
      return;
    }
    
    // Stop mic if running to avoid conflicts
    if (isListening) {
      speech.stop();
      setState(() => isListening = false);
    }

    setState(() => isTranslating = true);

    try {
      String translated = await ApiService.translate(text);
      if(mounted){
        setState(() {
          englishController.text = translated;
          isTranslating = false;
        });
      }
    } catch (e) {
       if(mounted){
          setState(() => isTranslating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Translation Failed. Server might be down.")),
          );
       }
    }
  }

  // ==============================
  // 📄 GENERATE FIR
  // ==============================
  void generateFIR() async {
    if (!_isProfileComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please complete your profile and verify your Aadhaar & PAN card before filing an FIR."),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }
    if (englishController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please translate the incident to English first.")),
      );
      return;
    }

    if (isListening) {
      speech.stop();
      setState(() => isListening = false);
    }

    setState(() => isGenerating = true);

    try {
      var response = await ApiService.generateFIR(englishController.text);
      
      if(!mounted) return;
      setState(() => isGenerating = false);

      if (response["fir_draft"] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("FIR generation failed. Check API response.")),
        );
        return;
      }

      Navigator.pushNamed(
        context,
        "/result",
        arguments: {
          "firText": response["fir_draft"],
          "firData": response["fir_data"] ?? {},
          "description": englishController.text,
          "email": widget.email,
        },
      );
    } catch (e) {
      if(!mounted) return;
      setState(() => isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Server Error: Cannot connect to backend.")),
      );
    }
  }

  // ==============================
  // UI
  // ==============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: GestureDetector(
          onTap: () async {
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
              ),
            );
            // Refresh profile status after returning
            _checkProfileStatus();
          },
          child: Padding(
            padding: const EdgeInsets.all(6.0),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.black38, blurRadius: 4, offset: const Offset(0, 2)),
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
        title: Text("manual_title".tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: () {
              Navigator.pushReplacementNamed(context, "/login");
            },
          ),
        ],
      ),
      body: _buildDraftTab(context),
    );
  }

  Widget _buildDraftTab(BuildContext context) {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Welcome Header
            Text(
              "${"welcome_user".tr}, ${widget.name}",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "describe_incident".tr,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),

            // AI Chatbot Banner
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ChatbotScreen(email: widget.email, userName: widget.name)),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.blueAccent, Colors.lightBlue]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.blueAccent.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))
                  ]
                ),
                child: Row(
                  children: [
                    const Icon(Icons.smart_toy, color: Colors.white, size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("not_sure_write".tr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text("chat_with_ai".tr, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text("or".tr, style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold)),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 32),

            // Mic Area
            Center(
              child: GestureDetector(
                onTap: toggleListening,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      padding: EdgeInsets.all(isListening ? 20 + (_pulseController.value * 10) : 20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isListening 
                            ? Colors.red.withOpacity(0.2) 
                            : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isListening ? Colors.red : Theme.of(context).colorScheme.primary,
                          boxShadow: isListening ? [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.5),
                              blurRadius: 20,
                              spreadRadius: _pulseController.value * 10,
                            )
                          ] : null,
                        ),
                        child: Icon(
                          isListening ? Icons.mic : Icons.mic_none,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                isListening ? "listening_tap".tr : "tap_speak".tr,
                style: TextStyle(
                  color: isListening ? Colors.red : Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Text Fields
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                       Expanded(child: Text("incident_desc".tr, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                       ElevatedButton.icon(
                         onPressed: isTranslating ? null : translateText,
                         style: ElevatedButton.styleFrom(
                           backgroundColor: const Color(0xFF0A0A0A), // Solid Black
                           foregroundColor: const Color(0xFFF5B82A), // Gold Text 
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                           elevation: 3,
                           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                         ),
                         icon: isTranslating 
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2)) 
                            : const Icon(Icons.g_translate, size: 18),
                         label: Text("translate_btn".tr, style: const TextStyle(fontWeight: FontWeight.bold)),
                       ),
                     ],
                   ),
                   const SizedBox(height: 12),
                   CustomTextField(
                     controller: originalController,
                     labelText: "type_speak_hint".tr,
                     maxLines: 4,
                   ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text("translated_english".tr, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 12),
                   CustomTextField(
                     controller: englishController,
                     labelText: "translation_hint".tr,
                     maxLines: 4,
                     prefixIcon: Icons.translate,
                   ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            PrimaryButton(
              onPressed: generateFIR,
              text: "generate_fir_draft".tr,
              icon: Icons.article_outlined,
              isLoading: isGenerating,
              backgroundColor: const Color(0xFF10B981), // Emerald green
            ),
            
            const SizedBox(height: 24),
          ],
        ),
      );
  }
}
