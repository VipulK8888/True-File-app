import 'package:flutter/material.dart';
import '../services/security_service.dart';
import '../widgets/security_dialogs.dart';
import 'app_lock_screen.dart';

class SecuritySettingsScreen extends StatefulWidget {
  final String email;
  final String name;

  const SecuritySettingsScreen({
    super.key,
    required this.email,
    required this.name,
  });

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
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
        _hasFpHardware = fpHardware || bioSupported;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "Security & App Lock",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Status summary card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Active Protection Methods",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildStatusPill("PIN Lock", _hasPin),
                            _buildStatusPill("Pattern Lock", _hasPattern),
                            _buildStatusPill("Fingerprint", _fingerprintEnabled),
                            _buildStatusPill("Face Lock", _faceLockEnabled),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Section: App Lock Options
                  const Text(
                    "LOCK OPTIONS (PIN & PATTERN)",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4-Digit PIN Card
                  _buildLockCard(
                    icon: Icons.dialpad_rounded,
                    title: "4-Digit PIN",
                    subtitle: _hasPin ? "Configured & Active" : "Not set (Optional)",
                    isActive: _hasPin,
                    onConfigure: () async {
                      final ok = await SetPinDialog.show(context, email: widget.email);
                      if (ok == true) _loadState();
                    },
                    onRemove: _hasPin
                        ? () async {
                            final confirm = await _showConfirmDialog(
                              "Remove PIN",
                              "Are you sure you want to disable 4-digit PIN lock?",
                            );
                            if (confirm == true) {
                              await SecurityService.removePin(widget.email);
                              _loadState();
                            }
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),

                  // Pattern Lock Card
                  _buildLockCard(
                    icon: Icons.pattern_rounded,
                    title: "Pattern Lock",
                    subtitle: _hasPattern ? "Configured & Active" : "Not set (Optional)",
                    isActive: _hasPattern,
                    onConfigure: () async {
                      final ok = await SetPatternDialog.show(context, email: widget.email);
                      if (ok == true) _loadState();
                    },
                    onRemove: _hasPattern
                        ? () async {
                            final confirm = await _showConfirmDialog(
                              "Remove Pattern Lock",
                              "Are you sure you want to disable Pattern lock?",
                            );
                            if (confirm == true) {
                              await SecurityService.removePattern(widget.email);
                              _loadState();
                            }
                          }
                        : null,
                  ),
                  const SizedBox(height: 24),

                  // Section: Biometrics
                  const Text(
                    "BIOMETRICS (HARDWARE SECURITY)",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Fingerprint Tile
                  _buildSwitchCard(
                    icon: Icons.fingerprint_rounded,
                    title: "Fingerprint Unlock",
                    subtitle: _hasFpHardware
                        ? "Unlock TrueFile using device fingerprint sensor"
                        : "Fingerprint sensor not available on this device",
                    enabled: _fingerprintEnabled,
                    available: _hasFpHardware,
                    onChanged: (val) async {
                      if (val) {
                        final ok = await SecurityService.authenticateWithBiometrics(
                          reason: "Authenticate to enable Fingerprint Unlock",
                        );
                        if (!ok) return;
                      }
                      await SecurityService.setFingerprintEnabled(widget.email, val);
                      setState(() => _fingerprintEnabled = val);
                    },
                  ),
                  const SizedBox(height: 12),

                  // Face Lock Tile — Uses Phone's Native Lockscreen Face Lock
                  _buildSwitchCard(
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
                        // Turning OFF: Clear face lock locally & sync to backend database
                        await SecurityService.setFaceLockEnabled(widget.email, false);
                        if (mounted) setState(() => _faceLockEnabled = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Face Lock turned off & cleared from database."),
                              backgroundColor: Color(0xFF64748B),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 28),

                  // Section: Account Credentials (Password change for old/new users)
                  const Text(
                    "ACCOUNT CREDENTIALS",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    color: Colors.white,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5B82A).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.password_rounded, color: Color(0xFF0F172A), size: 24),
                      ),
                      title: const Text(
                        "Change Password",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: const Text(
                        "Update your account sign-in password",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                      onTap: () => ChangePasswordDialog.show(context, email: widget.email),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Test Lock Button
                  if (_hasPin || _hasPattern || _fingerprintEnabled || _faceLockEnabled) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final unlocked = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppLockScreen(
                              email: widget.email,
                              autoBiometric: false,
                              isModal: true,
                            ),
                          ),
                        );
                        if (!context.mounted) return;
                        if (unlocked == true) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("🎉 Lock verified successfully!"),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.lock_open_rounded, color: Color(0xFF0F172A)),
                      label: const Text(
                        "Test App Lock Screen",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        side: const BorderSide(color: Color(0xFF0F172A), width: 1.5),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusPill(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF10B981).withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active
              ? const Color(0xFF10B981).withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.circle_outlined,
            size: 14,
            color: active ? const Color(0xFF10B981) : Colors.white60,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.white60,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required VoidCallback onConfigure,
    VoidCallback? onRemove,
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
                color: isActive
                    ? const Color(0xFF10B981).withValues(alpha: 0.1)
                    : const Color(0xFF0F172A).withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isActive ? const Color(0xFF10B981) : const Color(0xFF0F172A),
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
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isActive ? const Color(0xFF10B981) : Colors.grey[600],
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            if (isActive) ...[
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF0F172A)),
                tooltip: "Change",
                onPressed: onConfigure,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFEF4444)),
                tooltip: "Disable",
                onPressed: onRemove,
              ),
            ] else ...[
              ElevatedButton(
                onPressed: onConfigure,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: const Color(0xFFF5B82A),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: const Text("Configure", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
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
                  const SizedBox(height: 2),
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

  Future<bool?> _showConfirmDialog(String title, String content) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text("Remove"),
          ),
        ],
      ),
    );
  }
}

