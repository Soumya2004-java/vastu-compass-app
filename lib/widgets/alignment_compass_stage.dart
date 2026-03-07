import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AlignmentCompassStage extends StatefulWidget {
  const AlignmentCompassStage({
    super.key,
    required this.heading,
    required this.imagePath,
    required this.imageSize,
    required this.rotationTurns,
    required this.scale,
    required this.offsetX,
    required this.offsetY,
    required this.manualPoints,
    required this.onPointSelected,
    required this.onPointUpdated,
  });

  final double heading;
  final String imagePath;
  final Size? imageSize;
  final double rotationTurns;
  final double scale;
  final double offsetX;
  final double offsetY;
  final List<Offset> manualPoints;
  final ValueChanged<Offset> onPointSelected;
  final void Function(int index, Offset point) onPointUpdated;

  @override
  State<AlignmentCompassStage> createState() => _AlignmentCompassStageState();
}

class _AlignmentCompassStageState extends State<AlignmentCompassStage> {
  static const double _dragHitRadiusPx = 30;
  static const double _secondaryClickYOffsetPx = 8;
  int? _draggingManualPointIndex;
  Offset? _touchCursorLocal;

  Offset _normalizedFromLocal(Offset local, double stageSide) {
    final clampedPx = Offset(
      local.dx.clamp(0.0, stageSide),
      local.dy.clamp(0.0, stageSide),
    );
    return Offset(
      (clampedPx.dx / stageSide).clamp(0.0, 1.0),
      (clampedPx.dy / stageSide).clamp(0.0, 1.0),
    );
  }

  Offset _clampedLocal(Offset local, double stageSide) {
    return Offset(
      local.dx.clamp(0.0, stageSide),
      local.dy.clamp(0.0, stageSide),
    );
  }

