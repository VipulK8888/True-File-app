import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/glass_card.dart';
import '../widgets/google_sign_in_button.dart';
import '../utils/localization.dart';
import 'app_lock_screen.dart';
import 'security_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isLoading = false;
  String? _savedEmail;
  bool _hasSavedLock = false;

  @override
  void initState() {
    super.initState();
    _checkSavedLock();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkSavedLock() async {
    final lastEmail = await SecurityService.getLastActiveEmail();
    if (lastEmail != null && lastEmail.isNotEmpty) {
      final hasLock = await SecurityService.isAnyLockEnabled(lastEmail);
      if (mounted) {
        setState(() {
          _savedEmail = lastEmail;
          _hasSavedLock = hasLock;
          if (emailController.text.isEmpty) {
            emailController.text = lastEmail;
          }
        });
      }
    }
  }

  void _triggerQuickUnlock() async {
    if (_savedEmail == null) return;
    final unlocked = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AppLockScreen(
          email: _savedEmail!,
          isModal: true,
        ),
      ),
    );

    if (unlocked == true && mounted) {
      final res = await ApiService.getProfile(_savedEmail!);
      final name = res["profile"]?["name"] ?? "User";
      final role = res["profile"]?["role"] ?? "user";

      await SecurityService.saveUserSession(
        email: _savedEmail!,
        name: name,
        role: role,
      );

      if (!mounted) return;
      if (role == "admin") {
        Navigator.pushReplacementNamed(context, "/admin", arguments: {"email": _savedEmail!, "name": name});
      } else {
        Navigator.pushReplacementNamed(context, "/home", arguments: {"email": _savedEmail!, "name": name});
      }
    }
  }

  void loginUser() async {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter both email and password."),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      var response = await ApiService.login(email, password);
      if (!mounted) return;
      setState(() => isLoading = false);

      if (response["status"] == "success") {
        String role = response["role"] ?? "user";
        String name = response["name"] ?? "User";
        String userEmail = response["email"] ?? email;

        await SecurityService.saveUserSession(
          email: userEmail,
          name: name,
          role: role,
          authMethod: 'email',
          authToken: response["token"]?.toString(),
        );
        await SecurityService.setLastActiveEmail(userEmail);

        // Restore user's database security settings (PIN, Pattern, Fingerprint) from backend
        if (response["security_settings"] != null) {
          await SecurityService.restoreSecuritySettingsFromBackend(
            userEmail,
            Map<String, dynamic>.from(response["security_settings"]),
          );
        }
        if (response["profile_image"] != null && response["profile_image"].toString().isNotEmpty) {
          await SecurityService.saveProfileImage(userEmail, response["profile_image"].toString());
        }

        final hasLock = await SecurityService.isAnyLockEnabled(userEmail);
        final setupDone = (response["security_setup_done"] == true) ||
            await SecurityService.hasCompletedSecuritySetup(userEmail);

        if (!mounted) return;

        if (hasLock) {
          // If returning user has a lock configured (PIN, Pattern, Fingerprint),
          // challenge them with AppLockScreen BEFORE granting access!
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => AppLockScreen(
                email: userEmail,
                isModal: false,
              ),
            ),
          );
        } else if (!setupDone && role != "admin") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SecuritySetupScreen(
                email: userEmail,
                name: name,
                isPostRegistration: true,
              ),
            ),
          );
        } else {
          if (role == "admin") {
            Navigator.pushReplacementNamed(context, "/admin", arguments: {"email": userEmail, "name": name});
          } else {
            Navigator.pushReplacementNamed(context, "/home", arguments: {"email": userEmail, "name": name});
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response["message"] ?? "Login Failed"),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Server Error: Unable to connect."),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo with subtle gold badge
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFF5B82A).withValues(alpha: 0.35),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(40),
                      child: Image.asset(
                        "assets/images/logo.png",
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Header Titles
                  const Text(
                    "Sign In to TrueFile",
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "login_subtitle".tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Quick Biometric / PIN Unlock
                  if (_hasSavedLock && _savedEmail != null) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B0F19),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFF5B82A).withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _triggerQuickUnlock,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5B82A).withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.fingerprint_rounded,
                                    color: Color(0xFFF5B82A),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Quick Biometric & PIN Unlock",
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          color: Color(0xFFF5B82A),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        _savedEmail!,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFF5B82A), size: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text(
                            "OR SIGN IN WITH PASSWORD",
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[500],
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Login Form Card
                  GlassCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CustomTextField(
                          controller: emailController,
                          labelText: "email_address".tr,
                          hintText: "citizen@example.com",
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: passwordController,
                          labelText: "password".tr,
                          obscureText: true,
                          prefixIcon: Icons.lock_outline_rounded,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => loginUser(),
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          onPressed: loginUser,
                          text: "sign_in".tr,
                          icon: Icons.login_rounded,
                          isLoading: isLoading,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Divider
                  Row(
                    children: const [
                      Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.0),
                        child: Text(
                          "OR CONTINUE WITH",
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Google Sign In
                  const GoogleSignInButton(),

                  const SizedBox(height: 16),

                  // Register link
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, "/register"),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                        children: [
                          const TextSpan(text: "Don't have an account? "),
                          TextSpan(
                            text: "Register Now",
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
