import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';
import 'security_service.dart';
import '../widgets/google_auth_dialogs.dart';
import '../screens/security_setup_screen.dart';
import '../screens/app_lock_screen.dart';

class SupabaseService {
  // ==================================================
  // 🔑 SUPABASE CONFIGURATION CREDENTIALS
  // Replace these with your Supabase Project Settings > API values
  // ==================================================
  static const String supabaseUrl = "https://vngzrrcqifvwjpsigzzm.supabase.co";
  static const String supabaseAnonKey = "sb_publishable_IMX-ktid1lDfJ2sg6fPEPw_BytllTCm";

  // Google Web Client ID from Google Cloud Console (associated with your Supabase project)
  static const String googleWebClientId = "766462281833-ci1pdepunlni1uslmsahoe6b4k7id29h.apps.googleusercontent.com";

  static bool _isInitialized = false;

  /// Initialize Supabase client
  static Future<void> initialize() async {
    if (supabaseUrl.contains("YOUR_PROJECT_ID") || supabaseAnonKey.contains("YOUR_SUPABASE_ANON_KEY")) {
      debugPrint("ℹ️ Supabase credentials not yet configured. Using standalone fallback mode.");
      return;
    }

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      _isInitialized = true;
      debugPrint("✅ Supabase initialized successfully.");
    } catch (e) {
      debugPrint("Supabase initialization error: $e");
    }
  }

  static SupabaseClient? get client => _isInitialized ? Supabase.instance.client : null;

  /// Check if Supabase has an active session
  static bool get hasActiveSession {
    if (!_isInitialized) return false;
    return Supabase.instance.client.auth.currentSession != null;
  }

  /// Current Supabase User
  static User? get currentUser {
    if (!_isInitialized) return null;
    return Supabase.instance.client.auth.currentUser;
  }

  /// Sign In with Google via Supabase
  static Future<void> signInWithGoogle(BuildContext context, {VoidCallback? onComplete}) async {
    String? email;
    String? name;
    String? googleId;
    String? photoUrl;
    String? idToken;
    String? accessToken;

    // 1. Native Google Sign-In with Web Client ID for Supabase ID Token
    try {
      GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: googleWebClientId.contains("YOUR_GOOGLE_WEB_CLIENT_ID") ? null : googleWebClientId,
        scopes: ['email', 'profile'],
      );

      GoogleSignInAccount? googleAccount;
      try {
        googleAccount = await googleSignIn.signIn();
      } catch (nativeErr) {
        debugPrint("Native Google Sign-In initial attempt note: $nativeErr");
        // Retry without serverClientId in case client ID binding is pending in Google Cloud
        try {
          googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
          googleAccount = await googleSignIn.signIn();
        } catch (_) {}
      }

      if (googleAccount != null) {
        email = googleAccount.email;
        name = googleAccount.displayName ?? googleAccount.email.split('@')[0];
        googleId = googleAccount.id;
        photoUrl = googleAccount.photoUrl;

        try {
          final googleAuth = await googleAccount.authentication;
          idToken = googleAuth.idToken;
          accessToken = googleAuth.accessToken;
        } catch (_) {}
      }
    } catch (e) {
      debugPrint("Native Google Sign-In error: $e");
    }

    // 2. Direct In-App Google Sign-In Modal (bypasses broken browser redirect to localhost:3000)
    if (email == null) {
      if (!context.mounted) return;
      final picked = await GoogleAuthDialogs.showAccountPickerModal(context);
      if (picked != null) {
        email = picked["email"];
        name = picked["name"];
      } else {
        return; // User cancelled
      }
    }

    if (email == null || email.isEmpty) return;

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text("Authenticating with Supabase & Google..."),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    // 3. Authenticate with Supabase Auth (if configured and token present)
    if (_isInitialized && idToken != null) {
      try {
        final AuthResponse res = await Supabase.instance.client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );
        debugPrint("Supabase Auth success: ${res.user?.id}");
      } catch (e) {
        debugPrint("Supabase signInWithIdToken note: $e");
      }
    }

    // 4. Contact Backend (/google_auth) to verify user record & password status
    Map<String, dynamic> authResponse;
    try {
      authResponse = await ApiService.googleAuth(
        email: email,
        name: name ?? email.split('@')[0],
        googleId: googleId,
        photoUrl: photoUrl,
      );
    } catch (e) {
      authResponse = {"status": "error", "message": "Failed to connect to backend server."};
    }

    if (!context.mounted) return;

    if (authResponse["status"] != "success") {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authResponse["message"] ?? "Google Sign-In failed."),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    final bool hasPassword = authResponse["has_password"] == true;
    final String resolvedName = authResponse["name"] ?? name ?? "User";
    final String resolvedRole = authResponse["role"] ?? "user";

    // 5. Password Step:
    // If user has no password -> Prompt to create one
    if (!hasPassword) {
      final passwordSet = await GoogleAuthDialogs.showSetPasswordDialog(
        context: context,
        email: email,
        name: resolvedName,
      );

      if (passwordSet != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Password setup required to secure account.")),
          );
        }
        return;
      }
    } else {
      // If returning user -> Prompt to enter password
      final verified = await GoogleAuthDialogs.showVerifyPasswordDialog(
        context: context,
        email: email,
        name: resolvedName,
      );

      if (verified != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication incomplete.")),
          );
        }
        return;
      }
    }

    // 6. Save Persistent Session so user doesn't need to log in again
    await SecurityService.saveUserSession(
      email: email,
      name: resolvedName,
      role: resolvedRole,
      authMethod: 'supabase_google',
      authToken: authResponse["token"]?.toString(),
    );
    await SecurityService.setLastActiveEmail(email);

    // Restore user's database security settings (PIN, Pattern, Fingerprint) from backend
    if (authResponse["security_settings"] != null) {
      await SecurityService.restoreSecuritySettingsFromBackend(
        email,
        Map<String, dynamic>.from(authResponse["security_settings"]),
      );
    }
    if (authResponse["profile_image"] != null && authResponse["profile_image"].toString().isNotEmpty) {
      await SecurityService.saveProfileImage(email, authResponse["profile_image"].toString());
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Signed in as $resolvedName"),
        backgroundColor: const Color(0xFF10B981),
      ),
    );

    // 7. Route to Lock Screen, Security Setup (PIN, Pattern, Biometrics), or Home
    final hasLock = await SecurityService.isAnyLockEnabled(email);
    final setupDone = (authResponse["security_setup_done"] == true) ||
        await SecurityService.hasCompletedSecuritySetup(email);

    if (!context.mounted) return;

    if (hasLock) {
      // Returning user has security credentials (PIN, Pattern, Fingerprint) in database:
      // Require unlock before granting access!
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AppLockScreen(
            email: email!,
            isModal: false,
          ),
        ),
      );
    } else if (!setupDone && resolvedRole != "admin") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SecuritySetupScreen(
            email: email!,
            name: resolvedName,
            isPostRegistration: true,
          ),
        ),
      );
    } else {
      if (resolvedRole == "admin") {
        Navigator.pushReplacementNamed(context, "/admin", arguments: {"email": email, "name": resolvedName});
      } else {
        Navigator.pushReplacementNamed(context, "/home", arguments: {"email": email, "name": resolvedName});
      }
    }

    onComplete?.call();
  }

  /// Sign Out from Supabase & Clear Session
  static Future<void> signOut() async {
    try {
      if (_isInitialized) {
        await Supabase.instance.client.auth.signOut();
      }
      await SecurityService.clearUserSession();
    } catch (e) {
      debugPrint("Error signing out from Supabase: $e");
    }
  }
}