  int? _findNearestIndex(List<Offset> points, Offset local, double stageSide) {
    if (points.isEmpty) return null;
    var nearestIndex = -1;
    var nearestDistanceSquared = double.infinity;
    for (var i = 0; i < points.length; i++) {
      final px = Offset(points[i].dx * stageSide, points[i].dy * stageSide);
      final dx = local.dx - px.dx;
      final dy = local.dy - px.dy;
      final distanceSquared = dx * dx + dy * dy;
      if (distanceSquared < nearestDistanceSquared) {
        nearestDistanceSquared = distanceSquared;
        nearestIndex = i;
      }
    }
    if (nearestIndex < 0 ||
        nearestDistanceSquared > (_dragHitRadiusPx * _dragHitRadiusPx)) {
      return null;
    }
    return nearestIndex;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stageSide = math.min(constraints.maxWidth, constraints.maxHeight);
        final stageSize = Size(stageSide, stageSide);
        final aspectRatio =
            widget.imageSize == null || widget.imageSize!.height == 0
            ? 1.0
            : widget.imageSize!.width / widget.imageSize!.height;
        final imageHeight =
            stageSide / math.sqrt((aspectRatio * aspectRatio) + 1);
        final imageWidth = imageHeight * aspectRatio;
        final effectiveScale = math.min(widget.scale, 1.0);
        final manualTranslate = Offset(
          widget.offsetX * stageSide * 0.25,
          widget.offsetY * stageSide * 0.25,
        );
        final translate = manualTranslate;

        return SizedBox(
          width: stageSide,
          height: stageSide,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              final local = _clampedLocal(details.localPosition, stageSide);
              final nearestManual = _findNearestIndex(
                widget.manualPoints,
                local,
                stageSide,
              );
              setState(() => _touchCursorLocal = local);
              if (nearestManual != null) return;
              widget.onPointSelected(_normalizedFromLocal(local, stageSide));
            },
            onSecondaryTapDown: (details) {
              final belowCursor = _clampedLocal(
                details.localPosition +
                    const Offset(0, _secondaryClickYOffsetPx),
                stageSide,
              );
              final nearestManual = _findNearestIndex(
                widget.manualPoints,
                belowCursor,
                stageSide,
              );
              setState(() => _touchCursorLocal = belowCursor);
              if (nearestManual != null) return;
              widget.onPointSelected(
                _normalizedFromLocal(belowCursor, stageSide),
              );
            },
            onTapUp: (_) {
              setState(() => _touchCursorLocal = null);
            },
            onTapCancel: () {
              setState(() => _touchCursorLocal = null);
            },
            onPanStart: (details) {
              setState(() => _touchCursorLocal = details.localPosition);
              _draggingManualPointIndex = _findNearestIndex(
                widget.manualPoints,
                details.localPosition,
                stageSide,
              );
            },
            onPanUpdate: (details) {
              final local = details.localPosition;
              setState(() => _touchCursorLocal = local);
              final index = _draggingManualPointIndex;
              if (index == null) return;
              widget.onPointUpdated(
                index,
                _normalizedFromLocal(local, stageSide),
              );
            },
            onPanEnd: (_) {
              setState(() {
                _draggingManualPointIndex = null;
                _touchCursorLocal = null;
              });
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: translate,
                  child: Transform.rotate(
                    angle: widget.rotationTurns * math.pi,
                    child: Transform.scale(
                      scale: effectiveScale,
                      child: Image.file(
                        File(widget.imagePath),
                        width: imageWidth,
                        height: imageHeight,
                        fit: BoxFit.contain,
                        opacity: const AlwaysStoppedAnimation(0.78),
                      ),
                    ),
                  ),
                ),
                CustomPaint(
                  size: stageSize,
                  painter: _AlignmentOverlayPainter(
                    manualPoints: widget.manualPoints,
                    activePointIndex: _draggingManualPointIndex,
                    touchCursorLocal: _touchCursorLocal,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AlignmentOverlayPainter extends CustomPainter {
  _AlignmentOverlayPainter({
    required this.manualPoints,
    required this.activePointIndex,
    required this.touchCursorLocal,
  });

  final List<Offset> manualPoints;
  final int? activePointIndex;
  final Offset? touchCursorLocal;

  @override
  void paint(Canvas canvas, Size size) {
    final pointsPx = manualPoints
        .map((p) => Offset(p.dx * size.width, p.dy * size.height))
        .toList();
    final orderedPointsPx = pointsPx.length == 4
        ? _orderCornersClockwise(pointsPx)
        : pointsPx;

    final String guideLabel = pointsPx.length < 4
        ? 'Tap 4 corners. Drag any corner to stretch manually.'
        : 'Drag any corner point to refine alignment.';

    final guideText = TextPainter(
      text: TextSpan(
        text: guideLabel,
        style: const TextStyle(
          color: Color(0xFFEAF8FF),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 24);

    guideText.paint(canvas, const Offset(12, 12));

    final markerPaint = Paint()..color = const Color(0xFF1FC8FF);
    final linePaint = Paint()
      ..color = const Color(0xFF32E1FF)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;
    final lineGlowPaint = Paint()
      ..color = const Color(0x7032E1FF)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final diagonalPaint = Paint()
      ..color = const Color(0x66FFE08A)
      ..strokeWidth = 1.4;
    final areaFill = Paint()..color = const Color(0x3332E1FF);
    final handleOuterPaint = Paint()..color = Colors.white;
    final handleActivePaint = Paint()..color = const Color(0xFFFFD166);
    final touchCrossPaint = Paint()
      ..color = const Color(0xFFFFD166)
      ..strokeWidth = 1.8;

    if (orderedPointsPx.length == 4) {
      final fillPath = Path()
        ..moveTo(orderedPointsPx[0].dx, orderedPointsPx[0].dy)
        ..lineTo(orderedPointsPx[1].dx, orderedPointsPx[1].dy)
        ..lineTo(orderedPointsPx[2].dx, orderedPointsPx[2].dy)
        ..lineTo(orderedPointsPx[3].dx, orderedPointsPx[3].dy)
        ..close();
      canvas.drawPath(fillPath, areaFill);
    }

    if (orderedPointsPx.length >= 2) {
      canvas.drawLine(orderedPointsPx[0], orderedPointsPx[1], lineGlowPaint);
      canvas.drawLine(orderedPointsPx[0], orderedPointsPx[1], linePaint);
    }
    if (orderedPointsPx.length >= 3) {
      canvas.drawLine(orderedPointsPx[1], orderedPointsPx[2], lineGlowPaint);
      canvas.drawLine(orderedPointsPx[1], orderedPointsPx[2], linePaint);
    }
    if (orderedPointsPx.length >= 4) {
      canvas.drawLine(orderedPointsPx[2], orderedPointsPx[3], lineGlowPaint);
      canvas.drawLine(orderedPointsPx[3], orderedPointsPx[0], lineGlowPaint);
      canvas.drawLine(orderedPointsPx[2], orderedPointsPx[3], linePaint);
      canvas.drawLine(orderedPointsPx[3], orderedPointsPx[0], linePaint);

      canvas.drawLine(orderedPointsPx[0], orderedPointsPx[2], diagonalPaint);
      canvas.drawLine(orderedPointsPx[1], orderedPointsPx[3], diagonalPaint);

      final center = _intersection(
        orderedPointsPx[0],
        orderedPointsPx[2],
        orderedPointsPx[1],
        orderedPointsPx[3],
      );
      if (center != null) {
        final centerPaint = Paint()..color = const Color(0xFFFF4D6D);
        canvas.drawCircle(center, 6, centerPaint);

        final crossPaint = Paint()
          ..color = const Color(0xFFFF4D6D)
          ..strokeWidth = 1.8;
        canvas.drawLine(
          Offset(center.dx - 10, center.dy),
          Offset(center.dx + 10, center.dy),
          crossPaint,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - 10),
          Offset(center.dx, center.dy + 10),
          crossPaint,
        );
      }
    }

    for (var i = 0; i < pointsPx.length; i++) {
      final point = pointsPx[i];
      final bool isActive = activePointIndex == i;
      canvas.drawCircle(point, isActive ? 10 : 9, handleOuterPaint);
      canvas.drawCircle(point, isActive ? 6.5 : 5.8, markerPaint);
      if (isActive) {
        canvas.drawCircle(point, 3.2, handleActivePaint);
      }
    }

    final cursor = touchCursorLocal;
    if (cursor != null) {
      canvas.drawCircle(cursor, 4, handleActivePaint);
      canvas.drawLine(
        Offset(cursor.dx - 10, cursor.dy),
        Offset(cursor.dx + 10, cursor.dy),
        touchCrossPaint,
      );
      canvas.drawLine(
        Offset(cursor.dx, cursor.dy - 10),
        Offset(cursor.dx, cursor.dy + 10),
        touchCrossPaint,
      );
    }
  }

  Offset? _intersection(Offset a, Offset b, Offset c, Offset d) {
    final denominator =
        (a.dx - b.dx) * (c.dy - d.dy) - (a.dy - b.dy) * (c.dx - d.dx);
    if (denominator.abs() < 0.00001) return null;

    final xNumerator =
        (a.dx * b.dy - a.dy * b.dx) * (c.dx - d.dx) -
        (a.dx - b.dx) * (c.dx * d.dy - c.dy * d.dx);
    final yNumerator =
        (a.dx * b.dy - a.dy * b.dx) * (c.dy - d.dy) -
        (a.dy - b.dy) * (c.dx * d.dy - c.dy * d.dx);

    return Offset(xNumerator / denominator, yNumerator / denominator);
  }

  List<Offset> _orderCornersClockwise(List<Offset> pointsPx) {
    final center =
        pointsPx.reduce((a, b) => a + b) / pointsPx.length.toDouble();
    final sorted = <Offset>[...pointsPx];
    sorted.sort((a, b) {
      final angleA = math.atan2(a.dy - center.dy, a.dx - center.dx);
      final angleB = math.atan2(b.dy - center.dy, b.dx - center.dx);
      return angleA.compareTo(angleB);
    });
    return sorted;
  }

  @override
  bool shouldRepaint(covariant _AlignmentOverlayPainter oldDelegate) {
    return !listEquals(oldDelegate.manualPoints, manualPoints) ||
        oldDelegate.activePointIndex != activePointIndex ||
        oldDelegate.touchCursorLocal != touchCursorLocal;
  }
}
