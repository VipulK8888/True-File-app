import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "https://smart-fir-backend.onrender.com";
  static const String _kAuthTokenKey = 'sec_jwt_auth_token';

  // Custom timeout duration to prevent infinite freezing
  static const Duration _timeout = Duration(seconds: 25);

  static Future<Map<String, String>> _authHeaders({bool jsonContent = true}) async {
    final headers = <String, String>{};
    if (jsonContent) {
      headers["Content-Type"] = "application/json";
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    if (token != null && token.trim().isNotEmpty) {
      headers["Authorization"] = "Bearer ${token.trim()}";
    }
    return headers;
  }

  static Future<void> _persistTokenIfPresent(Map<String, dynamic> decoded) async {
    final tok = decoded["token"];
    if (tok is String && tok.trim().isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAuthTokenKey, tok.trim());
    }
  }

  // Helper method to gracefully handle all HTTP calls
  static Future<Map<String, dynamic>> _handleRequest(Future<http.Response> request) async {
    try {
      final response = await request.timeout(_timeout);

      // Successfully connected to backend
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = Map<String, dynamic>.from(jsonDecode(response.body));
        await _persistTokenIfPresent(decoded);
        return decoded;
      }
      // Server returned a known error code (e.g. 400 Bad Request, 401/403, 500)
      else {
        try {
          final errorBody = jsonDecode(response.body);
          return {
            "status": "error",
            "status_code": response.statusCode,
            "message": errorBody["message"] ?? "Server returned error: ${response.statusCode}",
            if (errorBody is Map && errorBody["re_confirmation_required"] != null)
              "re_confirmation_required": errorBody["re_confirmation_required"],
          };
        } catch (_) {
          return {
            "status": "error",
            "status_code": response.statusCode,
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
  static Future<Map<String, dynamic>> confirmFIR(
    Map<String, dynamic> firData,
    String description,
    String email, {
    PlatformFile? evidenceFile,
    String? draftId,
    int? draftVersion,
    String? declarationReference,
    Map<String, dynamic>? jurisdictionInfo,
  }) async {
    var url = Uri.parse("$baseUrl/confirm_fir");

    if (evidenceFile != null) {
      var request = http.MultipartRequest('POST', url)
        ..fields['description'] = description
        ..fields['email'] = email
        ..fields['fir_data'] = jsonEncode(firData);
      if (draftId != null) request.fields['draft_id'] = draftId;
      if (draftVersion != null) request.fields['draft_version'] = draftVersion.toString();
      if (declarationReference != null) request.fields['declaration_reference'] = declarationReference;
      if (jurisdictionInfo != null) request.fields['jurisdiction_info'] = jsonEncode(jurisdictionInfo);

      if (evidenceFile.bytes != null) {
        request.files.add(http.MultipartFile.fromBytes('evidence', evidenceFile.bytes!, filename: evidenceFile.name));
      } else if (evidenceFile.path != null) {
        request.files.add(await http.MultipartFile.fromPath('evidence', evidenceFile.path!));
      }

      return _handleRequest(() async {
        final streamedResponse = await request.send();
        return await http.Response.fromStream(streamedResponse);
      }());
    } else {
      return _handleRequest(http.post(
        url,
        headers: await _authHeaders(),
        body: jsonEncode({
          "fir_data": firData,
          "description": description,
          "email": email,
          if (draftId != null) "draft_id": draftId,
          if (draftVersion != null) "draft_version": draftVersion,
          if (declarationReference != null) "declaration_reference": declarationReference,
          if (jurisdictionInfo != null) "jurisdiction_info": jurisdictionInfo,
        }),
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
    String? language,
    bool reviseMode = false,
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
    if (language != null && language.isNotEmpty) {
      payload["language"] = language;
    }
    if (reviseMode) {
      payload["revise_mode"] = true;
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

  // =====================================================================
  // 🗺️ PHASE B: SMART JURISDICTION ASSISTANT
  // =====================================================================
  static Future<Map<String, dynamic>> getJurisdictionStates() async {
    final url = Uri.parse("$baseUrl/jurisdiction/states");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> getJurisdictionStations({
    String? state,
    String? district,
    String? cityTown,
    String? query,
  }) async {
    final params = <String, String>{};
    if (state != null && state.isNotEmpty) params['state'] = state;
    if (district != null && district.isNotEmpty) params['district'] = district;
    if (cityTown != null && cityTown.isNotEmpty) params['city_town'] = cityTown;
    if (query != null && query.isNotEmpty) params['q'] = query;
    final uri = Uri.parse("$baseUrl/jurisdiction/stations").replace(queryParameters: params);
    return _handleRequest(http.get(uri, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> checkJurisdiction({
    required Map<String, dynamic> incidentLocation,
    Map<String, dynamic>? currentUserLocation,
    Map<String, dynamic>? reportingStation,
  }) async {
    final url = Uri.parse("$baseUrl/jurisdiction/check");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        "incident_location": incidentLocation,
        if (currentUserLocation != null) "current_user_location": currentUserLocation,
        if (reportingStation != null) "reporting_station": reportingStation,
      }),
    ));
  }

  // =====================================================================
  // 0️⃣ PHASE C: ZERO FIR GUIDE & TRACKER
  // =====================================================================
  static Future<Map<String, dynamic>> getZeroFirGuide() async {
    final url = Uri.parse("$baseUrl/zero-fir/guide");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> getZeroFirRecords() async {
    final url = Uri.parse("$baseUrl/zero-fir/records");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> createZeroFirRecord(Map<String, dynamic> payload) async {
    final url = Uri.parse("$baseUrl/zero-fir/records");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode(payload),
    ));
  }

  static Future<Map<String, dynamic>> updateZeroFirRecord(String recordId, Map<String, dynamic> payload) async {
    final url = Uri.parse("$baseUrl/zero-fir/records/$recordId");
    return _handleRequest(http.put(
      url,
      headers: await _authHeaders(),
      body: jsonEncode(payload),
    ));
  }

  static Future<Map<String, dynamic>> deleteZeroFirRecord(String recordId) async {
    final url = Uri.parse("$baseUrl/zero-fir/records/$recordId");
    return _handleRequest(http.delete(url, headers: await _authHeaders(jsonContent: false)));
  }

  // =====================================================================
  // 🧪 PHASE D: COMPLAINT QUALITY CHECKER & DRAFT VERSIONING
  // =====================================================================
  static Future<Map<String, dynamic>> checkComplaintQuality({
    required String statement,
    String? originalStatement,
    String? translatedText,
    Map<String, dynamic>? structuredData,
  }) async {
    final url = Uri.parse("$baseUrl/complaint/quality-check");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        "statement": statement,
        if (originalStatement != null) "original_statement": originalStatement,
        if (translatedText != null) "translated_text": translatedText,
        if (structuredData != null) "structured_data": structuredData,
      }),
    ));
  }

  static Future<Map<String, dynamic>> saveDraftVersion({
    String? draftId,
    required String content,
    Map<String, dynamic>? structuredData,
    String? originalStatement,
    Map<String, dynamic>? qualityReport,
    bool userApproved = false,
    String changeSummary = '',
  }) async {
    final url = Uri.parse("$baseUrl/complaint/draft-version");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        if (draftId != null && draftId.isNotEmpty) "draft_id": draftId,
        "content": content,
        if (structuredData != null) "structured_data": structuredData,
        if (originalStatement != null) "original_statement": originalStatement,
        if (qualityReport != null) "quality_report": qualityReport,
        "user_approved": userApproved,
        if (changeSummary.isNotEmpty) "change_summary": changeSummary,
      }),
    ));
  }

  static Future<Map<String, dynamic>> getDraftVersions(String draftId) async {
    final url = Uri.parse("$baseUrl/complaint/draft-versions/$draftId");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  // =====================================================================
  // ✍️ PHASE E: CITIZEN ATTESTATION SYSTEM (CAS)
  // =====================================================================
  static Future<Map<String, dynamic>> uploadAttestationRecording({
    required String filePath,
    required String declarationType, // 'audio' | 'video'
    required bool consentGiven,
  }) async {
    final url = Uri.parse("$baseUrl/attestation/upload");
    try {
      final request = http.MultipartRequest('POST', url);
      final headers = await _authHeaders(jsonContent: false);
      request.headers.addAll(headers);
      request.fields['declaration_type'] = declarationType;
      request.fields['consent_given'] = consentGiven ? 'true' : 'false';
      request.files.add(await http.MultipartFile.fromPath('recording', filePath));

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      final decoded = Map<String, dynamic>.from(jsonDecode(response.body));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      return {
        "status": "error",
        "status_code": response.statusCode,
        "message": decoded["message"] ?? "Upload failed (${response.statusCode})",
      };
    } catch (e) {
      return {"status": "error", "message": "Recording upload error: $e"};
    }
  }

  static Future<Map<String, dynamic>> createAttestation({
    required String draftId,
    required int draftVersion,
    required String draftContent,
    Map<String, dynamic>? structuredData,
    required String incidentSummary,
    required String declarationType, // 'text' | 'audio' | 'video'
    String? declarationStatement,
    String? recordingReference,
    required bool consentGiven,
  }) async {
    final url = Uri.parse("$baseUrl/attestation/create");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        "draft_id": draftId,
        "draft_version": draftVersion,
        "draft_content": draftContent,
        if (structuredData != null) "structured_data": structuredData,
        "incident_summary": incidentSummary,
        "declaration_type": declarationType,
        if (declarationStatement != null) "declaration_statement": declarationStatement,
        if (recordingReference != null && recordingReference.isNotEmpty) "recording_reference": recordingReference,
        "consent_given": consentGiven,
      }),
    ));
  }

  static Future<Map<String, dynamic>> getAttestationByDraft(String draftId) async {
    final url = Uri.parse("$baseUrl/attestation/by-draft/$draftId");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> deleteAttestation(String reference) async {
    final url = Uri.parse("$baseUrl/attestation/$reference");
    return _handleRequest(http.delete(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Uint8List?> getAttestationRecordingBytes(String reference) async {
    try {
      final url = Uri.parse("$baseUrl/attestation/$reference/recording");
      final res = await http.get(url, headers: await _authHeaders(jsonContent: false)).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) return res.bodyBytes;
      return null;
    } catch (_) {
      return null;
    }
  }

  // =====================================================================
  // 🌐 PHASE F: OFFICIAL POLICE PORTAL FINDER
  // =====================================================================
  static Future<Map<String, dynamic>> getOfficialPortals({
    String? state,
    String? category,
    String? service,
    String? query,
  }) async {
    final params = <String, String>{};
    if (state != null && state.isNotEmpty) params['state'] = state;
    if (category != null && category.isNotEmpty) params['category'] = category;
    if (service != null && service.isNotEmpty) params['service'] = service;
    if (query != null && query.isNotEmpty) params['q'] = query;
    final uri = Uri.parse("$baseUrl/official-portals").replace(queryParameters: params);
    return _handleRequest(http.get(uri, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> checkPortalHealth(String portalId) async {
    final url = Uri.parse("$baseUrl/official-portals/$portalId/check-health");
    return _handleRequest(http.post(url, headers: await _authHeaders()));
  }

  // =====================================================================
  // ⚖️ PHASE G: LEGAL AWARENESS ENGINE
  // =====================================================================
  static Future<Map<String, dynamic>> getLegalAwareness({String? act, String? topic, String? query}) async {
    final params = <String, String>{};
    if (act != null && act.isNotEmpty) params['act'] = act;
    if (topic != null && topic.isNotEmpty) params['topic'] = topic;
    if (query != null && query.isNotEmpty) params['q'] = query;
    final uri = Uri.parse("$baseUrl/legal-awareness").replace(queryParameters: params);
    return _handleRequest(http.get(uri, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> askLegalAwareness(String question) async {
    final url = Uri.parse("$baseUrl/legal-awareness/ask");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({"question": question}),
    ));
  }

  // =====================================================================
  // 📤 PHASE H: COMPLAINT EXPORT SYSTEM
  // =====================================================================
  static Future<Map<String, dynamic>> exportComplaintPortalFormat({
    required Map<String, dynamic> firData,
    required String description,
    String? draftId,
    String? declarationReference,
    String? email,
  }) async {
    final url = Uri.parse("$baseUrl/complaint/export");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        "format": "portal_ready",
        "fir_data": firData,
        "description": description,
        "include_declaration": true,
        if (draftId != null) "draft_id": draftId,
        if (declarationReference != null) "declaration_reference": declarationReference,
        if (email != null) "email": email,
      }),
    ));
  }

  static Future<Map<String, dynamic>> exportComplaintText({
    required Map<String, dynamic> firData,
    required String description,
    String language = 'en',
    String variant = 'detailed',
    bool includeDeclaration = true,
    bool includeEvidenceIndex = true,
    String? draftId,
    String? declarationReference,
    String? intendedReportingStation,
    String? recommendedStation,
    List<dynamic>? evidenceIndex,
    String? email,
  }) async {
    final url = Uri.parse("$baseUrl/complaint/export");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode({
        "format": "text",
        "language": language,
        "variant": variant,
        "include_declaration": includeDeclaration,
        "include_evidence_index": includeEvidenceIndex,
        "fir_data": firData,
        "description": description,
        if (draftId != null) "draft_id": draftId,
        if (declarationReference != null) "declaration_reference": declarationReference,
        if (intendedReportingStation != null) "intended_reporting_station": intendedReportingStation,
        if (recommendedStation != null) "recommended_station": recommendedStation,
        if (evidenceIndex != null) "evidence_index": evidenceIndex,
        if (email != null) "email": email,
      }),
    ));
  }

  static Future<Uint8List?> exportComplaintPdfBytes({
    required Map<String, dynamic> firData,
    required String description,
    String language = 'en',
    String variant = 'detailed',
    bool includeDeclaration = true,
    bool includeEvidenceIndex = true,
    String? draftId,
    String? declarationReference,
    String? intendedReportingStation,
    String? recommendedStation,
    List<dynamic>? evidenceIndex,
    String? email,
  }) async {
    try {
      final url = Uri.parse("$baseUrl/complaint/export");
      final res = await http.post(
        url,
        headers: await _authHeaders(),
        body: jsonEncode({
          "format": "pdf",
          "language": language,
          "variant": variant,
          "include_declaration": includeDeclaration,
          "include_evidence_index": includeEvidenceIndex,
          "fir_data": firData,
          "description": description,
          if (draftId != null) "draft_id": draftId,
          if (declarationReference != null) "declaration_reference": declarationReference,
          if (intendedReportingStation != null) "intended_reporting_station": intendedReportingStation,
          if (recommendedStation != null) "recommended_station": recommendedStation,
          if (evidenceIndex != null) "evidence_index": evidenceIndex,
          if (email != null) "email": email,
        }),
      ).timeout(const Duration(seconds: 35));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        return res.bodyBytes;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // =====================================================================
  // 🛡️ PHASE I: PRIVACY, CONSENT & ERASURE
  // =====================================================================
  static Future<Map<String, dynamic>> getPrivacyPolicy() async {
    final url = Uri.parse("$baseUrl/privacy/policy");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> getPrivacyConsent() async {
    final url = Uri.parse("$baseUrl/privacy/consent");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> updatePrivacyConsent(Map<String, dynamic> consent) async {
    final url = Uri.parse("$baseUrl/privacy/consent");
    return _handleRequest(http.post(
      url,
      headers: await _authHeaders(),
      body: jsonEncode(consent),
    ));
  }

  static Future<Map<String, dynamic>> getMyAuditLogs({int limit = 50}) async {
    final url = Uri.parse("$baseUrl/privacy/audit-logs?limit=$limit");
    return _handleRequest(http.get(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> deleteOptionalKyc() async {
    final url = Uri.parse("$baseUrl/privacy/kyc");
    return _handleRequest(http.delete(url, headers: await _authHeaders(jsonContent: false)));
  }

  static Future<Map<String, dynamic>> deleteMyAccountAndData() async {
    final url = Uri.parse("$baseUrl/privacy/account");
    return _handleRequest(http.delete(url, headers: await _authHeaders(jsonContent: false)));
  }
}
