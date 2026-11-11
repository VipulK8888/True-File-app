import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class ApiService {
  static const String baseUrl = "https://smart-fir-backend.onrender.com";
  
  // Custom timeout duration to prevent infinite freezing
  static const Duration _timeout = Duration(seconds: 20);

  // Helper method to gracefully handle all HTTP calls
  static Future<Map<String, dynamic>> _handleRequest(Future<http.Response> request) async {
    try {
      final response = await request.timeout(_timeout);

      // Successfully connected to backend
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } 
      // Server returned a known error code (e.g. 400 Bad Request, 500 Internal Server Error)
      else {
        try {
          // Attempt to parse the server's error message
          final errorBody = jsonDecode(response.body);
          return {
             "status": "error", 
             "message": errorBody["message"] ?? "Server returned error: ${response.statusCode}"
          };
        } catch (_) {
          // If the backend crashed and returned a non-JSON HTML page
          return {
             "status": "error", 
             "message": "Server error (${response.statusCode}). Please contact support."
          };
        }
      }
    } on TimeoutException {
      return {"status": "error", "message": "Connection timed out. The server might be asleep or unreachable."};
    } on SocketException {
      return {"status": "error", "message": "No internet connection. Please check your network."};
    } on FormatException {
      return {"status": "error", "message": "Invalid response format from server."};
    } catch (e) {
      return {"status": "error", "message": "An unexpected error occurred: $e"};
    }
  }

  // ==============================
  // 🔐 LOGIN
  // ==============================
  static Future<Map<String, dynamic>> login(String email, String password) async {
    var url = Uri.parse("$baseUrl/login");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "password": password}),
    ));
  }

  // ==============================
  // 📝 REGISTER
  // ==============================
  static Future<Map<String, dynamic>> register(String name, String email, String password) async {
    var url = Uri.parse("$baseUrl/register_user");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "email": email, "password": password}),
    ));
  }

  // ==============================
  // 🔑 UPDATE PASSWORD
  // ==============================
  static Future<Map<String, dynamic>> updatePassword(String email, String oldPassword, String newPassword) async {
    var url = Uri.parse("$baseUrl/update_password");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "old_password": oldPassword, "new_password": newPassword}),
    ));
  }

  // ==============================
  // 🌐 GOOGLE AUTHENTICATION
  // ==============================
  static Future<Map<String, dynamic>> googleAuth({
    required String email,
    required String name,
    String? googleId,
    String? photoUrl,
  }) async {
    var url = Uri.parse("$baseUrl/google_auth");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email.trim().toLowerCase(),
        "name": name.trim(),
        "google_id": googleId ?? "",
        "photo_url": photoUrl ?? "",
      }),
    ));
  }

  // ==============================
  // 🔑 SET GOOGLE ACCOUNT PASSWORD
  // ==============================
  static Future<Map<String, dynamic>> setGooglePassword({
    required String email,
    required String password,
  }) async {
    var url = Uri.parse("$baseUrl/set_google_password");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email.trim().toLowerCase(),
        "password": password.trim(),
      }),
    ));
  }

  // ==============================
  // 🌍 TRANSLATE
  // ==============================
  static Future<String> translate(String text) async {
    var url = Uri.parse("$baseUrl/translate");
    try {
      var result = await _handleRequest(http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"text": text}),
      ));

      if (result["status"] == "error") throw Exception(result["message"]);
      return result["translated_text"] ?? "";
    } catch (e) {
      throw Exception("Translation failed: $e");
    }
  }

  // ==============================
  // 📄 GENERATE FIR
  // ==============================
  static Future<Map<String, dynamic>> generateFIR(String description) async {
    var url = Uri.parse("$baseUrl/generate_fir");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"description": description}),
    ));
  }

  // ==============================
  // ✅ CONFIRM FIR (WITH EVIDENCE)
  // ==============================
  static Future<Map<String, dynamic>> confirmFIR(Map<String, dynamic> firData, String description, String email, {PlatformFile? evidenceFile}) async {
    var url = Uri.parse("$baseUrl/confirm_fir");
    
    if (evidenceFile != null) {
      // Create a multipart request to upload binary evidence
      var request = http.MultipartRequest('POST', url)
         ..fields['description'] = description
         ..fields['email'] = email
         ..fields['fir_data'] = jsonEncode(firData);
         
      // For cross-platform (especially Web), PlatformFile contains raw bytes
      if (evidenceFile.bytes != null) {
         request.files.add(http.MultipartFile.fromBytes('evidence', evidenceFile.bytes!, filename: evidenceFile.name));
      } else if (evidenceFile.path != null) {
         request.files.add(await http.MultipartFile.fromPath('evidence', evidenceFile.path!));
      }
      
      // Wrap it in _handleRequest by providing a Future<Response>
      return _handleRequest(() async {
        final streamedResponse = await request.send();
        return await http.Response.fromStream(streamedResponse);
      }());
    } else {
      // Normal JSON payload
      return _handleRequest(http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"fir_data": firData, "description": description, "email": email}),
      ));
    }
  }

  // ==============================
  // 📜 GUEST HISTORY
  // ==============================
  static Future<List<dynamic>> getMyFIRs(String email) async {
    var url = Uri.parse("$baseUrl/get_my_firs/$email");
    try {
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch(e) {
      return [];
    }
  }

  // ==============================
  // 📜 GET ALL FIRs (ADMIN)
  // ==============================
  static Future<List<dynamic>> getAllFIRs() async {
    var url = Uri.parse("$baseUrl/get_all_firs");
     try {
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch(e) {
      return [];
    }
  }

  // ==============================
  // 👮 UPDATE FIR STATUS (ADMIN)
  // ==============================
  static Future<Map<String, dynamic>> updateFirStatus(String firId, String status) async {
    var url = Uri.parse("$baseUrl/update_fir_status");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"fir_id": firId, "status": status}),
    ));
  }

  // ==============================
  // 🤖 CHAT WITH AI BOT (PERSISTENT SESSIONS)
  // ==============================
  static Future<Map<String, dynamic>> chatWithBot(
    List<Map<String, String>> messages, {
    String? chatId,
    String? userEmail,
  }) async {
    var url = Uri.parse("$baseUrl/chat");
    final Map<String, dynamic> payload = {
      "messages": messages,
    };
    if (chatId != null && chatId.isNotEmpty) {
      payload["chat_id"] = chatId;
    }
    if (userEmail != null && userEmail.isNotEmpty) {
      payload["user_email"] = userEmail.trim().toLowerCase();
    }
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(payload),
    ));
  }

  static Future<Map<String, dynamic>> getChatSessions(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    var url = Uri.parse("$baseUrl/chat/sessions/$cleanEmail");
    return _handleRequest(http.get(url));
  }

  static Future<Map<String, dynamic>> getChatSession(String chatId) async {
    var url = Uri.parse("$baseUrl/chat/session/$chatId");
    return _handleRequest(http.get(url));
  }

  static Future<Map<String, dynamic>> deleteChatSession(String chatId) async {
    var url = Uri.parse("$baseUrl/chat/session/$chatId");
    return _handleRequest(http.delete(url));
  }

  static Future<Map<String, dynamic>> renameChatSession(String chatId, String newTitle) async {
    var url = Uri.parse("$baseUrl/chat/session/$chatId/rename");
    return _handleRequest(http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"title": newTitle.trim()}),
    ));
  }

  // ==============================
  // 📥 PDF URL
  // ==============================
  static String getPdfUrl(String firId) {
    return "$baseUrl/pdfs/$firId.pdf";
  }

  // ==============================
  // 👤 SAVE USER PROFILE
  // ==============================
  static Future<Map<String, dynamic>> saveProfile({
    required String email,
    required String name,
    required String dob,
    required String phone,
    PlatformFile? aadhaarFile,
    PlatformFile? panFile,
  }) async {
    final url = Uri.parse("$baseUrl/save_profile");
    try {
      var request = http.MultipartRequest("POST", url);
      request.fields["email"] = email;
      request.fields["name"] = name;
      request.fields["dob"] = dob;
      request.fields["phone"] = phone;

      if (aadhaarFile != null) {
        final bytes = aadhaarFile.bytes ?? await File(aadhaarFile.path!).readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          "aadhaar_image", bytes,
          filename: aadhaarFile.name,
        ));
      }

      if (panFile != null) {
        final bytes = panFile.bytes ?? await File(panFile.path!).readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          "pan_image", bytes,
          filename: panFile.name,
        ));
      }

      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        return {"status": "error", "message": "Failed to upload: ${response.statusCode}"};
      }
    } on SocketException {
      return {"status": "error", "message": "Network error. Please check your connection."};
    } catch (e) {
      return {"status": "error", "message": "Upload error: $e"};
    }
  }

  // ==============================
  // 👤 GET USER PROFILE
  // ==============================
  static Future<Map<String, dynamic>> getProfile(String email) async {
    final url = Uri.parse("$baseUrl/get_profile/$email");
    return _handleRequest(http.get(url).timeout(_timeout));
  }

  // ==============================
  // 🔄 ASYNC POLLING FOR VERIFICATION
  // ==============================
  static Future<Map<String, dynamic>> checkVerificationStatus(String jobId) async {
    final url = Uri.parse('$baseUrl/verification_status/$jobId');
    return _handleRequest(http.get(url).timeout(_timeout));
  }

  // ==============================
  // 📸 UPLOAD PROFILE IMAGE
  // ==============================
  static Future<Map<String, dynamic>> uploadProfileImage({
    required String email,
    required String imageBase64,
  }) async {
    final url = Uri.parse("$baseUrl/upload_profile_image");
    return _handleRequest(
      http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "image": imageBase64,
        }),
      ).timeout(_timeout),
    );
  }

  // ==============================
  // 🔒 SYNC SECURITY SETTINGS TO BACKEND (DATABASE PERSISTENCE)
  // ==============================
  static Future<Map<String, dynamic>> updateSecuritySettings({
    required String email,
    required Map<String, dynamic> settings,
  }) async {
    final url = Uri.parse("$baseUrl/update_security_settings");
    return _handleRequest(
      http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "security_settings": settings,
        }),
      ).timeout(_timeout),
    );
  }

  static Future<Map<String, dynamic>> getSecuritySettings(String email) async {
    final url = Uri.parse("$baseUrl/get_security_settings/$email");
    return _handleRequest(http.get(url).timeout(_timeout));
  }
}
