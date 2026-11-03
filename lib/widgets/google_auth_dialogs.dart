import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/primary_button.dart';
import '../widgets/custom_text_field.dart';

class GoogleAuthDialogs {
  /// Simple dialog shown when a Google user sets a password for TrueFile
  static Future<bool?> showSetPasswordDialog({
    required BuildContext context,
    required String email,
    String? name,
  }) async {
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            void submitPassword() async {
              final pwd = passwordController.text.trim();

              if (pwd.length < 4) {
                setState(() => errorMessage = "Password must be at least 4 characters.");
                return;
              }

              setState(() {
                isLoading = true;
                errorMessage = null;
              });

              try {
                final res = await ApiService.setGooglePassword(email: email, password: pwd);
                if (res["status"] == "success" || res["status"] == "done") {
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } else {
                  setState(() {
                    isLoading = false;
                    errorMessage = res["message"] ?? "Failed to set password.";
                  });
                }
              } catch (e) {
                setState(() {
                  isLoading = false;
                  errorMessage = "Connection error. Please try again.";
                });
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(Icons.lock_rounded, color: Color(0xFFF5B82A), size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Create Password",
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                email,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "Enter a password for your account to continue with Google.",
                      style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                    ),
                    const SizedBox(height: 18),

                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                        ),
                      ),
                    ],

                    CustomTextField(
                      controller: passwordController,
                      labelText: "Password",
                      hintText: "Enter password",
                      obscureText: true,
                      prefixIcon: Icons.lock_outline_rounded,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => submitPassword(),
                    ),
                    const SizedBox(height: 22),

                    PrimaryButton(
                      onPressed: submitPassword,
                      text: "Continue",
                      icon: Icons.arrow_forward_rounded,
                      isLoading: isLoading,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Dialog shown to verify password after Google authentication
  static Future<bool?> showVerifyPasswordDialog({
    required BuildContext context,
    required String email,
    String? name,
  }) async {
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            void verifyPassword() async {
              final pwd = passwordController.text.trim();
              if (pwd.isEmpty) {
                setState(() => errorMessage = "Please enter your password.");
                return;
              }

              setState(() {
                isLoading = true;
                errorMessage = null;
              });

              try {
                final res = await ApiService.login(email, pwd);
                if (res["status"] == "success") {
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } else {
                  setState(() {
                    isLoading = false;
                    errorMessage = res["message"] ?? "Incorrect password.";
                  });
                }
              } catch (e) {
                setState(() {
                  isLoading = false;
                  errorMessage = "Unable to connect. Please check internet connection.";
                });
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(Icons.lock_rounded, color: Color(0xFFF5B82A), size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Enter Password",
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                email,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "Enter your password to continue with Google.",
                      style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                    ),
                    const SizedBox(height: 18),

                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                        ),
                      ),
                    ],

                    CustomTextField(
                      controller: passwordController,
                      labelText: "Password",
                      hintText: "Enter your password",
                      obscureText: true,
                      prefixIcon: Icons.lock_outline_rounded,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => verifyPassword(),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: isLoading ? null : () => Navigator.pop(ctx, false),
                            child: const Text("Cancel", style: TextStyle(color: Color(0xFF64748B))),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: PrimaryButton(
                            onPressed: verifyPassword,
                            text: "Continue",
                            icon: Icons.login_rounded,
                            isLoading: isLoading,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Simple in-app Google Email Picker: Only asks for email, name is derived automatically!
  static Future<Map<String, String>?> showAccountPickerModal(BuildContext context) async {
    final emailCtrl = TextEditingController();

    return showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(22, 20, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Image.network(
                    "https://www.gstatic.com/images/branding/product/2x/googleg_48dp.png",
                    width: 24,
                    height: 24,
                    errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata_rounded, color: Colors.blue, size: 28),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    "Sign in with Google",
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Enter your Google email to continue.",
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 20),

              CustomTextField(
                controller: emailCtrl,
                labelText: "Google Email",
                hintText: "yourname@gmail.com",
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.email_outlined,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 20),

              PrimaryButton(
                onPressed: () {
                  final e = emailCtrl.text.trim().toLowerCase();
                  if (e.isNotEmpty && e.contains("@")) {
                    final defaultName = e.split("@")[0];
                    Navigator.pop(ctx, {
                      "email": e,
                      "name": defaultName,
                    });
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Please enter a valid Google email.")),
                    );
                  }
                },
                text: "Continue",
                icon: Icons.arrow_forward_rounded,
              ),
            ],
          ),
        );
      },
    );
  }
}
