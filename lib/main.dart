import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/result_screen.dart';
import 'utils/localization.dart';

void main() {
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
colorScheme: ColorScheme.fromSeed(
seedColor: const Color(0xFFF5B82A), // Gold
primary: const Color(0xFF0A0A0A),   // Black
secondary: const Color(0xFFF5B82A), // Gold
background: const Color(0xFFF8FAFC),
surface: Colors.white,
),
scaffoldBackgroundColor: const Color(0xFFF8FAFC),
textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme).copyWith(
displayLarge: GoogleFonts.outfit(fontWeight: FontWeight.bold),
displayMedium: GoogleFonts.outfit(fontWeight: FontWeight.bold),
displaySmall: GoogleFonts.outfit(fontWeight: FontWeight.bold),
headlineLarge: GoogleFonts.outfit(fontWeight: FontWeight.bold),
headlineMedium: GoogleFonts.outfit(fontWeight: FontWeight.bold),
headlineSmall: GoogleFonts.outfit(fontWeight: FontWeight.bold),
titleLarge: GoogleFonts.outfit(fontWeight: FontWeight.w600),
),
useMaterial3: true,
appBarTheme: const AppBarTheme(
elevation: 0,
centerTitle: true,
backgroundColor: Color(0xFF0A0A0A),
foregroundColor: Color(0xFFF5B82A), // Gold text on black app bars
),
),

// ==============================
// DEFAULT SCREEN
// ==============================
home: const WelcomeScreen(),

// ==============================
// ROUTES
// ==============================
onGenerateRoute: (settings) {
final args =
settings.arguments as Map<String, dynamic>?;

switch (settings.name) {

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

default:
return null;
}
          },
        );
      },
    );
  }
}

