import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PatternLockView extends StatefulWidget {
  final int dimension; // Default 3 (for 3x3 grid)
  final double dotRadius;
  final double hitRadius;
  final Color activeColor;
  final Color normalColor;
  final Color errorColor;
  final ValueChanged<List<int>> onPatternEntered;
  final VoidCallback? onPatternStarted;
  final bool isError;
  final bool enabled;

  const PatternLockView({
    super.key,
    this.dimension = 3,
    this.dotRadius = 10.0,
    this.hitRadius = 32.0,
    this.activeColor = const Color(0xFFF5B82A), // TrueFile Gold
    this.normalColor = const Color(0xFF94A3B8), // Slate 400
    this.errorColor = const Color(0xFFEF4444),  // Error Red
    required this.onPatternEntered,
    this.onPatternStarted,
    this.isError = false,
    this.enabled = true,
  });

  @override
  State<PatternLockView> createState() => PatternLockViewState();
}

class PatternLockViewState extends State<PatternLockView> {
  final List<int> _selectedIndices = [];
  Offset? _currentTouchPosition;

  void clear() {
    setState(() {
      _selectedIndices.clear();
      _currentTouchPosition = null;
    });
  }

  int? _findHitNode(Offset touchPosition, Size size) {
    final cellWidth = size.width / widget.dimension;
    final cellHeight = size.height / widget.dimension;

    for (int i = 0; i < widget.dimension * widget.dimension; i++) {
      final col = i % widget.dimension;
      final row = i ~/ widget.dimension;
      final center = Offset(
        col * cellWidth + cellWidth / 2,
        row * cellHeight + cellHeight / 2,
      );

      final distance = (touchPosition - center).distance;
      if (distance <= widget.hitRadius) {
        return i;
      }
    }
    return null;
  }

  void _onPanStart(DragStartDetails details, Size size) {
    if (!widget.enabled) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndices.clear();
      final hitIndex = _findHitNode(details.localPosition, size);
      if (hitIndex != null) {
        _selectedIndices.add(hitIndex);
      }
      _currentTouchPosition = details.localPosition;
    });
    widget.onPatternStarted?.call();
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (!widget.enabled) return;
    final hitIndex = _findHitNode(details.localPosition, size);

    setState(() {
      _currentTouchPosition = details.localPosition;
      if (hitIndex != null && !_selectedIndices.contains(hitIndex)) {
        HapticFeedback.lightImpact();
        _selectedIndices.add(hitIndex);
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    setState(() {
      _currentTouchPosition = null;
    });
    if (_selectedIndices.isNotEmpty) {
      widget.onPatternEntered(List.unmodifiable(_selectedIndices));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onPanStart: (d) => _onPanStart(d, size),
            onPanUpdate: (d) => _onPanUpdate(d, size),
            onPanEnd: _onPanEnd,
            child: CustomPaint(
              size: size,
              painter: _PatternPainter(
                dimension: widget.dimension,
                selectedIndices: _selectedIndices,
                currentTouchPosition: _currentTouchPosition,
                dotRadius: widget.dotRadius,
                activeColor: widget.isError ? widget.errorColor : widget.activeColor,
                normalColor: widget.normalColor,
                isError: widget.isError,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  final int dimension;
  final List<int> selectedIndices;
  final Offset? currentTouchPosition;
  final double dotRadius;
  final Color activeColor;
  final Color normalColor;
  final bool isError;

  _PatternPainter({
    required this.dimension,
    required this.selectedIndices,
    required this.currentTouchPosition,
    required this.dotRadius,
    required this.activeColor,
    required this.normalColor,
    required this.isError,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / dimension;
    final cellHeight = size.height / dimension;

    // Cache node centers
    final centers = <int, Offset>{};
    for (int i = 0; i < dimension * dimension; i++) {
      final col = i % dimension;
      final row = i ~/ dimension;
      centers[i] = Offset(
        col * cellWidth + cellWidth / 2,
        row * cellHeight + cellHeight / 2,
      );
    }

    // 1. Draw connecting lines between selected nodes
    if (selectedIndices.isNotEmpty) {
      final linePaint = Paint()
        ..color = activeColor.withValues(alpha: 0.8)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final path = Path();
      path.moveTo(centers[selectedIndices.first]!.dx, centers[selectedIndices.first]!.dy);
      for (int i = 1; i < selectedIndices.length; i++) {
        final pt = centers[selectedIndices[i]]!;
        path.lineTo(pt.dx, pt.dy);
      }

      // Draw floating line to finger
      if (currentTouchPosition != null) {
        path.lineTo(currentTouchPosition!.dx, currentTouchPosition!.dy);
      }

      canvas.drawPath(path, linePaint);
    }

    // 2. Draw dots and rings
    for (int i = 0; i < dimension * dimension; i++) {
      final center = centers[i]!;
      final isSelected = selectedIndices.contains(i);

      if (isSelected) {
        // Outer glow/ring
        final ringPaint = Paint()
          ..color = activeColor.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, dotRadius * 2.8, ringPaint);

        final strokePaint = Paint()
          ..color = activeColor
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(center, dotRadius * 2.8, strokePaint);

        // Center dot
        final dotPaint = Paint()
          ..color = activeColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, dotRadius, dotPaint);
      } else {
        // Idle dot
        final idlePaint = Paint()
          ..color = normalColor.withValues(alpha: 0.5)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, dotRadius * 0.7, idlePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) {
    return oldDelegate.selectedIndices != selectedIndices ||
        oldDelegate.currentTouchPosition != currentTouchPosition ||
        oldDelegate.isError != isError;
  }
}

