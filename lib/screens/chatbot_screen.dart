import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/api_service.dart';
import 'result_screen.dart';

class ChatbotScreen extends StatefulWidget {
  final String email;
  final String userName;

  const ChatbotScreen({super.key, required this.email, required this.userName});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // SharedPreferences key for temporary/draft chat
  static const String _kTempChatPrefix = 'sec_temp_chat_draft_';

  // Active Chat State
  String? _currentChatId;
  String _currentTitle = "New Consultation";
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  bool _isLoadingSessionMessages = false;

  // Chat Sessions History (ChatGPT / Gemini style)
  List<Map<String, dynamic>> _chatSessions = [];
  bool _isLoadingSessions = false;
  final TextEditingController _searchHistoryController = TextEditingController();
  String _historySearchQuery = "";

  // Voice Properties (DISABLED/MUTED by default: voice only starts if unmuted by user)
  final FlutterTts flutterTts = FlutterTts();
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _isMuted = true; // Voice is OFF by default; starts only if user taps volume button

  late AnimationController _pulseController;

  static const String _initialEnglishGreeting = 
      "Hello! I am your TrueFile AI Police Assistant.\n\n"
      "Please provide the complete brief of your complaint in one message:\n"
      "1. Date, time, and exact location or nearby landmark.\n"
      "2. What happened, suspect details (appearance, vehicle, weapons), and whether any property was stolen or injuries sustained.\n"
      "3. Complainant's full name and contact phone number.";

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    // Initialize TTS settings without speaking automatically
    _initTts();

