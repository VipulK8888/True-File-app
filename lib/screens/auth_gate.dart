import 'package:flutter/material.dart';
import '../services/security_service.dart';
import 'welcome_screen.dart';
import 'app_lock_screen.dart';
import 'security_setup_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Add tiny delay for smooth splash transition
    await Future.delayed(const Duration(milliseconds: 250));

    final isLoggedIn = await SecurityService.isUserLoggedIn();
    final session = await SecurityService.getUserSession();

    if (!mounted) return;

    if (isLoggedIn && session != null) {
      final email = session['email']!;
      final name = session['name']!;
      final role = session['role']!;

      final hasLock = await SecurityService.isAnyLockEnabled(email);

      if (!mounted) return;

      if (hasLock) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AppLockScreen(
              email: email,
              isModal: false,
            ),
          ),
        );
      } else {
        final setupDone = await SecurityService.hasCompletedSecuritySetup(email);
        if (!mounted) return;
        if (!setupDone && role != 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SecuritySetupScreen(
                email: email,
                name: name,
                isPostRegistration: true,
              ),
            ),
          );
        } else {
          if (role == 'admin') {
            Navigator.pushReplacementNamed(context, '/admin', arguments: {'email': email, 'name': name});
          } else {
            Navigator.pushReplacementNamed(context, '/home', arguments: {'email': email, 'name': name});
          }
        }
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF5B82A), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF5B82A).withValues(alpha: 0.3),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Image.asset("assets/images/logo.png", width: 72, height: 72),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              "TrueFile",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFFF5B82A),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(color: Color(0xFFF5B82A), strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}

