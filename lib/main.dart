import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/auth_gate.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/result_screen.dart';
import 'screens/security_setup_screen.dart';
import 'screens/security_settings_screen.dart';
import 'services/supabase_service.dart';
import 'utils/localization.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLocals.currentLocale,
      builder: (context, locale, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: "TrueFile",
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0B0F19), // Deep Obsidian
              secondary: Color(0xFFF5B82A), // TrueFile Gold
              surface: Colors.white,
              error: Color(0xFFEF4444),
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme).copyWith(
              displayLarge: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              displayMedium: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              displaySmall: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              headlineLarge: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              headlineMedium: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              headlineSmall: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              titleLarge: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
              titleMedium: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
            ),
            appBarTheme: const AppBarTheme(
              elevation: 0,
              centerTitle: true,
              backgroundColor: Color(0xFF0B0F19),
              foregroundColor: Color(0xFFF5B82A),
              titleTextStyle: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFFF5B82A),
                letterSpacing: 0.3,
              ),
              iconTheme: IconThemeData(color: Color(0xFFF5B82A)),
            ),
            cardTheme: const CardThemeData(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(18)),
                side: BorderSide(color: Color(0xFFE2E8F0), width: 1),
              ),
            ),
          ),

// ==============================
// DEFAULT SCREEN (AUTO-LOGIN GATEKEEPER)
// ==============================
home: const AuthGate(),

// ==============================
// ROUTES
// ==============================
onGenerateRoute: (settings) {
final args =
settings.arguments as Map<String, dynamic>?;

switch (settings.name) {

// ---------------- WELCOME
case "/welcome":
return MaterialPageRoute(builder: (_) => const WelcomeScreen());

// ---------------- LOGIN
case "/login":
return MaterialPageRoute(
builder: (_) => const LoginScreen());

// ---------------- REGISTER
case "/register":
return MaterialPageRoute(
builder: (_) => const RegisterScreen());

// ---------------- HOME
case "/home":
return MaterialPageRoute(
builder: (_) => HomeScreen(
email: args?["email"] ?? "",
name: args?["name"] ?? "",
),
);

// ---------------- HISTORY
case "/history":
return MaterialPageRoute(
builder: (_) => HistoryScreen(
email: args?["email"] ?? "",
),
);

// ---------------- ADMIN
            case "/admin":
              return MaterialPageRoute(
                builder: (_) => AdminDashboard(
                  email: args?["email"] ?? "",
                  name: args?["name"] ?? "",
                ),
              );

            // ---------------- RESULT
            case "/result":
              return MaterialPageRoute(
                builder: (_) => ResultScreen(
                  firText: args?["firText"] ?? "",
                  firData: args?["firData"] ?? {},
                  description: args?["description"] ?? "",
                  email: args?["email"] ?? "",
                ),
              );

            // ---------------- SECURITY SETUP
            case "/security_setup":
              return MaterialPageRoute(
                builder: (_) => SecuritySetupScreen(
                  email: args?["email"] ?? "",
                  name: args?["name"] ?? "",
                  isPostRegistration: args?["isPostRegistration"] ?? false,
                ),
              );

            // ---------------- SECURITY SETTINGS
            case "/security_settings":
              return MaterialPageRoute(
                builder: (_) => SecuritySettingsScreen(
                  email: args?["email"] ?? "",
                  name: args?["name"] ?? "",
                ),
              );

default:
return null;
}
          },
        );
      },
    );
  }
}

