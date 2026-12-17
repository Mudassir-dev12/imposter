import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Renders the editorial suspect dossier cards illustration matching the home screen design.
class SuspectsDossierCard extends StatelessWidget {
  final double height;

  const SuspectsDossierCard({
    super.key,
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldenBorder, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _SuspectsDossierPainter(),
        ),
      ),
    );
  }
}

class _SuspectsDossierPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2 + 6;

    final availableHeight = size.height * 0.78;
    final cardHeight = math.min(availableHeight, size.width * 0.38 * 1.45);
    final cardWidth = cardHeight / 1.45;

    // 1. Draw Left Card (Suspect 1) - tilted left
    canvas.save();
    canvas.translate(centerX - cardWidth * 0.72, centerY);
    canvas.rotate(-0.09); // ~ -5 degrees
    _drawDossierCard(
      canvas: canvas,
      rect: Rect.fromCenter(
        center: Offset.zero,
        width: cardWidth,
        height: cardHeight,
      ),
      type: _SuspectType.leftBoy,
    );
    canvas.restore();

    // 2. Draw Right Card (Suspect 3) - tilted right
    canvas.save();
    canvas.translate(centerX + cardWidth * 0.72, centerY);
    canvas.rotate(0.09); // ~ +5 degrees
    _drawDossierCard(
      canvas: canvas,
      rect: Rect.fromCenter(
        center: Offset.zero,
        width: cardWidth,
        height: cardHeight,
      ),
      type: _SuspectType.rightGirl,
    );
    canvas.restore();

    // 3. Draw Center Card (The Impostor) - in front
    canvas.save();
    canvas.translate(centerX, centerY - 2);
    _drawDossierCard(
      canvas: canvas,
      rect: Rect.fromCenter(
        center: Offset.zero,
        width: cardWidth * 1.05,
        height: cardHeight * 1.05,
      ),
      type: _SuspectType.centerImpostor,
    );
    canvas.restore();

    // 4. Draw Paperclip at top right of the dossier cards
    _drawPaperclip(
      canvas: canvas,
      center: Offset(centerX + cardWidth * 0.88, centerY - cardHeight * 0.58),
    );
  }

  void _drawDossierCard({
    required Canvas canvas,
    required Rect rect,
    required _SuspectType type,
  }) {
    final bgPaint = Paint()
      ..color = const Color(0xFFFFFDF8)
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = const Color(0xFF181F26)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final inkPaint = Paint()
      ..color = const Color(0xFF181F26)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = const Color(0xFF181F26)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final faintLinePaint = Paint()
      ..color = const Color(0xFFE5DAC4)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Card background & outline
    canvas.drawRect(rect, bgPaint);
    canvas.drawRect(rect, outlinePaint);

    final w = rect.width;
    final h = rect.height;
    final cx = rect.center.dx;
    final top = rect.top;

    // Draw suspect avatar inside card
    final headCenter = Offset(cx, top + h * 0.32);
    final headRadius = w * 0.22;

    switch (type) {
      case _SuspectType.leftBoy:
        // Torso / Shoulders
        final torsoPath = Path()
          ..moveTo(cx - w * 0.35, top + h * 0.72)
          ..quadraticBezierTo(cx - w * 0.3, top + h * 0.46, headCenter.dx - headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..lineTo(headCenter.dx + headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..quadraticBezierTo(cx + w * 0.3, top + h * 0.46, cx + w * 0.35, top + h * 0.72)
          ..close();
        canvas.drawPath(torsoPath, inkPaint);

        // Face oval
        canvas.drawCircle(headCenter, headRadius, Paint()..color = const Color(0xFFFFFDF8));
        canvas.drawCircle(headCenter, headRadius, linePaint);

        // Hair (Boy short hair)
        final hairPath = Path()
          ..moveTo(headCenter.dx - headRadius, headCenter.dy)
          ..arcToPoint(
            Offset(headCenter.dx + headRadius, headCenter.dy),
            radius: Radius.circular(headRadius),
            clockwise: true,
          )
          ..quadraticBezierTo(headCenter.dx + headRadius * 0.3, headCenter.dy - headRadius * 0.2, headCenter.dx - headRadius, headCenter.dy)
          ..close();
        canvas.drawPath(hairPath, inkPaint);

        // Eyes (friendly curves)
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx - headRadius * 0.35, headCenter.dy + headRadius * 0.05), width: 6, height: 4),
          0,
          -math.pi,
          false,
          linePaint,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx + headRadius * 0.35, headCenter.dy + headRadius * 0.05), width: 6, height: 4),
          0,
          -math.pi,
          false,
          linePaint,
        );

        // Smile
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + headRadius * 0.35), width: 8, height: 6),
          0,
          math.pi,
          false,
          linePaint,
        );
        break;

      case _SuspectType.centerImpostor:
        // Torso / Shoulders
        final torsoPath = Path()
          ..moveTo(cx - w * 0.38, top + h * 0.72)
          ..quadraticBezierTo(cx - w * 0.32, top + h * 0.46, headCenter.dx - headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..lineTo(headCenter.dx + headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..quadraticBezierTo(cx + w * 0.32, top + h * 0.46, cx + w * 0.38, top + h * 0.72)
          ..close();
        canvas.drawPath(torsoPath, inkPaint);

        // Face oval
        canvas.drawCircle(headCenter, headRadius, Paint()..color = const Color(0xFFFFFDF8));
        canvas.drawCircle(headCenter, headRadius, linePaint);

        // Hair
        final hairPath = Path()
          ..moveTo(headCenter.dx - headRadius, headCenter.dy - headRadius * 0.1)
          ..arcToPoint(
            Offset(headCenter.dx + headRadius, headCenter.dy - headRadius * 0.1),
            radius: Radius.circular(headRadius),
            clockwise: true,
          )
          ..quadraticBezierTo(headCenter.dx, headCenter.dy - headRadius * 0.3, headCenter.dx - headRadius, headCenter.dy - headRadius * 0.1)
          ..close();
        canvas.drawPath(hairPath, inkPaint);

        // THE CENSOR BAR (Across the eyes)
        final barRect = Rect.fromCenter(
          center: Offset(headCenter.dx, headCenter.dy + headRadius * 0.05),
          width: headRadius * 1.8,
          height: headRadius * 0.55,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect, const Radius.circular(2)),
          inkPaint,
        );

        // Smile below censor bar
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + headRadius * 0.5), width: 8, height: 6),
          0,
          math.pi,
          false,
          linePaint,
        );
        break;

      case _SuspectType.rightGirl:
        // Torso / Shoulders
        final torsoPath = Path()
          ..moveTo(cx - w * 0.35, top + h * 0.72)
          ..quadraticBezierTo(cx - w * 0.3, top + h * 0.46, headCenter.dx - headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..lineTo(headCenter.dx + headRadius * 0.5, headCenter.dy + headRadius * 0.8)
          ..quadraticBezierTo(cx + w * 0.3, top + h * 0.46, cx + w * 0.35, top + h * 0.72)
          ..close();
        canvas.drawPath(torsoPath, inkPaint);

        // Face
        canvas.drawCircle(headCenter, headRadius, Paint()..color = const Color(0xFFFFFDF8));
        canvas.drawCircle(headCenter, headRadius, linePaint);

        // Hair (Girl with bob framing the face)
        final hairPath = Path()
          ..moveTo(headCenter.dx - headRadius * 1.05, headCenter.dy + headRadius * 0.6)
          ..lineTo(headCenter.dx - headRadius * 1.05, headCenter.dy - headRadius * 0.2)
          ..arcToPoint(
            Offset(headCenter.dx + headRadius * 1.05, headCenter.dy - headRadius * 0.2),
            radius: Radius.circular(headRadius),
            clockwise: true,
          )
          ..lineTo(headCenter.dx + headRadius * 1.05, headCenter.dy + headRadius * 0.6)
          ..quadraticBezierTo(headCenter.dx + headRadius * 0.7, headCenter.dy + headRadius * 0.2, headCenter.dx + headRadius * 0.6, headCenter.dy - headRadius * 0.2)
          ..quadraticBezierTo(headCenter.dx, headCenter.dy - headRadius * 0.4, headCenter.dx - headRadius * 0.6, headCenter.dy - headRadius * 0.2)
          ..quadraticBezierTo(headCenter.dx - headRadius * 0.7, headCenter.dy + headRadius * 0.2, headCenter.dx - headRadius * 1.05, headCenter.dy + headRadius * 0.6)
          ..close();
        canvas.drawPath(hairPath, inkPaint);

        // Eyes
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx - headRadius * 0.35, headCenter.dy + headRadius * 0.1), width: 6, height: 4),
          0,
          -math.pi,
          false,
          linePaint,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx + headRadius * 0.35, headCenter.dy + headRadius * 0.1), width: 6, height: 4),
          0,
          -math.pi,
          false,
          linePaint,
        );

        // Smile
        canvas.drawArc(
          Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + headRadius * 0.4), width: 8, height: 6),
          0,
          math.pi,
          false,
          linePaint,
        );
        break;
    }

    // Dossier case note lines at bottom of card
    final lineStartY = top + h * 0.78;
    canvas.drawLine(
      Offset(cx - w * 0.3, lineStartY),
      Offset(cx + w * 0.3, lineStartY),
      faintLinePaint,
    );
    canvas.drawLine(
      Offset(cx - w * 0.24, lineStartY + 6),
      Offset(cx + w * 0.24, lineStartY + 6),
      faintLinePaint,
    );
    canvas.drawLine(
      Offset(cx - w * 0.18, lineStartY + 12),
      Offset(cx + w * 0.18, lineStartY + 12),
      faintLinePaint,
    );
  }

  void _drawPaperclip({required Canvas canvas, required Offset center}) {
    final clipPaint = Paint()
      ..color = const Color(0xFF181F26)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(center.dx - 4, center.dy + 14)
      ..lineTo(center.dx - 4, center.dy - 12)
      ..arcToPoint(
        Offset(center.dx + 4, center.dy - 12),
        radius: const Radius.circular(4),
        clockwise: true,
      )
      ..lineTo(center.dx + 4, center.dy + 16)
      ..arcToPoint(
        Offset(center.dx - 8, center.dy + 16),
        radius: const Radius.circular(6),
        clockwise: true,
      )
      ..lineTo(center.dx - 8, center.dy - 16)
      ..arcToPoint(
        Offset(center.dx + 8, center.dy - 16),
        radius: const Radius.circular(8),
        clockwise: true,
      )
      ..lineTo(center.dx + 8, center.dy + 10);

    canvas.drawPath(path, clipPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _SuspectType {
  leftBoy,
  centerImpostor,
  rightGirl,
}