    // 1. Immediately restore any local temporary chat so nothing is lost
    _loadTemporaryChat().then((_) {
      // 2. Fetch server sessions & auto-resume if appropriate
      _loadSessions(autoResumeLatest: _messages.length <= 1);
    });
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage("en-IN");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.48);
    // Voice is deliberately NOT started here (starts only if user taps Voice button)
  }

  Future<void> _speak(String text) async {
    if (_isMuted) return;
    String cleanText = text.replaceAll(RegExp(r'\*+'), '');
    cleanText = cleanText.replaceAll(RegExp(r'\[.*?\]'), '').trim();
    if (cleanText.isEmpty) return;

    // Detect if text contains Hindi Devanagari characters (e.g. if user asked for Hindi)
    bool isHindi = RegExp(r'[\u0900-\u097F]').hasMatch(cleanText);
    await flutterTts.setLanguage(isHindi ? "hi-IN" : "en-IN");
    await flutterTts.setSpeechRate(0.48);
    await flutterTts.speak(cleanText);
  }

  Future<void> _stopSpeaking() async {
    await flutterTts.stop();
  }

  void _toggleVoice() {
    setState(() {
      _isMuted = !_isMuted;
      if (_isMuted) {
        _stopSpeaking();
      } else {
        // Speak latest message when user explicitly enables voice
        if (_messages.isNotEmpty && _messages.last["text"] != null) {
          _speak(_messages.last["text"]!);
        }
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              _isMuted ? "Voice playback muted" : "Voice playback unmuted",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        backgroundColor: _isMuted ? const Color(0xFF475569) : const Color(0xFF10B981),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // =============================================================
  // 💾 TEMPORARY CHAT PERSISTENCE (Local Storage)
  // =============================================================
  Future<void> _saveTemporaryChat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _kTempChatPrefix + widget.email.trim().toLowerCase();
      final data = {
        "chat_id": _currentChatId,
        "title": _currentTitle,
        "messages": _messages,
        "timestamp": DateTime.now().toIso8601String(),
      };
      await prefs.setString(key, jsonEncode(data));
    } catch (e) {
      debugPrint("Error saving temporary chat: $e");
    }
  }

  Future<void> _loadTemporaryChat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _kTempChatPrefix + widget.email.trim().toLowerCase();
      final str = prefs.getString(key);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str);
        if (decoded is Map<String, dynamic> && decoded["messages"] != null) {
          final rawMsgs = decoded["messages"] as List;
          if (rawMsgs.isNotEmpty) {
            final List<Map<String, String>> loaded = [];
            for (final m in rawMsgs) {
              loaded.add({
                "role": m["role"]?.toString() ?? "user",
                "text": m["text"]?.toString() ?? "",
              });
            }
            if (mounted && loaded.isNotEmpty) {
              setState(() {
                _currentChatId = decoded["chat_id"]?.toString();
                _currentTitle = decoded["title"]?.toString() ?? "New Consultation";
                _messages.clear();
                _messages.addAll(loaded);
              });
              _scrollToBottom();
              return;
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading temporary chat: $e");
    }

    // Default to clean English initial greeting if no temporary chat was restored
    if (_messages.isEmpty) {
      _initNewChat(initialGreeting: true);
    }
  }

  Future<void> _clearTemporaryChat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _kTempChatPrefix + widget.email.trim().toLowerCase();
      await prefs.remove(key);
    } catch (_) {}
  }

  void _initNewChat({bool initialGreeting = true}) {
    setState(() {
      _currentChatId = null;
      _currentTitle = "New Consultation";
      _messages.clear();
      if (initialGreeting) {
        _messages.add({
          "role": "model",
          "text": _initialEnglishGreeting,
        });
      }
    });
    _saveTemporaryChat();
  }

  Future<void> _loadSessions({bool autoResumeLatest = false}) async {
    setState(() => _isLoadingSessions = true);
    try {
      final res = await ApiService.getChatSessions(widget.email);
      if (res["status"] == "success" && res["sessions"] != null) {
        if (mounted) {
          final sessions = List<Map<String, dynamic>>.from(res["sessions"]);
          setState(() {
            _chatSessions = sessions;
            _isLoadingSessions = false;
          });

          // Auto-resume: if user has a recent session and currently on untouched default greeting
          if (autoResumeLatest && _currentChatId == null && _messages.length <= 1 && sessions.isNotEmpty) {
            final latest = sessions.first;
            final latestId = latest["chat_id"]?.toString();
            final latestTitle = latest["title"]?.toString() ?? "Consultation";
            if (latestId != null && latestId.isNotEmpty) {
              _selectSession(latestId, latestTitle);
            }
          }
        }
      } else {
        if (mounted) setState(() => _isLoadingSessions = false);
      }
    } catch (e) {
      debugPrint("Error loading chat sessions: $e");
      if (mounted) setState(() => _isLoadingSessions = false);
    }
  }

  Future<void> _selectSession(String chatId, String title) async {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    if (_currentChatId == chatId && _messages.length > 1) return;

    setState(() {
      _isLoadingSessionMessages = true;
      _currentChatId = chatId;
      _currentTitle = title;
      _messages.clear();
    });

    try {
      final res = await ApiService.getChatSession(chatId);
      if (res["status"] == "success" && res["session"] != null) {
        final session = res["session"];
        final rawMsgs = session["messages"] as List? ?? [];

        final List<Map<String, String>> loadedMsgs = [];
        for (final m in rawMsgs) {
          loadedMsgs.add({
            "role": m["role"]?.toString() ?? "user",
            "text": m["text"]?.toString() ?? "",
          });
        }

        if (mounted) {
          setState(() {
            _messages.addAll(loadedMsgs);
            _isLoadingSessionMessages = false;
          });
          _saveTemporaryChat();
          _scrollToBottom();
        }
      } else {
        _showError("Failed to load conversation history");
        if (mounted) setState(() => _isLoadingSessionMessages = false);
      }
    } catch (e) {
      _showError("Error connecting to chat history: $e");
      if (mounted) setState(() => _isLoadingSessionMessages = false);
    }
  }

  Future<void> _deleteSession(String chatId, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B0F19),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
        title: const Text(
          "Delete Consultation?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          "Are you sure you want to delete \"$title\"?",
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final res = await ApiService.deleteChatSession(chatId);
      if (res["status"] == "success") {
        if (mounted) {
          setState(() {
            _chatSessions.removeWhere((s) => s["chat_id"] == chatId);
            if (_currentChatId == chatId) {
              _clearTemporaryChat();
              _initNewChat(initialGreeting: true);
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Consultation deleted"),
              backgroundColor: Color(0xFF10B981),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      _showError("Error deleting session: $e");
    }
  }

  Future<void> _renameSession(String chatId, String currentTitle) async {
    final textCtrl = TextEditingController(text: currentTitle);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B0F19),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
        title: const Text(
          "Rename Consultation",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Enter new title...",
            hintStyle: const TextStyle(color: Color(0xFF64748B)),
            filled: true,
            fillColor: const Color(0xFF1E293B),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF5B82A),
              foregroundColor: const Color(0xFF0B0F19),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text("Save", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (newTitle == null || newTitle.isEmpty || newTitle == currentTitle) return;

    try {
      final res = await ApiService.renameChatSession(chatId, newTitle);
      if (res["status"] == "success") {
        if (mounted) {
          setState(() {
            final idx = _chatSessions.indexWhere((s) => s["chat_id"] == chatId);
            if (idx != -1) {
              _chatSessions[idx]["title"] = newTitle;
            }
            if (_currentChatId == chatId) {
              _currentTitle = newTitle;
            }
          });
          _saveTemporaryChat();
        }
      }
    } catch (e) {
      _showError("Error renaming session: $e");
    }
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
    _searchHistoryController.dispose();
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
    _saveTemporaryChat();
    _scrollToBottom();

    try {
      final response = await ApiService.chatWithBot(
        _messages,
        chatId: _currentChatId,
        userEmail: widget.email,
      );

      if (response["status"] == "success" && response["reply"] != null) {
        String replyText = response["reply"];
        final newChatId = response["chat_id"]?.toString();
        final newTitle = response["title"]?.toString();

        if (newChatId != null && newChatId.isNotEmpty) {
          _currentChatId = newChatId;
        }
        if (newTitle != null && newTitle.isNotEmpty) {
          _currentTitle = newTitle;
        }

        // Clean any stray language prefixes like [hi-IN] or [en-IN]
        replyText = replyText.replaceAll(RegExp(r'^\[[-a-zA-Z]+\]\s*'), '').trim();

        // Refresh sessions list in background without interrupting current chat
        _loadSessions(autoResumeLatest: false);

        if (replyText.startsWith("[FIR_COMPLETE]")) {
          String finalDescription = replyText.replaceFirst("[FIR_COMPLETE]", "").trim();
          finalDescription = finalDescription.replaceAll(RegExp(r'^\[[-a-zA-Z]+\]\s*'), '').trim();

          await _stopSpeaking();
          await _clearTemporaryChat();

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
        _saveTemporaryChat();
        _scrollToBottom();

        // Only speak if user explicitly unmuted voice
        if (!_isMuted) {
          _speak(replyText);
        }
      } else {
        _showError(response["message"] ?? "Failed to receive response from AI");
      }
    } catch (e) {
      _showError("AI connection error: $e");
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

  Map<String, List<Map<String, dynamic>>> _groupSessions() {
    final Map<String, List<Map<String, dynamic>>> groups = {
      "Today": [],
      "Yesterday": [],
      "Previous 7 Days": [],
      "Older Consultations": [],
    };

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));

    final filtered = _chatSessions.where((s) {
      if (_historySearchQuery.isEmpty) return true;
      final t = (s["title"] ?? "").toString().toLowerCase();
      final lm = (s["last_message"] ?? "").toString().toLowerCase();
      return t.contains(_historySearchQuery.toLowerCase()) || lm.contains(_historySearchQuery.toLowerCase());
    }).toList();

    for (final s in filtered) {
      DateTime? dt;
      try {
        if (s["updated_at"] != null) {
          dt = DateTime.tryParse(s["updated_at"].toString());
        }
      } catch (_) {}

      if (dt == null) {
        groups["Older Consultations"]!.add(s);
        continue;
      }

      final dateOnly = DateTime(dt.year, dt.month, dt.day);
      if (dateOnly == today) {
        groups["Today"]!.add(s);
      } else if (dateOnly == yesterday) {
        groups["Yesterday"]!.add(s);
      } else if (dateOnly.isAfter(sevenDaysAgo)) {
        groups["Previous 7 Days"]!.add(s);
      } else {
        groups["Older Consultations"]!.add(s);
      }
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final sessionGroups = _groupSessions();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: _buildHistoryDrawer(sessionGroups),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Color(0xFFF5B82A), size: 24),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          tooltip: 'Conversation History',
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    children: const [
                      CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF10B981)),
                      SizedBox(width: 4),
                      Text(
                        "Sec. 173 BNSS • TrueFile AI",
                        style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Quick New Chat Action
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, color: Color(0xFFF5B82A), size: 24),
            tooltip: 'New Chat',
            onPressed: () {
              _clearTemporaryChat();
              _initNewChat(initialGreeting: true);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Started a new conversation"),
                  duration: Duration(milliseconds: 1200),
                  backgroundColor: Color(0xFF0B0F19),
                ),
              );
            },
          ),

          // Audio Mute/Unmute (Clean icon button from previous UI, no arrows)
          IconButton(
            icon: Icon(
              _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: _isMuted ? Colors.white38 : const Color(0xFFF5B82A),
              size: 22,
            ),
            onPressed: _toggleVoice,
            tooltip: 'Toggle Voice Audio',
          ),

          // Options Menu (Rename / Delete)
          if (_currentChatId != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
              color: const Color(0xFF0B0F19),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF1E293B)),
              ),
              onSelected: (val) {
                if (val == "rename") {
                  _renameSession(_currentChatId!, _currentTitle);
                } else if (val == "delete") {
                  _deleteSession(_currentChatId!, _currentTitle);
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: "rename",
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, color: Color(0xFFF5B82A), size: 18),
                      SizedBox(width: 10),
                      Text("Rename", style: TextStyle(color: Colors.white, fontSize: 13.5)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: "delete",
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 18),
                      SizedBox(width: 10),
                      Text("Delete", style: TextStyle(color: Color(0xFFEF4444), fontSize: 13.5)),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Loading session messages indicator
          if (_isLoadingSessionMessages)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              color: const Color(0xFF0B0F19),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Loading conversation history...",
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                ],
              ),
            ),

          // Chat Messages Area
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["role"] == "user";

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.82,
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
                                    height: 1.5,
                                    color: isUser ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                                if (!isUser) ...[
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () {
                                      // Explicitly speaking this individual message on click
                                      String t = msg["text"] ?? "";
                                      String cleanText = t.replaceAll(RegExp(r'\*+'), '');
                                      cleanText = cleanText.replaceAll(RegExp(r'\[.*?\]'), '').trim();
                                      bool isHindi = RegExp(r'[\u0900-\u097F]').hasMatch(cleanText);
                                      flutterTts.setLanguage(isHindi ? "hi-IN" : "en-IN");
                                      flutterTts.setSpeechRate(0.45);
                                      flutterTts.speak(cleanText);
                                    },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        Icon(Icons.volume_up_outlined, size: 14, color: Color(0xFF94A3B8)),
                                        SizedBox(width: 4),
                                        Text(
                                          "सुनें (Listen)",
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
                    "AI assistant is analyzing...",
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

                  // Message Input Field
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: const TextStyle(fontSize: 14.5, color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        hintText: "Describe your complaint or type here...",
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

  // -------------------------------------------------------------
  // 📚 CHAT HISTORY DRAWER (ChatGPT / Gemini style)
  // -------------------------------------------------------------
  Widget _buildHistoryDrawer(Map<String, List<Map<String, dynamic>>> groups) {
    return Drawer(
      backgroundColor: const Color(0xFF0B0F19),
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5B82A).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.smart_toy_rounded, color: Color(0xFFF5B82A), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "TrueFile AI Assistant",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Outfit',
                          ),
                        ),
                        Text(
                          "FIR Consultation History",
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white60, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Start New Chat Button (Prominent, like ChatGPT "+ New Chat")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _clearTemporaryChat();
                  _initNewChat(initialGreeting: true);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFF5B82A).withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.add_rounded, color: Color(0xFFF5B82A), size: 22),
                      SizedBox(width: 12),
                      Text(
                        "Start New Consultation (+ New)",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Search Past Chats
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: TextField(
                controller: _searchHistoryController,
                onChanged: (val) => setState(() => _historySearchQuery = val),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: "Search conversations...",
                  hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 18),
                  suffixIcon: _historySearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, color: Color(0xFF64748B), size: 16),
                          onPressed: () {
                            _searchHistoryController.clear();
                            setState(() => _historySearchQuery = "");
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFF111827),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            const Divider(color: Color(0xFF1E293B), height: 16),

            // Sessions List
            Expanded(
              child: _isLoadingSessions
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2),
                    )
                  : _chatSessions.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF475569), size: 40),
                                SizedBox(height: 12),
                                Text(
                                  "No previous consultations yet.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  "Start talking to the AI assistant to save your chat sessions.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          children: [
                            for (final entry in groups.entries)
                              if (entry.value.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.only(left: 12, top: 12, bottom: 6),
                                  child: Text(
                                    entry.key.toUpperCase(),
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                for (final s in entry.value) _buildSessionItem(s),
                              ],
                          ],
                        ),
            ),

            // Drawer Footer (User Info & Cloud Sync Indicator)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF070B13),
                border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_rounded, color: Color(0xFF10B981), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFFF5B82A), size: 18),
                    tooltip: 'Sync History',
                    onPressed: () => _loadSessions(autoResumeLatest: false),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionItem(Map<String, dynamic> s) {
    final chatId = s["chat_id"]?.toString() ?? "";
    final title = s["title"]?.toString() ?? "Consultation";
    final lastMsg = s["last_message"]?.toString() ?? "";
    final isSelected = _currentChatId == chatId;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF1E293B) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isSelected
            ? Border.all(color: const Color(0xFFF5B82A).withValues(alpha: 0.5), width: 1)
            : null,
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        leading: Icon(
          Icons.chat_bubble_outline_rounded,
          color: isSelected ? const Color(0xFFF5B82A) : const Color(0xFF94A3B8),
          size: 18,
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isSelected ? const Color(0xFFF5B82A) : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13.5,
          ),
        ),
        subtitle: lastMsg.isNotEmpty
            ? Text(
                lastMsg,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
              )
            : null,
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF64748B), size: 18),
          color: const Color(0xFF0B0F19),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFF1E293B)),
          ),
          onSelected: (action) {
            if (action == "rename") {
              _renameSession(chatId, title);
            } else if (action == "delete") {
              _deleteSession(chatId, title);
            }
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(
              value: "rename",
              child: Row(
                children: [
                  Icon(Icons.edit_rounded, color: Color(0xFFF5B82A), size: 16),
                  SizedBox(width: 8),
                  Text("Rename", style: TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
            ),
            const PopupMenuItem(
              value: "delete",
              child: Row(
                children: [
                  Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 16),
                  SizedBox(width: 8),
                  Text("Delete", style: TextStyle(color: Color(0xFFEF4444), fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        onTap: () => _selectSession(chatId, title),
      ),
    );
  }
}
