import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api_service.dart';
import 'security_service.dart';
import '../widgets/google_auth_dialogs.dart';
import '../screens/security_setup_screen.dart';

class GoogleAuthService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  /// Executes full Google Sign-In & Password flow
  static Future<void> signInWithGoogle(BuildContext context, {VoidCallback? onComplete}) async {
    String? email;
    String? name;
    String? googleId;
    String? photoUrl;

    try {
      // 1. Try native Google Sign-In
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account != null) {
        email = account.email;
        name = account.displayName ?? account.email.split('@')[0];
        googleId = account.id;
        photoUrl = account.photoUrl;
      }
    } catch (e) {
      debugPrint("Native Google Sign-In not configured or exception: $e");
    }

    // 2. If native Google Sign-In cancelled or threw due to missing client ID, offer in-app picker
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

    // Show loading HUD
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
            Text("Connecting with Google Account..."),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    // 3. Contact Backend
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

    // 4. Password Step:
    // If new user or no password set -> prompt to create password
    if (!hasPassword) {
      final passwordSet = await GoogleAuthDialogs.showSetPasswordDialog(
        context: context,
        email: email,
        name: resolvedName,
      );

      if (passwordSet != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Password setup is required to secure your account.")),
          );
        }
        return;
      }
    } else {
      // If returning user has a password -> prompt for password verification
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

    // 5. Save Persistent Session
    await SecurityService.saveUserSession(
      email: email,
      name: resolvedName,
      role: resolvedRole,
      authMethod: 'google',
      authToken: authResponse["token"]?.toString(),
    );
    await SecurityService.setLastActiveEmail(email);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Signed in as $resolvedName"),
        backgroundColor: const Color(0xFF10B981),
      ),
    );

    // 6. Check if security setup (PIN, Pattern, Biometrics) has been configured
    final setupDone = await SecurityService.hasCompletedSecuritySetup(email);

    if (!context.mounted) return;

    if (!setupDone && resolvedRole != "admin") {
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
}

