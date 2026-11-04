import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'face_biometric_service.dart';

enum SecurityLockType {
  none,
  pin,
  pattern,
}

class SecurityService {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  // Keys prefixes for SharedPreferences
  static const String _kPinPrefix = 'sec_pin_hash_';
  static const String _kPatternPrefix = 'sec_pattern_hash_';
  static const String _kFingerprintPrefix = 'sec_fp_enabled_';
  static const String _kFaceLockPrefix = 'sec_face_enabled_';
  static const String _kFaceTemplatePrefix = 'sec_face_template_';
  static const String _kLockTypePrefix = 'sec_lock_type_';
  static const String _kSetupDonePrefix = 'sec_setup_done_';
  static const String _kLastEmailKey = 'sec_last_active_email';
  static const String _kLoggedInKey = 'sec_is_logged_in';
  static const String _kUserNameKey = 'sec_user_name';
  static const String _kUserRoleKey = 'sec_user_role';
  static const String _kAuthMethodKey = 'sec_auth_method';
  static const String _kProfileImagePrefix = 'sec_profile_img_';

  /// Live notifier for profile image changes across the app
  static final ValueNotifier<String?> profileImageNotifier = ValueNotifier<String?>(null);

  static Future<void> saveProfileImage(String email, String imageBase64) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.setString(_kProfileImagePrefix + cleanEmail, imageBase64);
    profileImageNotifier.value = imageBase64;
  }

  static Future<String?> getProfileImage(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final img = prefs.getString(_kProfileImagePrefix + cleanEmail);
    if (img != null && profileImageNotifier.value != img) {
      profileImageNotifier.value = img;
    }
    return img;
  }

  static Future<void> removeProfileImage(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.remove(_kProfileImagePrefix + cleanEmail);
    profileImageNotifier.value = null;
  }

  // ==================================================
  // 🔐 HASHING (SHA-256 with Salt)
  // ==================================================
  static String _hashWithSalt(String input, String salt) {
    final bytes = utf8.encode('$salt:truefile_sec_salt_9982:$input');
    return sha256.convert(bytes).toString();
  }

  // ==================================================
  // 👤 SESSION & PERSISTENT LOGIN MANAGEMENT
  // ==================================================
  static Future<void> saveUserSession({
    required String email,
    required String name,
    required String role,
    String authMethod = 'email',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.setBool(_kLoggedInKey, true);
    await prefs.setString(_kLastEmailKey, cleanEmail);
    await prefs.setString(_kUserNameKey, name.trim());
    await prefs.setString(_kUserRoleKey, role.trim());
    await prefs.setString(_kAuthMethodKey, authMethod);
  }

  static Future<bool> isUserLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_kLoggedInKey) ?? false;
    final email = prefs.getString(_kLastEmailKey);
    return loggedIn && email != null && email.isNotEmpty;
  }

  static Future<Map<String, String>?> getUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_kLastEmailKey);
    if (email == null || email.isEmpty) return null;
    return {
      'email': email,
      'name': prefs.getString(_kUserNameKey) ?? 'User',
      'role': prefs.getString(_kUserRoleKey) ?? 'user',
      'auth_method': prefs.getString(_kAuthMethodKey) ?? 'email',
    };
  }

  static Future<void> clearUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedInKey, false);
    // We intentionally keep _kLastEmailKey for quick biometrics if desired,
    // but clear the active session flag.
  }

  static Future<void> setLastActiveEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastEmailKey, email.trim().toLowerCase());
  }

  static Future<String?> getLastActiveEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLastEmailKey);
  }

  static Future<void> clearLastActiveEmail() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLastEmailKey);
    await prefs.remove(_kLoggedInKey);
  }

  // ==================================================
  // 🔢 PIN LOCK MANAGEMENT
  // ==================================================
  static Future<bool> isPinSet(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _kPinPrefix + email.trim().toLowerCase();
    return prefs.containsKey(key) && (prefs.getString(key)?.isNotEmpty ?? false);
  }

  static Future<void> setPin(String email, String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final hashed = _hashWithSalt(pin.trim(), cleanEmail);
    await prefs.setString(_kPinPrefix + cleanEmail, hashed);
    await prefs.setString(_kLockTypePrefix + cleanEmail, 'pin');
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  static Future<bool> verifyPin(String email, String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final storedHash = prefs.getString(_kPinPrefix + cleanEmail);
    if (storedHash == null) return false;
    final testHash = _hashWithSalt(pin.trim(), cleanEmail);
    return storedHash == testHash;
  }

  static Future<void> removePin(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.remove(_kPinPrefix + cleanEmail);

    // If active lock was PIN, fallback to pattern if set, else none
    if (prefs.getString(_kLockTypePrefix + cleanEmail) == 'pin') {
      if (await isPatternSet(cleanEmail)) {
        await prefs.setString(_kLockTypePrefix + cleanEmail, 'pattern');
      } else {
        await prefs.remove(_kLockTypePrefix + cleanEmail);
      }
    }
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  // ==================================================
  // 🔲 PATTERN LOCK MANAGEMENT
  // Pattern represented as comma-separated node indices e.g. "0,1,2,5,8"
  // ==================================================
  static Future<bool> isPatternSet(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _kPatternPrefix + email.trim().toLowerCase();
    return prefs.containsKey(key) && (prefs.getString(key)?.isNotEmpty ?? false);
  }

  static Future<void> setPattern(String email, List<int> pattern) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final patternStr = pattern.join(',');
    final hashed = _hashWithSalt(patternStr, cleanEmail);
    await prefs.setString(_kPatternPrefix + cleanEmail, hashed);
    // If no lock type set, default to pattern
    if (!prefs.containsKey(_kLockTypePrefix + cleanEmail)) {
      await prefs.setString(_kLockTypePrefix + cleanEmail, 'pattern');
    }
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  static Future<bool> verifyPattern(String email, List<int> pattern) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final storedHash = prefs.getString(_kPatternPrefix + cleanEmail);
    if (storedHash == null) return false;
    final testHash = _hashWithSalt(pattern.join(','), cleanEmail);
    return storedHash == testHash;
  }

  static Future<void> removePattern(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.remove(_kPatternPrefix + cleanEmail);

    if (prefs.getString(_kLockTypePrefix + cleanEmail) == 'pattern') {
      if (await isPinSet(cleanEmail)) {
        await prefs.setString(_kLockTypePrefix + cleanEmail, 'pin');
      } else {
        await prefs.remove(_kLockTypePrefix + cleanEmail);
      }
    }
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  // ==================================================
  // 🎯 ACTIVE PRIMARY LOCK TYPE (PIN / PATTERN)
  // ==================================================
  static Future<SecurityLockType> getActiveLockType(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final type = prefs.getString(_kLockTypePrefix + cleanEmail);

    if (type == 'pin' && await isPinSet(cleanEmail)) {
      return SecurityLockType.pin;
    }
    if (type == 'pattern' && await isPatternSet(cleanEmail)) {
      return SecurityLockType.pattern;
    }
    if (await isPinSet(cleanEmail)) {
      return SecurityLockType.pin;
    }
    if (await isPatternSet(cleanEmail)) {
      return SecurityLockType.pattern;
    }
    return SecurityLockType.none;
  }

  static Future<void> setActiveLockType(String email, SecurityLockType type) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    if (type == SecurityLockType.pin) {
      await prefs.setString(_kLockTypePrefix + cleanEmail, 'pin');
    } else if (type == SecurityLockType.pattern) {
      await prefs.setString(_kLockTypePrefix + cleanEmail, 'pattern');
    } else {
      await prefs.remove(_kLockTypePrefix + cleanEmail);
    }
  }

  // ==================================================
  // 🧬 BIOMETRICS (HARDWARE & ENROLLMENT CHECKS)
  // ==================================================
  static Future<bool> isBiometricsSupported() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (e) {
      debugPrint('Biometrics support check error: $e');
      return false;
    }
  }

  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('Get available biometrics error: $e');
      return [];
    }
  }

  static Future<bool> hasFingerprintHardware() async {
    try {
      if (!await isBiometricsSupported()) return false;
      final available = await getAvailableBiometrics();
      return available.contains(BiometricType.fingerprint) ||
          available.contains(BiometricType.strong) ||
          available.contains(BiometricType.weak);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasFaceHardware() async {
    // Face lock is supported on mobile devices via camera or biometric sensors
    return true;
  }

  static Future<bool> isFingerprintEnabled(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kFingerprintPrefix + email.trim().toLowerCase()) ?? false;
  }

  static Future<void> setFingerprintEnabled(String email, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.setBool(_kFingerprintPrefix + cleanEmail, enabled);
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  static Future<bool> isFaceLockEnabled(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kFaceLockPrefix + email.trim().toLowerCase()) ?? false;
  }

  static Future<void> setFaceLockEnabled(String email, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.setBool(_kFaceLockPrefix + cleanEmail, enabled);
    if (!enabled) {
      // Clear face template locally when Face Lock is turned off
      await prefs.remove(_kFaceTemplatePrefix + cleanEmail);
      debugPrint("🗑️ Cleared local face template for $cleanEmail because Face Lock was toggled OFF");
    }
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  // ==================================================
  // 👤 REAL FACE BIOMETRIC TEMPLATE MANAGEMENT
  // ==================================================
  static Future<void> saveFaceTemplate(String email, dynamic template) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    String encoded;
    if (template is MultiPoseFaceTemplate) {
      encoded = FaceBiometricService.encodeTemplate(template);
    } else if (template is List<double>) {
      encoded = FaceBiometricService.encodeTemplate(MultiPoseFaceTemplate.fromFlatList(template));
    } else if (template is String) {
      encoded = template;
    } else {
      encoded = jsonEncode(template);
    }
    await prefs.setString(_kFaceTemplatePrefix + cleanEmail, encoded);
    await prefs.setBool(_kFaceLockPrefix + cleanEmail, true);
    await syncSecuritySettingsToBackend(cleanEmail);
    debugPrint("✅ Saved new face template & enabled Face Lock for $cleanEmail");
  }

  static Future<void> clearFaceTemplate(String email) async {
    await setFaceLockEnabled(email, false);
  }

  static Future<dynamic> getFaceTemplate(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final str = prefs.getString(_kFaceTemplatePrefix + cleanEmail);
    return FaceBiometricService.decodeTemplate(str);
  }

  static Future<bool> verifyFaceBiometric(String email, dynamic scannedDescriptor) async {
    final registered = await getFaceTemplate(email);
    if (registered == null) {
      debugPrint("No registered face template found on device for $email");
      return false;
    }

    if (scannedDescriptor is DualFaceDescriptor) {
      final res = FaceBiometricService.verifyDualMatch(scannedDescriptor, registered);
      return res.isMatch;
    } else if (scannedDescriptor is List<double>) {
      final res = FaceBiometricService.verifyDualMatch(
        DualFaceDescriptor(
          success: true,
          embedding192: scannedDescriptor.length == 192 ? scannedDescriptor : null,
          descriptor481: scannedDescriptor.length >= 481 ? scannedDescriptor : null,
        ),
        registered,
      );
      return res.isMatch;
    }
    return false;
  }

  // ==================================================
  // 🔐 BIOMETRIC AUTHENTICATION EXECUTION
  // ==================================================
  static Future<bool> authenticateWithBiometrics({
    String reason = 'Please authenticate to unlock TrueFile',
    bool biometricOnly = false,
  }) async {
    try {
      if (!await isBiometricsSupported()) return false;

      final didAuth = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: false,
        persistAcrossBackgrounding: true,
      );
      return didAuth;
    } catch (e) {
      debugPrint('Biometric authentication failed: $e');
      return false;
    }
  }

  // ==================================================
  // 🛡️ GENERAL SECURITY STATE & DB PERSISTENCE
  // ==================================================
  static Future<bool> isAnyLockEnabled(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return false;

    final pinSet = await isPinSet(cleanEmail);
    final patternSet = await isPatternSet(cleanEmail);
    final fpEnabled = await isFingerprintEnabled(cleanEmail);
    final faceEnabled = await isFaceLockEnabled(cleanEmail);

    return pinSet || patternSet || fpEnabled || faceEnabled;
  }

  static Future<bool> hasCompletedSecuritySetup(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSetupDonePrefix + email.trim().toLowerCase()) ?? false;
  }

  static Future<void> setCompletedSecuritySetup(String email, bool done) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    await prefs.setBool(_kSetupDonePrefix + cleanEmail, done);
    await syncSecuritySettingsToBackend(cleanEmail);
  }

  /// Sync all user security credentials to MongoDB (cloud persistence across app deletion)
  static Future<void> syncSecuritySettingsToBackend(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    final pinHash = prefs.getString(_kPinPrefix + cleanEmail);
    final patternHash = prefs.getString(_kPatternPrefix + cleanEmail);
    final fpEnabled = prefs.getBool(_kFingerprintPrefix + cleanEmail) ?? false;
    final faceEnabled = prefs.getBool(_kFaceLockPrefix + cleanEmail) ?? false;
    // When face lock is OFF, template must be null to clear from backend database
    final faceTemplate = faceEnabled ? prefs.getString(_kFaceTemplatePrefix + cleanEmail) : null;
    final lockType = prefs.getString(_kLockTypePrefix + cleanEmail) ?? 'none';
    final setupDone = prefs.getBool(_kSetupDonePrefix + cleanEmail) ?? false;

    final settings = <String, dynamic>{
      'pin_hash': pinHash,
      'pattern_hash': patternHash,
      'fingerprint_enabled': fpEnabled,
      'face_lock_enabled': faceEnabled,
      'face_template': faceTemplate,
      'lock_type': lockType,
      'setup_done': setupDone,
    };

    ApiService.updateSecuritySettings(email: cleanEmail, settings: settings).then((res) {
      debugPrint("✅ Synced security settings to backend DB: ${res['status']} (Face: $faceEnabled, Template: ${faceTemplate != null})");
    }).catchError((e) {
      debugPrint("Note: Security settings sync pending internet: $e");
    });
  }

  /// Restore user security credentials from MongoDB after app reinstall or fresh login
  static Future<void> restoreSecuritySettingsFromBackend(String email, Map<String, dynamic>? settings) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || settings == null || settings.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    if (settings['pin_hash'] != null && settings['pin_hash'].toString().isNotEmpty) {
      await prefs.setString(_kPinPrefix + cleanEmail, settings['pin_hash'].toString());
    }
    if (settings['pattern_hash'] != null && settings['pattern_hash'].toString().isNotEmpty) {
      await prefs.setString(_kPatternPrefix + cleanEmail, settings['pattern_hash'].toString());
    }
    if (settings['fingerprint_enabled'] != null) {
      await prefs.setBool(_kFingerprintPrefix + cleanEmail, settings['fingerprint_enabled'] == true);
    }
    if (settings['face_lock_enabled'] != null) {
      await prefs.setBool(_kFaceLockPrefix + cleanEmail, settings['face_lock_enabled'] == true);
    }
    if (settings['face_lock_enabled'] == true &&
        settings['face_template'] != null &&
        settings['face_template'].toString().isNotEmpty) {
      await prefs.setString(_kFaceTemplatePrefix + cleanEmail, settings['face_template'].toString());
    } else {
      await prefs.remove(_kFaceTemplatePrefix + cleanEmail);
    }
    if (settings['lock_type'] != null && settings['lock_type'].toString().isNotEmpty) {
      await prefs.setString(_kLockTypePrefix + cleanEmail, settings['lock_type'].toString());
    }
    if (settings['setup_done'] == true || (settings['face_lock_enabled'] == true || settings['pin_hash'] != null || settings['pattern_hash'] != null)) {
      await prefs.setBool(_kSetupDonePrefix + cleanEmail, true);
    }
    debugPrint("✅ Restored user security settings from backend DB for $cleanEmail");
  }

  static Future<void> clearAllLocks(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinPrefix + cleanEmail);
    await prefs.remove(_kPatternPrefix + cleanEmail);
    await prefs.remove(_kFingerprintPrefix + cleanEmail);
    await prefs.remove(_kFaceLockPrefix + cleanEmail);
    await prefs.remove(_kFaceTemplatePrefix + cleanEmail);
    await prefs.remove(_kLockTypePrefix + cleanEmail);
    await prefs.remove(_kSetupDonePrefix + cleanEmail);
    await syncSecuritySettingsToBackend(cleanEmail);
  }
}

