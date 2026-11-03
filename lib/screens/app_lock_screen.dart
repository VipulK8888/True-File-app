import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import '../services/supabase_service.dart';
import '../widgets/pin_lock_view.dart';
import '../widgets/pattern_lock_view.dart';
import '../widgets/face_scanner_view.dart';

class AppLockScreen extends StatefulWidget {
  final String email;
  final VoidCallback? onUnlocked;
  final bool autoBiometric;
  final bool isModal;

  const AppLockScreen({
    super.key,
    required this.email,
    this.onUnlocked,
    this.autoBiometric = true,
    this.isModal = false,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final GlobalKey<PinLockViewState> _pinKey = GlobalKey<PinLockViewState>();
  final GlobalKey<PatternLockViewState> _patternKey = GlobalKey<PatternLockViewState>();

  SecurityLockType _currentLockType = SecurityLockType.none;
  bool _hasPin = false;
  bool _hasPattern = false;
  bool _fingerprintEnabled = false;
  bool _faceLockEnabled = false;

  bool _isLoading = true;
  bool _isError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _initLocks();
  }

  Future<void> _initLocks() async {
    setState(() => _isLoading = true);

    final cleanEmail = widget.email.trim().toLowerCase();
    final hasPin = await SecurityService.isPinSet(cleanEmail);
    final hasPattern = await SecurityService.isPatternSet(cleanEmail);
    final fpEnabled = await SecurityService.isFingerprintEnabled(cleanEmail);
    final faceEnabled = await SecurityService.isFaceLockEnabled(cleanEmail);
    final primaryType = await SecurityService.getActiveLockType(cleanEmail);

    SecurityLockType displayType = primaryType;
    if (displayType == SecurityLockType.none) {
      if (hasPin) {
        displayType = SecurityLockType.pin;
      } else if (hasPattern) {
        displayType = SecurityLockType.pattern;
      }
    }

    if (mounted) {
      setState(() {
        _hasPin = hasPin;
        _hasPattern = hasPattern;
        _fingerprintEnabled = fpEnabled;
        _faceLockEnabled = faceEnabled;
        _currentLockType = displayType;
        _isLoading = false;
      });

      // Auto trigger biometric or face scan if enabled
      if (widget.autoBiometric) {
        if (_faceLockEnabled && _currentLockType == SecurityLockType.none) {
          Future.delayed(const Duration(milliseconds: 300), _scanFaceToUnlock);
        } else if (_fingerprintEnabled) {
          Future.delayed(const Duration(milliseconds: 300), _tryBiometrics);
        }
      }
    }
  }

  void _completeUnlock() async {
    try {
      widget.onUnlocked?.call();
    } catch (e) {
      debugPrint("onUnlocked callback error: $e");
    }

    if (!mounted) return;

    if (widget.isModal) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
      return;
    }

    // Root lock screen (launched via AuthGate, Login, or Google Sign-In):
    // Navigate directly into /home or /admin
    final session = await SecurityService.getUserSession();
    final role = session?['role'] ?? 'user';
    final name = session?['name'] ?? 'User';
    final email = session?['email'] ?? widget.email;

    if (!mounted) return;

    if (role == 'admin') {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/admin',
        (route) => false,
        arguments: {'email': email, 'name': name},
      );
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
        arguments: {'email': email, 'name': name},
      );
    }
  }

  Future<void> _scanFaceToUnlock() async {
    final ok = await FaceScannerModal.show(
      context,
      email: widget.email,
      mode: FaceScanMode.verify,
    );
    if (ok == true && mounted) {
      _completeUnlock();
    }
  }

  Future<void> _tryBiometrics() async {
    final success = await SecurityService.authenticateWithBiometrics(
      reason: "Unlock TrueFile using your biometrics",
    );
    if (success && mounted) {
      _completeUnlock();
    }
  }

  void _handlePinSubmitted(String pin) async {
    setState(() => _isError = false);
    final ok = await SecurityService.verifyPin(widget.email, pin);
    if (ok) {
      _completeUnlock();
    } else {
      setState(() {
        _isError = true;
        _errorMessage = "Incorrect PIN. Try again.";
      });
      _pinKey.currentState?.triggerErrorShake();
    }
  }

  void _handlePatternEntered(List<int> pattern) async {
    setState(() => _isError = false);
    final ok = await SecurityService.verifyPattern(widget.email, pattern);
    if (ok) {
      _completeUnlock();
    } else {
      setState(() {
        _isError = true;
        _errorMessage = "Incorrect pattern. Try again.";
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          _patternKey.currentState?.clear();
        }
      });
    }
  }

  void _showPasswordFallback() {
    final passController = TextEditingController();
    bool verifying = false;
    String? passError;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Unlock with Password", style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Enter your account password to unlock the application:"),
                  const SizedBox(height: 16),
                  TextField(
                    controller: passController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Password",
                      prefixIcon: const Icon(Icons.lock_outline),
                      errorText: passError,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: verifying
                      ? null
                      : () async {
                          final typedPass = passController.text.trim();
                          if (typedPass.isEmpty) {
                            setDialogState(() => passError = "Please enter password");
                            return;
                          }
                          setDialogState(() {
                            verifying = true;
                            passError = null;
                          });

                          try {
                            final res = await ApiService.login(widget.email, typedPass);
                            if (!ctx.mounted) return;
                            if (res["status"] == "success") {
                              Navigator.pop(ctx);
                              Future.microtask(() {
                                if (mounted) {
                                  _completeUnlock();
                                }
                              });
                            } else {
                              setDialogState(() {
                                verifying = false;
                                passError = res["message"] ?? "Incorrect password";
                              });
                            }
                          } catch (e) {
                            if (!ctx.mounted) return;
                            setDialogState(() {
                              verifying = false;
                              passError = "Cannot connect to server. Check internet.";
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: const Color(0xFFF5B82A),
                  ),
                  child: verifying
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text("Unlock"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final hasBiometric = _fingerprintEnabled || _faceLockEnabled;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // App Logo / Lock Icon
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: Color(0xFFF5B82A),
                    size: 34,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "TrueFile Locked",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _currentLockType == SecurityLockType.pattern
                    ? "Draw your pattern to unlock"
                    : _currentLockType == SecurityLockType.pin
                        ? "Enter your 4-digit PIN"
                        : "Verify your identity to proceed",
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage,
                  style: const TextStyle(
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
              const Spacer(),

              // Lock Widget (PIN or Pattern)
              if (_currentLockType == SecurityLockType.pin)
                PinLockView(
                  key: _pinKey,
                  pinLength: 4,
                  isError: _isError,
                  onPinComplete: _handlePinSubmitted,
                )
              else if (_currentLockType == SecurityLockType.pattern)
                SizedBox(
                  width: 290,
                  height: 290,
                  child: PatternLockView(
                    key: _patternKey,
                    isError: _isError,
                    onPatternEntered: _handlePatternEntered,
                  ),
                )
              else if (hasBiometric)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_faceLockEnabled)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            IconButton(
                              iconSize: 72,
                              icon: const Icon(Icons.face_rounded, color: Color(0xFF0F172A)),
                              onPressed: _scanFaceToUnlock,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Scan Face",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                            ),
                          ],
                        ),
                      ),
                    if (_fingerprintEnabled)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            IconButton(
                              iconSize: 72,
                              icon: const Icon(Icons.fingerprint_rounded, color: Color(0xFF0F172A)),
                              onPressed: _tryBiometrics,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Fingerprint",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

              const Spacer(),

              // Bottom Actions (Biometrics button, switch lock, password fallback)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Face Lock Quick Trigger
                  if (_faceLockEnabled && _currentLockType != SecurityLockType.none)
                    IconButton(
                      icon: const Icon(Icons.face_rounded, size: 28, color: Color(0xFF0F172A)),
                      tooltip: "Scan Face",
                      onPressed: _scanFaceToUnlock,
                    ),

                  // Fingerprint Quick Trigger
                  if (_fingerprintEnabled && _currentLockType != SecurityLockType.none)
                    IconButton(
                      icon: const Icon(Icons.fingerprint_rounded, size: 28, color: Color(0xFF0F172A)),
                      tooltip: "Use Fingerprint",
                      onPressed: _tryBiometrics,
                    ),

                  // Switch between PIN & Pattern if both exist
                  if (_hasPin && _hasPattern)
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _isError = false;
                          _errorMessage = '';
                          _currentLockType = _currentLockType == SecurityLockType.pin
                              ? SecurityLockType.pattern
                              : SecurityLockType.pin;
                        });
                      },
                      icon: Icon(
                        _currentLockType == SecurityLockType.pin
                            ? Icons.pattern_rounded
                            : Icons.dialpad_rounded,
                        size: 18,
                        color: const Color(0xFF0F172A),
                      ),
                      label: Text(
                        _currentLockType == SecurityLockType.pin ? "Use Pattern" : "Use PIN",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ),

                  // Password Fallback
                  TextButton(
                    onPressed: _showPasswordFallback,
                    child: const Text(
                      "Use Password",
                      style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Escape Hatch: Sign Out / Switch Account
              Center(
                child: TextButton.icon(
                  onPressed: _confirmSignOut,
                  icon: const Icon(Icons.logout_rounded, size: 14, color: Color(0xFF94A3B8)),
                  label: const Text(
                    "Forgot lock? Sign out / Switch Account",
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Sign Out of TrueFile?"),
        content: const Text(
          "You will be signed out and returned to the login screen where you can sign in again using Google or your password.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await SecurityService.clearUserSession();
              await SupabaseService.signOut();
              if (!mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text("Sign Out"),
          ),
        ],
      ),
    );
  }
}

