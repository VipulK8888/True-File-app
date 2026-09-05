import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:smart_fir_ui/services/api_service.dart';
import 'package:smart_fir_ui/screens/result_screen.dart';
import '../utils/localization.dart';

class ChatbotScreen extends StatefulWidget {
  final String email;
  final String userName;

  const ChatbotScreen({super.key, required this.email, required this.userName});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  // Voice Properties
  final FlutterTts flutterTts = FlutterTts();
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    // Initial greeting from the bot
    _messages.add({
      "role": "model",
      "text": "bot_greeting".tr
    });
    
    _initTtsAndSpeak();
  }

  Future<void> _initTtsAndSpeak() async {
    String currentLang = AppLocals.currentLocale.value;
    String ttsLang = "en-IN";
    if (currentLang == "hi") ttsLang = "hi-IN";
    if (currentLang == "mr") ttsLang = "mr-IN";

    await flutterTts.setLanguage(ttsLang); // Indian English, Hindi, or Marathi
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.4); // Slower, more natural speed
    
    _speak(_messages.last["text"]!);
  }

  Future<void> _speak(String text) async {
    if (_isMuted) return;
    // Ensure speech rate is correct just before speaking
    await flutterTts.setSpeechRate(0.4);
    // Clean text for speech (remove asterisks or markdown artifacts)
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
            // Optionally auto-send when they stop speaking:
            // if (_controller.text.isNotEmpty) _sendMessage();
          }
        },
        onError: (val) => print('onError: $val'),
      );
      if (available) {
        // Stop any current AI speech so it doesn't hear itself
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
    if (_isLoading) return; // Prevent spamming / rate limiting
    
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
        
        // Extract dynamically generated language code if present (e.g. [hi-IN])
        final langMatch = RegExp(r'^\[([-a-zA-Z]+)\]\s*').firstMatch(replyText);
        if (langMatch != null) {
          String langCode = langMatch.group(1)!;
          replyText = replyText.substring(langMatch.end).trim();
          await flutterTts.setLanguage(langCode);
        }

        // Check for the completion trigger from Gemini
        if (replyText.startsWith("[FIR_COMPLETE]")) {
          String finalDescription = replyText.replaceFirst("[FIR_COMPLETE]", "").trim();
          
          // Re-extract language code just in case it came after the complete tag instead
          final finalLangMatch = RegExp(r'^\[([-a-zA-Z]+)\]\s*').firstMatch(finalDescription);
          if (finalLangMatch != null) {
            finalDescription = finalDescription.substring(finalLangMatch.end).trim();
          }

          await _stopSpeaking(); // Stop any speech on transition
          
          try {
            // Call generateFIR just to extract the NLP firData payload
            final genResponse = await ApiService.generateFIR(finalDescription);
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ResultScreen(
                    firText: finalDescription, // We use the Gemini text, not the hardcoded backend text
                    firData: genResponse["fir_data"] ?? {},
                    description: finalDescription,
                    email: widget.email,
                  ),
                ),
              );
            }
          } catch (e) {
            // Fallback if backend parsing fails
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
        _speak(replyText); // Read AI reply aloud
      } else {
        _showError(response["message"] ?? "Failed to get response");
      }
    } catch (e) {
      _showError("Error connecting to AI: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("ai_assistant_title".tr),
        backgroundColor: const Color(0xFF0A0A0A), // Black
        actions: [
          IconButton(
            icon: Icon(
              _isMuted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isMuted = !_isMuted;
                if (_isMuted) _stopSpeaking();
              });
            },
            tooltip: 'Toggle AI Voice',
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["role"] == "user";

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF261A05) : const Color(0xFF140F05), // Brown-Black
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                        bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                      ),
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Text(
                      msg["text"] ?? "",
                      style: const TextStyle(fontSize: 15, height: 1.4, color: Colors.white),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 5,
                )
              ],
            ),
            child: Row(
              children: [
                // Mic button
                GestureDetector(
                  onTap: _listen,
                  child: CircleAvatar(
                    backgroundColor: _isListening ? Colors.red : Colors.grey[200],
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? Colors.white : const Color(0xFFF5B82A), // Gold
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: "type_message".tr,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFF261A05), // Brown-Black
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Color(0xFFF5B82A)), // Gold
                    onPressed: _isLoading ? null : _sendMessage,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
