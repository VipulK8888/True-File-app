import 'package:flutter/material.dart';
import '../services/security_service.dart';
import '../widgets/primary_button.dart';
import '../widgets/security_dialogs.dart';

class SecuritySetupScreen extends StatefulWidget {
  final String email;
  final String name;
  final bool isPostRegistration;

  const SecuritySetupScreen({
    super.key,
    required this.email,
    required this.name,
    this.isPostRegistration = false,
  });

  @override
  State<SecuritySetupScreen> createState() => _SecuritySetupScreenState();
}

class _SecuritySetupScreenState extends State<SecuritySetupScreen> {
  bool _hasPin = false;
  bool _hasPattern = false;
  bool _fingerprintEnabled = false;
  bool _faceLockEnabled = false;

  bool _hasFpHardware = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    setState(() => _loading = true);

    final hasPin = await SecurityService.isPinSet(widget.email);
    final hasPattern = await SecurityService.isPatternSet(widget.email);
    final fpEnabled = await SecurityService.isFingerprintEnabled(widget.email);
    final faceEnabled = await SecurityService.isFaceLockEnabled(widget.email);

    final fpHardware = await SecurityService.hasFingerprintHardware();
    final bioSupported = await SecurityService.isBiometricsSupported();

    if (mounted) {
      setState(() {
        _hasPin = hasPin;
        _hasPattern = hasPattern;
        _fingerprintEnabled = fpEnabled;
        _faceLockEnabled = faceEnabled;
        // If device has generic biometrics, allow fingerprint
        _hasFpHardware = fpHardware || bioSupported;
        _loading = false;
      });
    }
  }

  void _finishSetup() async {
    await SecurityService.setCompletedSecuritySetup(widget.email, true);
    await SecurityService.setLastActiveEmail(widget.email);

    if (!mounted) return;

    if (widget.isPostRegistration) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🎉 Security setup configured! Welcome to TrueFile."),
          backgroundColor: Colors.green,
        ),
      );
      final session = await SecurityService.getUserSession();
      if (!mounted) return;
      final role = session?['role'] ?? 'user';
      final name = session?['name'] ?? widget.name;

      if (role == 'admin') {
        Navigator.pushNamedAndRemoveUntil(
          context,
          "/admin",
          (route) => false,
          arguments: {"email": widget.email, "name": name},
        );
      } else {
        Navigator.pushNamedAndRemoveUntil(
          context,
          "/home",
          (route) => false,
          arguments: {"email": widget.email, "name": name},
        );
      }
    } else {
      Navigator.pop(context, true);
    }
  }

  void _skipForNow() async {
    await SecurityService.setCompletedSecuritySetup(widget.email, true);
    if (!mounted) return;

    if (widget.isPostRegistration) {
      final session = await SecurityService.getUserSession();
      if (!mounted) return;
      final role = session?['role'] ?? 'user';
      final name = session?['name'] ?? widget.name;

      if (role == 'admin') {
        Navigator.pushNamedAndRemoveUntil(
          context,
          "/admin",
          (route) => false,
          arguments: {"email": widget.email, "name": name},
        );
      } else {
        Navigator.pushNamedAndRemoveUntil(
          context,
          "/home",
          (route) => false,
          arguments: {"email": widget.email, "name": name},
        );
      }
    } else {
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "App Security",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        automaticallyImplyLeading: !widget.isPostRegistration,
        leading: widget.isPostRegistration
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5B82A).withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.shield_outlined, color: Color(0xFFF5B82A), size: 30),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Protect Your Reports",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "PIN & Pattern are optional. You can set one, both, or use Biometrics (Fingerprint / Face Lock).",
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section 1: Quick Locks (PIN & Pattern)
                    const Text(
                      "PIN & PATTERN (OPTIONAL)",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // PIN Tile
                    _buildLockTile(
                      icon: Icons.dialpad_rounded,
                      title: "4-Digit PIN Lock",
                      subtitle: _hasPin ? "PIN is active & verified" : "Set a 4-digit numeric code",
                      isConfigured: _hasPin,
                      onSetup: () async {
                        final ok = await SetPinDialog.show(context, email: widget.email);
                        if (ok == true) _loadState();
                      },
                      onRemove: _hasPin
                          ? () async {
                              await SecurityService.removePin(widget.email);
                              _loadState();
                            }
                          : null,
                    ),
                    const SizedBox(height: 12),

                    // Pattern Tile
                    _buildLockTile(
                      icon: Icons.pattern_rounded,
                      title: "Pattern Lock",
                      subtitle: _hasPattern ? "Pattern lock is active" : "Draw an unlock pattern on a 3x3 grid",
                      isConfigured: _hasPattern,
                      onSetup: () async {
                        final ok = await SetPatternDialog.show(context, email: widget.email);
                        if (ok == true) _loadState();
                      },
                      onRemove: _hasPattern
                          ? () async {
                              await SecurityService.removePattern(widget.email);
                              _loadState();
                            }
                          : null,
                    ),
                    const SizedBox(height: 28),

                    // Section 2: Biometrics
                    const Text(
                      "BIOMETRIC SECURITY",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Fingerprint Switch
                    _buildBiometricTile(
                      icon: Icons.fingerprint_rounded,
                      title: "Fingerprint Unlock",
                      subtitle: _hasFpHardware
                          ? "Unlock instantly using your fingerprint"
                          : "Fingerprint sensor not detected on this device",
                      enabled: _fingerprintEnabled,
                      available: _hasFpHardware,
                      onChanged: (val) async {
                        if (val) {
                          final didAuth = await SecurityService.authenticateWithBiometrics(
                            reason: "Scan your fingerprint to activate unlock",
                          );
                          if (!didAuth) return;
                        }
                        await SecurityService.setFingerprintEnabled(widget.email, val);
                        setState(() => _fingerprintEnabled = val);
                      },
                    ),
                    const SizedBox(height: 12),

                    // Face Lock Switch
                    _buildBiometricTile(
                      icon: Icons.face_rounded,
                      title: "Face Lock",
                      subtitle: _faceLockEnabled
                          ? "Phone lockscreen Face Lock is active for TrueFile"
                          : "Unlock TrueFile using your phone's lockscreen Face Lock",
                      enabled: _faceLockEnabled,
                      available: true,
                      onChanged: (val) async {
                        if (val) {
                          // Authenticate using device's native lockscreen Face Unlock / Biometrics
                          final ok = await SecurityService.authenticateWithBiometrics(
                            reason: "Look at your screen or scan biometrics to activate Face Lock for TrueFile",
                            biometricOnly: true,
                          );
                          if (ok == true) {
                            await SecurityService.setFaceLockEnabled(widget.email, true);
                            if (mounted) setState(() => _faceLockEnabled = true);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("✅ Phone Face Lock activated for TrueFile!"),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            }
                          } else {
                            if (mounted) setState(() => _faceLockEnabled = false);
                          }
                        } else {
                          await SecurityService.setFaceLockEnabled(widget.email, false);
                          if (mounted) setState(() => _faceLockEnabled = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Face Lock turned off."),
                                backgroundColor: Color(0xFF64748B),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 36),

                    // Action Buttons
                    PrimaryButton(
                      text: widget.isPostRegistration ? "Save & Continue" : "Done",
                      isLoading: false,
                      onPressed: _finishSetup,
                    ),
                    if (widget.isPostRegistration) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: _skipForNow,
                          child: const Text(
                            "Skip for now (You can set it in Profile)",
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLockTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isConfigured,
    required VoidCallback onSetup,
    VoidCallback? onRemove,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isConfigured
                    ? const Color(0xFF10B981).withValues(alpha: 0.1)
                    : const Color(0xFF0F172A).withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isConfigured ? const Color(0xFF10B981) : const Color(0xFF0F172A),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (isConfigured) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "ACTIVE",
                            style: TextStyle(
                              color: Colors.green,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            if (isConfigured) ...[
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF0F172A)),
                tooltip: "Change",
                onPressed: onSetup,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFEF4444)),
                tooltip: "Remove",
                onPressed: onRemove,
              ),
            ] else ...[
              ElevatedButton(
                onPressed: onSetup,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: const Color(0xFFF5B82A),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: const Text("Set Up", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool enabled,
    required bool available,
    required ValueChanged<bool> onChanged,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: enabled
                    ? const Color(0xFF10B981).withValues(alpha: 0.1)
                    : const Color(0xFF0F172A).withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: enabled ? const Color(0xFF10B981) : const Color(0xFF0F172A),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: available ? Colors.grey[600] : Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: enabled,
              activeThumbColor: const Color(0xFFF5B82A),
              activeTrackColor: const Color(0xFF0F172A),
              onChanged: available ? onChanged : null,
            ),
          ],
        ),
      ),
    );
  }
}

