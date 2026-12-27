import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:get/get.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../data/engines/qibla_engine.dart';
import '../../../theme/app_theme.dart';
import '../../settings/settings_controller.dart';

class QiblaCompassWidget extends StatefulWidget {
  final QiblaInfo qiblaInfo;
  final double maxSize;

  const QiblaCompassWidget({
    super.key,
    required this.qiblaInfo,
    this.maxSize = 290,
  });

  @override
  State<QiblaCompassWidget> createState() => _QiblaCompassWidgetState();
}

class _QiblaCompassWidgetState extends State<QiblaCompassWidget> {
  bool _alignedHapticTriggered = false;
  static const double _alignToleranceDeg = 3.0;
  static const double _resetToleranceDeg = 6.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = Get.find<SettingsController>().lang;
    final stream = FlutterCompass.events;

    if (stream == null) {
      return _buildNoSensorFallback(context, lang);
    }

    return StreamBuilder<CompassEvent>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildNoSensorFallback(context, lang);
        }

        final event = snapshot.data;
        final heading = event?.heading;
        if (snapshot.connectionState == ConnectionState.active &&
            heading == null) {
          return _buildNoSensorFallback(context, lang);
        }

        final qiblaDeg = widget.qiblaInfo.bearingFromTrueNorth;
        final deviceHeading = heading ?? 0.0;

        double diff = (qiblaDeg - deviceHeading) % 360;
        if (diff > 180) diff -= 360;
        final absDiff = diff.abs();
        final isAligned = heading != null && absDiff <= _alignToleranceDeg;

        if (isAligned && !_alignedHapticTriggered) {
          _alignedHapticTriggered = true;
          HapticFeedback.mediumImpact();
        } else if (absDiff > _resetToleranceDeg && _alignedHapticTriggered) {
          _alignedHapticTriggered = false;
        }

        final dialRotationRad = -deviceHeading * math.pi / 180.0;
        final needleRotationRad = (qiblaDeg - deviceHeading) * math.pi / 180.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isAligned
                    ? AppTheme.emeraldPrimary.withValues(alpha: 0.16)
                    : Colors.grey.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isAligned
                      ? AppTheme.emeraldPrimary
                      : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAligned ? Icons.check_circle : Icons.explore_outlined,
                    size: 16,
                    color: isAligned ? AppTheme.emeraldPrimary : null,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAligned
                        ? 'qibla_aligned'.tr
                        : '${NumberFormatter.localizeDigits(deviceHeading.toStringAsFixed(0), lang)}° → ${NumberFormatter.localizeDigits(qiblaDeg.toStringAsFixed(1), lang)}° (${widget.qiblaInfo.cardinal})',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isAligned ? AppTheme.emeraldPrimary : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final side = math.min(
                  constraints.hasBoundedWidth
                      ? constraints.maxWidth
                      : widget.maxSize,
                  widget.maxSize,
                );
                return SizedBox(
                  width: side,
                  height: side,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer alignment glow ring
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: side,
                        height: side,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isAligned
                                ? AppTheme.emeraldPrimary
                                : AppTheme.warmGold.withValues(alpha: 0.35),
                            width: isAligned ? 4 : 1.5,
                          ),
                          boxShadow: isAligned
                              ? [
                                  BoxShadow(
                                    color: AppTheme.emeraldPrimary.withValues(
                                      alpha: 0.28,
                                    ),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),

                      // Rotating N/E/S/W compass dial
                      Transform.rotate(
                        angle: dialRotationRad,
                        child: CustomPaint(
                          size: Size.square(side - 12),
                          painter: _TrueNorthDialPainter(isDark: isDark),
                        ),
                      ),

                      // Kaaba Qibla pointer needle
                      Transform.rotate(
                        angle: needleRotationRad,
                        child: CustomPaint(
                          size: Size.square(side * 0.74),
                          painter: _QiblaPointerPainter(isAligned: isAligned),
                        ),
                      ),

                      // Center hub
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isAligned
                              ? AppTheme.emeraldPrimary
                              : AppTheme.warmGold,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoSensorFallback(BuildContext context, String lang) {
    final deg = NumberFormatter.localizeDigits(
      widget.qiblaInfo.bearingFromTrueNorth.toStringAsFixed(1),
      lang,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.amber.withValues(alpha: 0.14),
      ),
      child: Column(
        children: [
          const Icon(Icons.explore_off_outlined, size: 36, color: Colors.amber),
          const SizedBox(height: 8),
          Text(
            '$deg° ${widget.qiblaInfo.cardinal} (${'from_true_north'.tr})',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'no_compass_sensor'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _TrueNorthDialPainter extends CustomPainter {
  final bool isDark;
  _TrueNorthDialPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF101E1B) : Colors.white;
    canvas.drawCircle(center, radius, bgPaint);

    for (int i = 0; i < 360; i += 5) {
      final rad = (i - 90) * math.pi / 180.0;
      final isMajor = i % 30 == 0;
      final inner = radius - (isMajor ? 14 : 7);
      final paint = Paint()
        ..strokeWidth = isMajor ? 2.0 : 1.0
        ..color = isDark
            ? Colors.white.withValues(alpha: isMajor ? 0.75 : 0.3)
            : Colors.black.withValues(alpha: isMajor ? 0.65 : 0.22);
      canvas.drawLine(
        Offset(
          center.dx + radius * math.cos(rad),
          center.dy + radius * math.sin(rad),
        ),
        Offset(
          center.dx + inner * math.cos(rad),
          center.dy + inner * math.sin(rad),
        ),
        paint,
      );
    }

    // Standard compass cardinal layout: N at top (0°), E right (90°), S bottom (180°), W left (270°)
    final r = radius - 32;
    _drawLabel(
      canvas,
      'N',
      Offset(center.dx, center.dy - r),
      Colors.redAccent,
      true,
    );
    _drawLabel(
      canvas,
      'E',
      Offset(center.dx + r, center.dy),
      isDark ? Colors.white70 : Colors.black87,
      false,
    );
    _drawLabel(
      canvas,
      'S',
      Offset(center.dx, center.dy + r),
      isDark ? Colors.white70 : Colors.black87,
      false,
    );
    _drawLabel(
      canvas,
      'W',
      Offset(center.dx - r, center.dy),
      isDark ? Colors.white70 : Colors.black87,
      false,
    );
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    Color color,
    bool bold,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: bold ? 18 : 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _TrueNorthDialPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _QiblaPointerPainter extends CustomPainter {
  final bool isAligned;
  _QiblaPointerPainter({required this.isAligned});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final tipY = center.dy - size.height * 0.42;

    final color = isAligned ? AppTheme.emeraldPrimary : AppTheme.warmGold;
    final needlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(center.dx, tipY + 14)
      ..lineTo(center.dx - 10, center.dy + 14)
      ..lineTo(center.dx, center.dy + 4)
      ..lineTo(center.dx + 10, center.dy + 14)
      ..close();
    canvas.drawPath(path, needlePaint);

    // Small Kaaba emblem cube at the tip
    final kaabaRect = Rect.fromCenter(
      center: Offset(center.dx, tipY + 4),
      width: 16,
      height: 16,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1B1B1B),
    );
    // Gold Kiswah band
    canvas.drawRect(
      Rect.fromLTWH(kaabaRect.left, kaabaRect.top + 4, kaabaRect.width, 3),
      Paint()..color = AppTheme.warmGold,
    );
  }

  @override
  bool shouldRepaint(covariant _QiblaPointerPainter oldDelegate) =>
      oldDelegate.isAligned != isAligned;
}
