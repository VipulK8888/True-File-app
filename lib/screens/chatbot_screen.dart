import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/api_service.dart';
import 'result_screen.dart';
import '../utils/localization.dart';

class ChatbotScreen extends StatefulWidget {
  final String email;
  final String userName;

  const ChatbotScreen({super.key, required this.email, required this.userName});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with SingleTickerProviderStateMixin {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  // Voice Properties
  final FlutterTts flutterTts = FlutterTts();
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _isMuted = false;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    // Initial greeting from the bot
    _messages.add({
      "role": "model",
      "text": "bot_greeting".tr,
    });

    _initTtsAndSpeak();
  }

  Future<void> _initTtsAndSpeak() async {
    String currentLang = AppLocals.currentLocale.value;
    String ttsLang = "en-IN";
    if (currentLang == "hi") ttsLang = "hi-IN";
    if (currentLang == "mr") ttsLang = "mr-IN";

    await flutterTts.setLanguage(ttsLang);
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.42);

    _speak(_messages.last["text"]!);
  }

  Future<void> _speak(String text) async {
    if (_isMuted) return;
    await flutterTts.setSpeechRate(0.42);
    String cleanText = text.replaceAll(RegExp(r'\*+'), '');
    await flutterTts.speak(cleanText);
  }

  Future<void> _stopSpeaking() async {
    await flutterTts.stop();
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );
      if (available) {
        _stopSpeaking();
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) => setState(() {
            _controller.text = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    flutterTts.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_isLoading) return;
    String text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "text": text});
      _isLoading = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final response = await ApiService.chatWithBot(_messages);

      if (response["status"] == "success" && response["reply"] != null) {
        String replyText = response["reply"];

        final langMatch = RegExp(r'^\[([-a-zA-Z]+)\]\s*').firstMatch(replyText);
        if (langMatch != null) {
          String langCode = langMatch.group(1)!;
          replyText = replyText.substring(langMatch.end).trim();
          await flutterTts.setLanguage(langCode);
        }

        if (replyText.startsWith("[FIR_COMPLETE]")) {
          String finalDescription = replyText.replaceFirst("[FIR_COMPLETE]", "").trim();

          final finalLangMatch = RegExp(r'^\[([-a-zA-Z]+)\]\s*').firstMatch(finalDescription);
          if (finalLangMatch != null) {
            finalDescription = finalDescription.substring(finalLangMatch.end).trim();
          }

          await _stopSpeaking();

          try {
            final genResponse = await ApiService.generateFIR(finalDescription);
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ResultScreen(
                    firText: finalDescription,
                    firData: genResponse["fir_data"] ?? {},
                    description: finalDescription,
                    email: widget.email,
                  ),
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ResultScreen(
                    firText: finalDescription,
                    description: finalDescription,
                    email: widget.email,
                  ),
                ),
              );
            }
          }
          return;
        }

        setState(() {
          _messages.add({"role": "model", "text": replyText});
        });
        _scrollToBottom();
        _speak(replyText);
      } else {
        _showError(response["message"] ?? "Failed to get response");
      }
    } catch (e) {
      _showError("Error connecting to AI: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFF5B82A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFF5B82A).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Color(0xFFF5B82A), size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "ai_assistant_title".tr,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Row(
                  children: const [
                    CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF10B981)),
                    SizedBox(width: 4),
                    Text(
                      "Sec. 173 BNSS • BNS 2023",
                      style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: _isMuted ? Colors.white38 : const Color(0xFFF5B82A),
              size: 22,
            ),
            onPressed: () {
              setState(() {
                _isMuted = !_isMuted;
                if (_isMuted) _stopSpeaking();
              });
            },
            tooltip: 'Toggle Voice Audio',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Chat Messages Area
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["role"] == "user";

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isUser) ...[
                          Container(
                            margin: const EdgeInsets.only(top: 2, right: 8),
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0B0F19),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.smart_toy_rounded, color: Color(0xFFF5B82A), size: 14),
                          ),
                        ],
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isUser ? const Color(0xFF0B0F19) : Colors.white,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
                                bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
                              ),
                              border: Border.all(
                                color: isUser
                                    ? const Color(0xFFF5B82A).withValues(alpha: 0.3)
                                    : const Color(0xFFE2E8F0),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg["text"] ?? "",
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    height: 1.45,
                                    color: isUser ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                                if (!isUser) ...[
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => _speak(msg["text"] ?? ""),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        Icon(Icons.volume_up_outlined, size: 14, color: Color(0xFF94A3B8)),
                                        SizedBox(width: 4),
                                        Text(
                                          "Listen",
                                          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Loading indicator
          if (_isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "AI Assistant is analyzing...",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),

          // Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  // Mic button with pulsing indicator
                  GestureDetector(
                    onTap: _listen,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _isListening
                                ? const Color(0xFFEF4444).withValues(alpha: 0.2 + (_pulseController.value * 0.1))
                                : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                            border: _isListening
                                ? Border.all(color: const Color(0xFFEF4444), width: 2)
                                : null,
                          ),
                          child: Icon(
                            _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                            color: _isListening ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
                            size: 22,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Message Input
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: const TextStyle(fontSize: 14.5, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        hintText: "type_message".tr,
                        hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Send button
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B0F19),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_upward_rounded, color: Color(0xFFF5B82A), size: 20),
                      onPressed: _isLoading ? null : _sendMessage,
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
}
