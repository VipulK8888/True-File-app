import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PinLockView extends StatefulWidget {
  final int pinLength;
  final ValueChanged<String> onPinComplete;
  final ValueChanged<String>? onPinChanged;
  final bool isError;
  final Color activeColor;
  final Color inactiveColor;
  final Color errorColor;

  const PinLockView({
    super.key,
    this.pinLength = 4,
    required this.onPinComplete,
    this.onPinChanged,
    this.isError = false,
    this.activeColor = const Color(0xFFF5B82A), // TrueFile Gold
    this.inactiveColor = const Color(0xFFCBD5E1), // Slate 300
    this.errorColor = const Color(0xFFEF4444),    // Error Red
  });

  @override
  State<PinLockView> createState() => PinLockViewState();
}

class PinLockViewState extends State<PinLockView> with SingleTickerProviderStateMixin {
  String _currentPin = '';
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 12.0)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);
  }

  @override
  void didUpdateWidget(covariant PinLockView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isError && !oldWidget.isError) {
      triggerErrorShake();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void clear() {
    setState(() {
      _currentPin = '';
    });
    widget.onPinChanged?.call(_currentPin);
  }

  void triggerErrorShake() {
    HapticFeedback.heavyImpact();
    _shakeController.forward(from: 0.0).then((_) {
      _shakeController.reverse();
      clear();
    });
  }

  void _onDigitPressed(String digit) {
    if (_currentPin.length >= widget.pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _currentPin += digit;
    });
    widget.onPinChanged?.call(_currentPin);

    if (_currentPin.length == widget.pinLength) {
      widget.onPinComplete(_currentPin);
    }
  }

  void _onBackspacePressed() {
    if (_currentPin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentPin = _currentPin.substring(0, _currentPin.length - 1);
    });
    widget.onPinChanged?.call(_currentPin);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Dots Indicator with Shake Animation
        AnimatedBuilder(
          animation: _shakeAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(_shakeAnimation.value * (_shakeController.value > 0.5 ? -1 : 1), 0),
              child: child,
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.pinLength, (index) {
              final isFilled = index < _currentPin.length;
              final color = widget.isError
                  ? widget.errorColor
                  : isFilled
                      ? widget.activeColor
                      : widget.inactiveColor.withValues(alpha: 0.4);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 12),
                width: isFilled ? 18 : 14,
                height: isFilled ? 18 : 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isFilled ? color : Colors.transparent,
                  border: Border.all(
                    color: color,
                    width: 2.0,
                  ),
                  boxShadow: isFilled
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          )
                        ]
                      : null,
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 36),

        // Keypad (3x4)
        _buildKeypad(),
      ],
    );
  }

  Widget _buildKeypad() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeyButton('1'),
              _buildKeyButton('2'),
              _buildKeyButton('3'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeyButton('4'),
              _buildKeyButton('5'),
              _buildKeyButton('6'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeyButton('7'),
              _buildKeyButton('8'),
              _buildKeyButton('9'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Clear / Empty Key
              _currentPin.isNotEmpty
                  ? _buildActionKey(
                      icon: Icons.clear_rounded,
                      onTap: clear,
                    )
                  : const SizedBox(width: 72, height: 72),
              _buildKeyButton('0'),
              // Backspace Key
              _buildActionKey(
                icon: Icons.backspace_outlined,
                onTap: _onBackspacePressed,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyButton(String text) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onDigitPressed(text),
        borderRadius: BorderRadius.circular(36),
        splashColor: widget.activeColor.withValues(alpha: 0.2),
        highlightColor: widget.activeColor.withValues(alpha: 0.1),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(
              color: const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 26,
            color: const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

