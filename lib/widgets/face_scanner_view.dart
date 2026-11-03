import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';
import '../services/face_biometric_service.dart';

enum FaceScanMode {
  register, // Multi-angle interactive enrollment (Straight -> Turn Left -> Turn Right)
  verify,   // Fast unlock verification
}

enum EnrollmentStep {
  frontal,    // Step 1: Look straight into the camera
  turnLeft,   // Step 2: Turn head slightly left
  turnRight,  // Step 3: Turn head slightly right
  saving,     // Step 4: Saving biometric signature
  completed,
}

class FaceScannerModal extends StatefulWidget {
  final String email;
  final FaceScanMode mode;
  final ValueChanged<bool> onComplete;

  const FaceScannerModal({
    super.key,
    required this.email,
    required this.mode,
    required this.onComplete,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String email,
    FaceScanMode mode = FaceScanMode.verify,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => FaceScannerModal(
        email: email,
        mode: mode,
        onComplete: (success) => Navigator.pop(context, success),
      ),
    );
  }

  @override
  State<FaceScannerModal> createState() => _FaceScannerModalState();
}

class _FaceScannerModalState extends State<FaceScannerModal>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  bool _isSuccess = false;
  bool _isError = false;

  EnrollmentStep _enrollmentStep = EnrollmentStep.frontal;
  String _statusTitle = "Align face in the frame";
  String _statusSubtitle = "Hold the camera at eye level";
  double _progress = 0.0;
  int _countdown = 4;
  Timer? _countdownTimer;

  // Stored descriptors across multi-angle poses
  DualFaceDescriptor? _frontalDual;
  DualFaceDescriptor? _leftDual;
  DualFaceDescriptor? _rightDual;

  late AnimationController _beamController;
  late Animation<double> _beamAnimation;

  @override
  void initState() {
    super.initState();
    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _beamAnimation = Tween<double>(begin: -1.0, end: 1.0).animate(
      CurvedAnimation(parent: _beamController, curve: Curves.easeInOut),
    );

    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      CameraDescription? frontCamera = _cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.isNotEmpty ? _cameras.first : throw Exception("No camera found"),
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });

      if (widget.mode == FaceScanMode.register) {
        _startEnrollmentStep(EnrollmentStep.frontal);
      } else {
        _startVerificationCountdown();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusTitle = "Camera Unavailable";
        _statusSubtitle = "Please check camera permissions or use PIN.";
        _isError = true;
      });
    }
  }

  // ==================================================
  // 📸 MULTI-ANGLE INTERACTIVE REGISTRATION FLOW
  // ==================================================
  void _startEnrollmentStep(EnrollmentStep step) {
    _countdownTimer?.cancel();
    _enrollmentStep = step;
    _countdown = 4; // 4 seconds relaxed countdown
    _isCapturing = false;
    _isError = false;

    switch (step) {
      case EnrollmentStep.frontal:
        _statusTitle = "Step 1/3: Look Straight Ahead";
        _statusSubtitle = "Keep face in the oval and tap Capture Center";
        _progress = 0.20;
        break;
      case EnrollmentStep.turnLeft:
        _statusTitle = "Step 2/3: Turn Head Left 👈";
        _statusSubtitle = "Turn face ~15° to the left and tap Capture Left";
        _progress = 0.50;
        break;
      case EnrollmentStep.turnRight:
        _statusTitle = "Step 3/3: Turn Head Right 👉";
        _statusSubtitle = "Turn face ~15° to the right and tap Capture Right";
        _progress = 0.80;
        break;
      default:
        break;
    }

    if (mounted) setState(() {});

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
      } else {
        timer.cancel();
        _executeStepCapture(step);
      }
    });
  }

  Future<void> _executeStepCapture(EnrollmentStep step) async {
    _countdownTimer?.cancel();
    if (_isCapturing || _cameraController == null || !_cameraController!.value.isInitialized) return;
    setState(() {
      _isCapturing = true;
      _statusTitle = "Analyzing facial pose...";
      _statusSubtitle = "Hold steady for a moment";
    });

    try {
      DualFaceDescriptor? dual;
      // Capture with micro-shake recovery (try up to 2 frames 150ms apart)
      for (int attempt = 1; attempt <= 2; attempt++) {
        final photo = await _cameraController!.takePicture();
        final file = File(photo.path);
        final d = await FaceBiometricService.extractDualDescriptors(file);
        if (d.success && (d.embedding192 != null || d.descriptor481 != null)) {
          dual = d;
          break;
        }
        if (attempt < 2) await Future.delayed(const Duration(milliseconds: 150));
      }

      if (!mounted) return;

      if (dual == null || !dual.success || (dual.embedding192 == null && dual.descriptor481 == null)) {
        // Face was occluded or moved away
        setState(() {
          _isCapturing = false;
          _isError = true;
          _statusTitle = "Face Not Detected";
          _statusSubtitle = dual?.errorMessage ?? "Keep your face inside the frame and tap Capture.";
        });
        HapticFeedback.vibrate();
        return;
      }

      HapticFeedback.mediumImpact();

      if (step == EnrollmentStep.frontal) {
        _frontalDual = dual;
        setState(() {
          _isCapturing = false;
          _statusTitle = "✅ Straight Face Captured!";
          _statusSubtitle = "Great! Next, turn your head slightly left.";
        });
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) _startEnrollmentStep(EnrollmentStep.turnLeft);
      } else if (step == EnrollmentStep.turnLeft) {
        _leftDual = dual;
        setState(() {
          _isCapturing = false;
          _statusTitle = "✅ Left Profile Captured!";
          _statusSubtitle = "Awesome! Now turn your head slightly right.";
        });
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) _startEnrollmentStep(EnrollmentStep.turnRight);
      } else if (step == EnrollmentStep.turnRight) {
        _rightDual = dual;
        setState(() {
          _isCapturing = false;
          _statusTitle = "✅ All 3 Angles Captured!";
          _statusSubtitle = "Saving multi-pose biometric profile...";
          _progress = 0.95;
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) _saveEnrollmentAndFinish();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _isError = true;
        _statusTitle = "Camera Error";
        _statusSubtitle = "Tap Capture to try again.";
      });
    }
  }

  Future<void> _saveEnrollmentAndFinish() async {
    setState(() {
      _enrollmentStep = EnrollmentStep.saving;
      _statusTitle = "Saving Multi-Pose Profile...";
      _statusSubtitle = "Encrypting & syncing to cloud database...";
    });

    try {
      final template = MultiPoseFaceTemplate(
        frontal192: _frontalDual?.embedding192,
        left192: _leftDual?.embedding192,
        right192: _rightDual?.embedding192,
        frontalSpatial481: _frontalDual?.descriptor481,
        leftSpatial481: _leftDual?.descriptor481,
        rightSpatial481: _rightDual?.descriptor481,
      );

      await SecurityService.saveFaceTemplate(widget.email, template);

      if (!mounted) return;

      HapticFeedback.heavyImpact();
      setState(() {
        _enrollmentStep = EnrollmentStep.completed;
        _isSuccess = true;
        _progress = 1.0;
        _statusTitle = "✅ Face Registered Successfully!";
        _statusSubtitle = "Multi-angle facial recognition is now active.";
      });

      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) {
        widget.onComplete(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusTitle = "Save Error";
        _statusSubtitle = "Failed to save profile: $e";
      });
    }
  }

  // ==================================================
  // 🔐 GUIDED UNLOCK VERIFICATION FLOW
  // ==================================================
  void _startVerificationCountdown() {
    _countdownTimer?.cancel();
    _countdown = 3; // 3 seconds to position face comfortably
    _isCapturing = false;
    _isError = false;
    _statusTitle = "Position Your Face";
    _statusSubtitle = "Hold the camera steady in front of you";
    _progress = 0.30;

    if (mounted) setState(() {});

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
      } else {
        timer.cancel();
        _executeVerification();
      }
    });
  }

  Future<void> _executeVerification() async {
    _countdownTimer?.cancel();
    if (_isCapturing || _cameraController == null || !_cameraController!.value.isInitialized) return;
    setState(() {
      _isCapturing = true;
      _statusTitle = "Scanning Face...";
      _statusSubtitle = "Comparing with registered angles";
      _progress = 0.70;
    });

    try {
      bool isMatch = false;
      String? lastError;

      // Smart multi-frame scan: Try up to 3 rapid frames (180ms apart) to eliminate shutter jitter / micro-blur
      for (int attempt = 1; attempt <= 3; attempt++) {
        if (!mounted) return;
        try {
          final photo = await _cameraController!.takePicture();
          final file = File(photo.path);
          final dual = await FaceBiometricService.extractDualDescriptors(file);

          if (dual.success) {
            final match = await SecurityService.verifyFaceBiometric(widget.email, dual);
            if (match) {
              isMatch = true;
              break;
            }
          } else {
            lastError = dual.errorMessage;
          }
        } catch (err) {
          lastError = err.toString();
        }

        if (!isMatch && attempt < 3) {
          await Future.delayed(const Duration(milliseconds: 180));
        }
      }

      if (!mounted) return;

      if (isMatch) {
        HapticFeedback.heavyImpact();
        setState(() {
          _isCapturing = false;
          _isSuccess = true;
          _isError = false;
          _progress = 1.0;
          _statusTitle = "✅ Face Recognized!";
          _statusSubtitle = "Access Granted. Unlocking...";
        });
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) {
          widget.onComplete(true);
        }
      } else {
        setState(() {
          _isCapturing = false;
          _isError = true;
          _statusTitle = "❌ Face Not Recognized";
          _statusSubtitle = lastError ?? "Face did not match. Adjust angle & tap Try Again.";
        });
        HapticFeedback.vibrate();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _isError = true;
        _statusTitle = "Verification Error";
        _statusSubtitle = "Camera error: $e. Tap Try Again.";
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _beamController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  String _getCaptureButtonLabel() {
    if (widget.mode == FaceScanMode.verify) {
      return "Scan Now";
    }
    switch (_enrollmentStep) {
      case EnrollmentStep.frontal:
        return "📸 Capture Center Face";
      case EnrollmentStep.turnLeft:
        return "📸 Capture Left Face";
      case EnrollmentStep.turnRight:
        return "📸 Capture Right Face";
      default:
        return "Capture";
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRegister = widget.mode == FaceScanMode.register;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A), // Obsidian Black
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            children: [
              // Drag handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),

              // Step indicator chips (Registration only)
              if (isRegister) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildStepChip("1. Center", _enrollmentStep == EnrollmentStep.frontal, _frontalDual != null),
                    const SizedBox(width: 8),
                    _buildStepChip("2. Left 👈", _enrollmentStep == EnrollmentStep.turnLeft, _leftDual != null),
                    const SizedBox(width: 8),
                    _buildStepChip("3. Right 👉", _enrollmentStep == EnrollmentStep.turnRight, _rightDual != null),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Header Title & Subtitle
              Text(
                _statusTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isSuccess
                      ? const Color(0xFF10B981)
                      : _isError
                          ? const Color(0xFFEF4444)
                          : Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _statusSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isError ? const Color(0xFFFCA5A5) : const Color(0xFF94A3B8),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),

              // Camera Oval Scanner Frame
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(160),
                        border: Border.all(
                          color: _isSuccess
                              ? const Color(0xFF10B981)
                              : _isError
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFFF5B82A), // Gold
                          width: 3.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (_isSuccess
                                    ? const Color(0xFF10B981)
                                    : _isError
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFF5B82A))
                                .withValues(alpha: 0.35),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(156),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Live Camera Feed
                            if (_isCameraInitialized && _cameraController != null)
                              CameraPreview(_cameraController!)
                            else
                              Container(
                                color: const Color(0xFF1E293B),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFF5B82A),
                                  ),
                                ),
                              ),

                            // Subtle Dark Vignette Mask
                            Container(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  radius: 0.9,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.35),
                                  ],
                                ),
                              ),
                            ),

                            // Interactive Guidance Badge
                            if (!_isSuccess && !_isCapturing)
                              Align(
                                alignment: Alignment.topCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 18),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.70),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _getPoseIcon(),
                                          color: const Color(0xFFF5B82A),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _countdown > 0 ? "Auto-capture in ${_countdown}s" : "Tap Capture below",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                            // Scanning Beam
                            if (!_isSuccess)
                              AnimatedBuilder(
                                animation: _beamAnimation,
                                builder: (context, child) {
                                  return Align(
                                    alignment: Alignment(0.0, _beamAnimation.value),
                                    child: Container(
                                      height: 3,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Colors.transparent,
                                            Color(0xFFF5B82A),
                                            Colors.white,
                                            Color(0xFFF5B82A),
                                            Colors.transparent,
                                          ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFF5B82A).withValues(alpha: 0.8),
                                            blurRadius: 14,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),

                            // Capturing Spinner Overlay
                            if (_isCapturing)
                              Container(
                                color: Colors.black.withValues(alpha: 0.45),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFF5B82A),
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),

                            // Success Overlay Checkmark
                            if (_isSuccess)
                              Container(
                                color: const Color(0xFF10B981).withValues(alpha: 0.30),
                                child: const Center(
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF10B981),
                                    size: 80,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Progress Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progress.clamp(0.0, 1.0),
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isSuccess ? const Color(0xFF10B981) : const Color(0xFFF5B82A),
                    ),
                    minHeight: 5,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Big Dedicated Action Button (User has complete control!)
              if (!_isSuccess && !_isCapturing) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_isError) {
                          if (isRegister) {
                            _startEnrollmentStep(_enrollmentStep);
                          } else {
                            _startVerificationCountdown();
                          }
                        } else {
                          if (isRegister) {
                            _executeStepCapture(_enrollmentStep);
                          } else {
                            _executeVerification();
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isError ? const Color(0xFFEF4444) : const Color(0xFFF5B82A),
                        foregroundColor: _isError ? Colors.white : const Color(0xFF0F172A),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      icon: Icon(
                        _isError ? Icons.refresh_rounded : Icons.camera_alt_rounded,
                        size: 20,
                      ),
                      label: Text(
                        _isError ? "Try Again" : _getCaptureButtonLabel(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Cancel / Close Text Button
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getPoseIcon() {
    if (widget.mode == FaceScanMode.verify) return Icons.face_rounded;
    switch (_enrollmentStep) {
      case EnrollmentStep.frontal:
        return Icons.person_rounded;
      case EnrollmentStep.turnLeft:
        return Icons.arrow_back_rounded;
      case EnrollmentStep.turnRight:
        return Icons.arrow_forward_rounded;
      default:
        return Icons.check_circle_rounded;
    }
  }

  Widget _buildStepChip(String label, bool isActive, bool isDone) {
    Color bg = Colors.white.withValues(alpha: 0.08);
    Color border = Colors.white.withValues(alpha: 0.15);
    Color text = const Color(0xFF94A3B8);

    if (isDone) {
      bg = const Color(0xFF10B981).withValues(alpha: 0.2);
      border = const Color(0xFF10B981);
      text = const Color(0xFF10B981);
    } else if (isActive) {
      bg = const Color(0xFFF5B82A).withValues(alpha: 0.2);
      border = const Color(0xFFF5B82A);
      text = const Color(0xFFF5B82A);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
