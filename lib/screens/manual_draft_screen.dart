import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/api_service.dart';
import '../widgets/primary_button.dart';
import '../widgets/glass_card.dart';
import 'profile_screen.dart';
import 'incident_summary_screen.dart';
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
  final TextEditingController originalController = TextEditingController();
  final TextEditingController englishController = TextEditingController();

  late stt.SpeechToText speech;
  bool isListening = false;
  bool isGenerating = false;
  bool isTranslating = false;

  late AnimationController _pulseController;
  bool _isProfileComplete = false;

  @override
  void initState() {
    super.initState();
    speech = stt.SpeechToText();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _checkProfileStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    originalController.dispose();
    englishController.dispose();
    super.dispose();
  }

  Future<void> _checkProfileStatus() async {
    final res = await ApiService.getProfile(widget.email);
    if (!mounted) return;
    if (res["status"] == "success") {
      final p = res["profile"] as Map;
      final bool complete =
          (p["aadhaar_verified"] == true) && (p["pan_verified"] == true) &&
          (p["aadhaar_id"] ?? "").toString().isNotEmpty &&
          (p["pan_id"] ?? "").toString().isNotEmpty &&
          (p["dob"] ?? "").isNotEmpty && (p["phone"] ?? "").isNotEmpty;
      setState(() => _isProfileComplete = complete);
    } else {
      setState(() => _isProfileComplete = false);
    }
  }

  void toggleListening() async {
    if (!isListening) {
      try {
        bool available = await speech.initialize(
          onStatus: (val) {
            if (val == 'done' || val == 'notListening') {
              if (mounted) setState(() => isListening = false);
            }
          },
        );
        if (available) {
          if (!mounted) return;
          setState(() => isListening = true);
          speech.listen(
            onResult: (result) {
              if (!mounted) return;
              setState(() {
                originalController.text = result.recognizedWords;
              });
            },
            localeId: "hi_IN",
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Microphone access is unavailable or denied."),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Microphone access is required for dictation."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    } else {
      speech.stop();
      setState(() => isListening = false);
    }
  }

  void translateText() async {
    String text = originalController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter or dictate incident details first."),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      return;
    }

    if (isListening) {
      speech.stop();
      setState(() => isListening = false);
    }

    setState(() => isTranslating = true);

    try {
      String translated = await ApiService.translate(text);
      if (mounted) {
        setState(() {
          englishController.text = translated;
          isTranslating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isTranslating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Translation failed. Please check network connection."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  void generateFIR() async {
    if (englishController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please translate the incident statement to English first."),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      return;
    }

    if (isListening) {
      speech.stop();
      setState(() => isListening = false);
    }

    setState(() => isGenerating = true);

    try {
      var response = await ApiService.generateFIR(englishController.text.trim());

      if (!mounted) return;
      if (response["fir_draft"] == null) {
        setState(() => isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Complaint draft generation failed. Please try again."),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
        return;
      }

      final englishText = englishController.text.trim();
      final origStmt = originalController.text.trim().isNotEmpty
          ? originalController.text.trim()
          : englishText;
      final extractedData = Map<String, dynamic>.from(response["fir_data"] ?? {});

      // Quality Check + Branch Classification runs silently in background (Req 4 & 5)
      Map<String, dynamic>? qualityReport;
      Map<String, dynamic>? classification;
      try {
        final qRes = await ApiService.checkComplaintQuality(
          statement: englishText,
          originalStatement: origStmt,
          translatedText: englishText,
          structuredData: extractedData,
        );
        if (qRes["quality_report"] is Map) {
          qualityReport = Map<String, dynamic>.from(qRes["quality_report"]);
        }
        if (qRes["classification"] is Map) {
          classification = Map<String, dynamic>.from(qRes["classification"]);
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() => isGenerating = false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => IncidentSummaryScreen(
            draftText: englishText,
            originalStatement: origStmt,
            firData: extractedData,
            qualityReport: qualityReport,
            classification: classification,
            email: widget.email,
            userName: widget.name,
            canPopToChatbot: false,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Server Error: Unable to process complaint draft."),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "manual_title".tr,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
            color: Color(0xFFF5B82A),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step Instruction Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5B82A).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.description_outlined, color: Color(0xFF0F172A), size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Step-by-Step Manual Filing",
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Dictate or type what occurred. AI preserves your original words and prepares a structured draft under BNS/BNSS 2023 without requiring mandatory KYC.",
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(height: 6),
                          if (!_isProfileComplete)
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProfileScreen(email: widget.email, name: widget.name),
                                  ),
                                ).then((_) => _checkProfileStatus());
                              },
                              child: const Text(
                                "Optional: Add Profile KYC anytime →",
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFB45309)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Step 1: Input in Native Language
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            CircleAvatar(
                              radius: 11,
                              backgroundColor: Color(0xFF0B0F19),
                              child: Text(
                                "1",
                                style: TextStyle(color: Color(0xFFF5B82A), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Incident Statement",
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        // Voice dictation toggle
                        GestureDetector(
                          onTap: toggleListening,
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: isListening
                                      ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isListening ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                                      size: 15,
                                      color: isListening ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isListening ? "Listening..." : "Dictate",
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isListening ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: originalController,
                      maxLines: 5,
                      style: const TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        hintText: "type_speak_hint".tr,
                        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFF5B82A), width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: isTranslating ? null : translateText,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0B0F19),
                          foregroundColor: const Color(0xFFF5B82A),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          elevation: 0,
                        ),
                        icon: isTranslating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2),
                              )
                            : const Icon(Icons.translate_rounded, size: 16),
                        label: Text(
                          isTranslating ? "Translating..." : "translate_btn".tr,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Step 2: English Translation
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: Color(0xFF0B0F19),
                          child: Text(
                            "2",
                            style: TextStyle(color: Color(0xFFF5B82A), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          "Legal English Representation",
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: englishController,
                      maxLines: 5,
                      style: const TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        hintText: "translation_hint".tr,
                        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFF5B82A), width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Step 3: Generate Action
              PrimaryButton(
                onPressed: generateFIR,
                text: "generate_fir_draft".tr,
                icon: Icons.assignment_outlined,
                isLoading: isGenerating,
                backgroundColor: const Color(0xFF10B981), // Emerald Green
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
