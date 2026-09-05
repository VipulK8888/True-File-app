import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/glass_card.dart';
import '../utils/localization.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  bool isLoading = false;

  void loginUser() async {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter email & password")));
      return;
    }

    setState(() => isLoading = true);

    try {
      var response = await ApiService.login(email, password);
      setState(() => isLoading = false);

      if (response["status"] == "success") {
        String role = response["role"];
        String name = response["name"];
        String userEmail = response["email"];

        if (role == "admin") {
          Navigator.pushReplacementNamed(context, "/admin", arguments: {"email": email, "name": name});
        } else {
          Navigator.pushReplacementNamed(context, "/home", arguments: {"email": userEmail, "name": name});
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response["message"] ?? "Login Failed")));
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Server Error")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hero Section
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset("assets/images/logo.png", width: 120, height: 120, fit: BoxFit.cover),
                ),
                const SizedBox(height: 16),
                Text(
                  "TrueFile",
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "login_subtitle".tr,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 48),

                // Login Card
                GlassCard(
                  child: Column(
                    children: [
                      CustomTextField(
                        controller: emailController,
                        labelText: "email_address".tr,
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: passwordController,
                        labelText: "password".tr,
                        obscureText: true,
                        prefixIcon: Icons.lock_outline,
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        onPressed: loginUser,
                        text: "sign_in".tr,
                        isLoading: isLoading,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                TextButton(
                  onPressed: () => Navigator.pushNamed(context, "/register"),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                  child: Text(
                    "register_prompt".tr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
