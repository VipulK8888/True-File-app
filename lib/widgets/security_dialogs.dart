import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import 'pin_lock_view.dart';
import 'pattern_lock_view.dart';

// ==================================================
// 🔢 SET / CHANGE PIN DIALOG
// ==================================================
class SetPinDialog extends StatefulWidget {
  final String email;
  final ValueChanged<bool> onComplete;

  const SetPinDialog({super.key, required this.email, required this.onComplete});

  static Future<bool?> show(BuildContext context, {required String email}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SetPinDialog(
        email: email,
        onComplete: (success) => Navigator.pop(context, success),
      ),
    );
  }

  @override
  State<SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<SetPinDialog> {
  final GlobalKey<PinLockViewState> _pinKey = GlobalKey<PinLockViewState>();
  int _step = 1; // 1 = Enter PIN, 2 = Confirm PIN
  String _firstPin = '';
  String _errorText = '';
  bool _isError = false;

  void _handlePinComplete(String pin) async {
    if (_step == 1) {
      setState(() {
        _firstPin = pin;
        _step = 2;
        _errorText = '';
        _isError = false;
      });
      _pinKey.currentState?.clear();
    } else {
      if (pin == _firstPin) {
        await SecurityService.setPin(widget.email, pin);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("✅ PIN created and saved successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          widget.onComplete(true);
        }
      } else {
        setState(() {
          _errorText = "PINs do not match. Please try again.";
          _isError = true;
          _step = 1;
          _firstPin = '';
        });
        _pinKey.currentState?.triggerErrorShake();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _step == 1 ? "Create 4-Digit PIN" : "Confirm 4-Digit PIN",
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _step == 1
                ? "Enter a 4-digit numeric code to protect your reports"
                : "Re-enter the exact same 4 digits to confirm",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
          if (_errorText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _errorText,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 28),
          PinLockView(
            key: _pinKey,
            pinLength: 4,
            isError: _isError,
            onPinComplete: _handlePinComplete,
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// 🔲 SET / CHANGE PATTERN DIALOG
// ==================================================
class SetPatternDialog extends StatefulWidget {
  final String email;
  final ValueChanged<bool> onComplete;

  const SetPatternDialog({super.key, required this.email, required this.onComplete});

  static Future<bool?> show(BuildContext context, {required String email}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SetPatternDialog(
        email: email,
        onComplete: (success) => Navigator.pop(context, success),
      ),
    );
  }

  @override
  State<SetPatternDialog> createState() => _SetPatternDialogState();
}

class _SetPatternDialogState extends State<SetPatternDialog> {
  final GlobalKey<PatternLockViewState> _patternKey = GlobalKey<PatternLockViewState>();
  int _step = 1; // 1 = Draw Pattern, 2 = Confirm Pattern
  List<int> _firstPattern = [];
  String _errorText = '';
  bool _isError = false;

  void _handlePatternEntered(List<int> pattern) async {
    if (pattern.length < 4) {
      setState(() {
        _errorText = "Connect at least 4 dots.";
        _isError = true;
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          _patternKey.currentState?.clear();
          setState(() => _isError = false);
        }
      });
      return;
    }

    if (_step == 1) {
      setState(() {
        _firstPattern = List.from(pattern);
        _step = 2;
        _errorText = '';
        _isError = false;
      });
      _patternKey.currentState?.clear();
    } else {
      bool matches = _firstPattern.length == pattern.length;
      if (matches) {
        for (int i = 0; i < pattern.length; i++) {
          if (_firstPattern[i] != pattern[i]) {
            matches = false;
            break;
          }
        }
      }

      if (matches) {
        await SecurityService.setPattern(widget.email, pattern);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("✅ Pattern lock saved successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          widget.onComplete(true);
        }
      } else {
        setState(() {
          _errorText = "Patterns do not match. Try again.";
          _isError = true;
          _step = 1;
          _firstPattern = [];
        });
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) {
            _patternKey.currentState?.clear();
            setState(() => _isError = false);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _step == 1 ? "Draw Unlock Pattern" : "Confirm Unlock Pattern",
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _step == 1
                ? "Connect at least 4 dots to create your pattern"
                : "Draw the exact same pattern again to confirm",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          if (_errorText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _errorText,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: 280,
            height: 280,
            child: PatternLockView(
              key: _patternKey,
              isError: _isError,
              onPatternEntered: _handlePatternEntered,
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// 🔑 CHANGE / UPDATE PASSWORD DIALOG (OLD & NEW USERS)
// ==================================================
class ChangePasswordDialog extends StatefulWidget {
  final String email;

  const ChangePasswordDialog({super.key, required this.email});

  static Future<bool?> show(BuildContext context, {required String email}) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ChangePasswordDialog(email: email),
    );
  }

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _oldPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMsg;

  @override
  void dispose() {
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    final oldPass = _oldPassController.text.trim();
    final newPass = _newPassController.text.trim();
    final confirmPass = _confirmPassController.text.trim();

    if (oldPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      setState(() => _errorMsg = "Please fill in all fields.");
      return;
    }
    if (newPass.length < 4) {
      setState(() => _errorMsg = "New password must be at least 4 characters.");
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _errorMsg = "New passwords do not match.");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final res = await ApiService.updatePassword(widget.email, oldPass, newPass);
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (res["status"] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Password updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        setState(() => _errorMsg = res["message"] ?? "Failed to update password.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMsg = "Network error: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF5B82A).withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_reset, color: Color(0xFF0F172A), size: 24),
          ),
          const SizedBox(width: 12),
          const Text(
            "Change Password",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Keep your TrueFile account secure by setting a strong password.",
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _oldPassController,
              obscureText: _obscureOld,
              decoration: InputDecoration(
                labelText: "Current Password",
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(_obscureOld ? Icons.visibility_off : Icons.visibility, size: 20),
                  onPressed: () => setState(() => _obscureOld = !_obscureOld),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPassController,
              obscureText: _obscureNew,
              decoration: InputDecoration(
                labelText: "New Password",
                prefixIcon: const Icon(Icons.key, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility, size: 20),
                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPassController,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: "Confirm New Password",
                prefixIcon: const Icon(Icons.check_circle_outline, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, size: 20),
                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context, false),
          child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updatePassword,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: const Color(0xFFF5B82A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5B82A)))
              : const Text("Update Password", style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// ==================================================
// 🔐 SESSION TOKEN RE-VERIFICATION DIALOG (For upgraded V1 sessions)
// ==================================================
class SessionTokenReauthDialog {
  static Future<bool> ensureToken(BuildContext context, {required String email}) async {
    final existing = await SecurityService.getAuthToken();
    if (existing != null && existing.trim().isNotEmpty) {
      return true;
    }
    if (!context.mounted) return false;
    return promptLogin(context, email: email);
  }

  static Future<bool> promptLogin(BuildContext context, {required String email}) async {
    if (!context.mounted) return false;
    final emailCtrl = TextEditingController(text: email.trim());
    final pwdCtrl = TextEditingController();
    bool verifying = false;
    String? errMsg;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text(
            "Verify Account to Continue",
            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Please enter your account password once to issue a secure session token for encrypted declaration submission.",
                style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                enabled: email.trim().isEmpty,
                decoration: const InputDecoration(
                  labelText: "Account Email",
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Password",
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (errMsg != null) ...[
                const SizedBox(height: 8),
                Text(errMsg!, style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626))),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: verifying ? null : () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B0F19),
                foregroundColor: const Color(0xFFF5B82A),
              ),
              onPressed: verifying
                  ? null
                  : () async {
                      final em = emailCtrl.text.trim();
                      final pw = pwdCtrl.text.trim();
                      if (em.isEmpty || pw.isEmpty) {
                        setDState(() => errMsg = "Enter both email and password.");
                        return;
                      }
                      setDState(() {
                        verifying = true;
                        errMsg = null;
                      });
                      final res = await ApiService.login(em, pw);
                      if (res['status'] == 'success' && res['token'] != null) {
                        await SecurityService.saveAuthToken(res['token'].toString());
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } else {
                        setDState(() {
                          verifying = false;
                          errMsg = res['message']?.toString() ?? "Invalid credentials.";
                        });
                      }
                    },
              child: Text(verifying ? "Verifying..." : "Verify & Continue"),
            ),
          ],
        ),
      ),
    );
    emailCtrl.dispose();
    pwdCtrl.dispose();
    return result == true;
  }
}

