import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../controllers/calf_controller.dart';
import '../models/calf_physics_state.dart';
import 'calf_palette.dart';

/// Layered 2D storybook CustomPainter reproducing the fluffy white calf artwork
/// and its sitting, running, petting, and inertia-dangling animations.
class CalfPainter extends CustomPainter {
  CalfPainter({required this.controller}) : super(repaint: controller);

  final CalfController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final calf = controller.calf;

    _drawGround(canvas, calf);
    _drawCalf(canvas, calf);
    _drawParticles(canvas, calf.particles);
  }

  void _drawGround(Canvas canvas, CalfPhysicsState calf) {
    final s = calf.calfScale;
    final lift = math.max(0.0, calf.groundY - calf.y);
    final shadowScale = math.max(0.42, 1.0 - lift / (320 * s));
    final shadowAlpha = math.max(0.08, 0.24 * shadowScale);

    // Soft watercolor-like warm radial ground shadow beneath the calf
    canvas.save();
    canvas.translate(calf.x, calf.groundY + 14 * s);
    final rx = 78 * s * shadowScale;
    final ry = 17 * s * shadowScale;
    canvas.scale(1.0, ry / rx);
    final shadowPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        rx,
        [
          CalfPalette.groundShadow.withValues(alpha: shadowAlpha),
          CalfPalette.groundShadow.withValues(alpha: shadowAlpha * 0.45),
          CalfPalette.groundShadow.withValues(alpha: 0),
        ],
        const [0.0, 0.58, 1.0],
      );
    canvas.drawCircle(Offset.zero, rx, shadowPaint);
    canvas.restore();

    // Cute minimal grass tufts on the left and right of center stage
    _drawGrassCluster(
      canvas,
      calf.centerX - 110 * s,
      calf.groundY + 14 * s,
      s,
      flip: 1,
    );
    _drawGrassCluster(
      canvas,
      calf.centerX + 106 * s,
      calf.groundY + 15 * s,
      s,
      flip: -1,
    );
  }

  void _drawGrassCluster(
    Canvas canvas,
    double x,
    double y,
    double scale, {
    required double flip,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale * flip, scale);

    final stroke = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final blade1 = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-8, -14, -13, -20)
      ..quadraticBezierTo(-3, -12, 2, -2)
      ..close();
    canvas.drawPath(blade1, Paint()..color = CalfPalette.grass);
    canvas.drawPath(blade1, stroke);

    final blade2 = Path()
      ..moveTo(4, 0)
      ..quadraticBezierTo(8, -15, 11, -24)
      ..quadraticBezierTo(11, -10, 7, 0)
      ..close();
    canvas.drawPath(blade2, Paint()..color = CalfPalette.grassDark);
    canvas.drawPath(blade2, stroke);

    // Tiny accent pebble/sprout dot from the illustration
    canvas.drawCircle(
      const Offset(-19, -2),
      2.1,
      Paint()..color = CalfPalette.grass,
    );

    canvas.restore();
  }

  void _drawCalf(Canvas canvas, CalfPhysicsState calf) {
    canvas.save();
    canvas.translate(calf.x, calf.y);
    canvas.scale(calf.calfScale, calf.calfScale);
    canvas.rotate(calf.bodyTilt);
    canvas.scale(calf.scaleX, calf.scaleY);

    final run = calf.runBlend;
    final air = calf.airBlend;

    final armSpeedL = calf.leftArm.vel.abs() / 9.0 + (run > 0.35 ? 0.55 : 0.0);
    final armSpeedR = calf.rightArm.vel.abs() / 9.0 + (run > 0.35 ? 0.55 : 0.0);
    final legSpeedL = calf.leftLeg.vel.abs() / 9.0 + (run > 0.35 ? 0.45 : 0.0);
    final legSpeedR = calf.rightLeg.vel.abs() / 9.0 + (run > 0.35 ? 0.45 : 0.0);

    // 1. Dangling / Running hind legs (behind body)
    if (air > 0.06) {
      final alpha = (air * 1.4).clamp(0.0, 1.0);
      canvas.saveLayer(
        const Rect.fromLTWH(-180, -180, 360, 360),
        Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
      );

      // Left hind leg
      canvas.save();
      canvas.translate(-22, -16);
      canvas.rotate(0.24 + calf.leftLeg.angle);
      _drawArticulatedLimb(
        canvas,
        length: 58,
        radius: 17.0,
        hoofRatio: 0.33,
        motionIntensity: legSpeedL,
        motionSign: 1,
      );
      canvas.restore();

      // Right hind leg
      canvas.save();
      canvas.translate(22, -16);
      canvas.rotate(-0.24 + calf.rightLeg.angle);
      _drawArticulatedLimb(
        canvas,
        length: 58,
        radius: 17.0,
        hoofRatio: 0.33,
        motionIntensity: legSpeedR,
        motionSign: -1,
      );
      canvas.restore();

      canvas.restore();
    }

    // 2. Front Arms (smoothly blend Sit -> Dangle -> Joyful Raised Run)
    // Left Arm (resting visibly beside sitting thighs in sit mode)
    canvas.save();
    canvas.translate(-35, -59);
    final dragArmL = 0.62 + calf.leftArm.angle;
    final runArmL = 2.08 + calf.leftArm.angle;
    final activeArmL = ui.lerpDouble(dragArmL, runArmL, run)!;
    final curArmAngleL = ui.lerpDouble(0.56, activeArmL, air)!;
    canvas.rotate(curArmAngleL);
    _drawArticulatedLimb(
      canvas,
      length: 52,
      radius: 14.5,
      hoofRatio: 0.33,
      motionIntensity: armSpeedL,
      motionSign: 1,
    );
    canvas.restore();

    // Right Arm
    canvas.save();
    canvas.translate(35, -59);
    final dragArmR = -0.62 + calf.rightArm.angle;
    final runArmR = -2.08 + calf.rightArm.angle;
    final activeArmR = ui.lerpDouble(dragArmR, runArmR, run)!;
    final curArmAngleR = ui.lerpDouble(-0.56, activeArmR, air)!;
    canvas.rotate(curArmAngleR);
    _drawArticulatedLimb(
      canvas,
      length: 52,
      radius: 14.5,
      hoofRatio: 0.33,
      motionIntensity: armSpeedR,
      motionSign: -1,
    );
    canvas.restore();

    // 3. Fluffy Plush Torso
    _drawTorso(canvas);

    // 4. Sitting Legs (shown in front when seated peacefully)
    if (air < 0.94) {
      final sitAlpha = (1.0 - air * 1.35).clamp(0.0, 1.0);
      if (sitAlpha > 0.01) {
        canvas.saveLayer(
          const Rect.fromLTWH(-120, -60, 240, 120),
          Paint()..color = Color.fromRGBO(255, 255, 255, sitAlpha),
        );
        _drawSittingLeg(canvas, -1);
        _drawSittingLeg(canvas, 1);
        canvas.restore();
      }
    }

    // 5. Big Adorable Plush Head
    _drawHead(canvas, calf);

    canvas.restore();
  }

  void _drawTorso(Canvas canvas) {
    final torsoPath = Path()
      ..moveTo(-36, -74)
      ..cubicTo(-56, -50, -56, -8, -32, 6)
      ..quadraticBezierTo(0, 16, 32, 6)
      ..cubicTo(56, -8, 56, -50, 36, -74)
      ..close();

    canvas.drawPath(torsoPath, Paint()..color = CalfPalette.fur);

    // Warm plush belly shading
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -14), width: 68, height: 48),
      Paint()..color = CalfPalette.furShade,
    );

    // Subtle neck shadow beneath the head
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -68), width: 68, height: 22),
      Paint()..color = CalfPalette.furDeepShade,
    );

    // Outer cocoa torso outline
    final outlinePaint = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(torsoPath, outlinePaint);

    // Tiny hand-drawn fur ticks on chest & tummy (from artwork)
    final furTickPaint = Paint()
      ..color = CalfPalette.outline.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final ticks = Path()
      ..moveTo(-12, -34)
      ..quadraticBezierTo(-8, -29, -5, -32)
      ..moveTo(8, -22)
      ..quadraticBezierTo(12, -18, 15, -21)
      ..moveTo(-5, -49)
      ..quadraticBezierTo(-2, -45, 2, -48);
    canvas.drawPath(ticks, furTickPaint);
  }

  void _drawArticulatedLimb(
    Canvas canvas, {
    required double length,
    required double radius,
    required double hoofRatio,
    required double motionIntensity,
    required double motionSign,
  }) {
    final outlinePaint = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final upperLen = length * (1 - hoofRatio);

    // Fluffy upper limb fill
    final limbFill = Path()
      ..moveTo(-radius * 0.85, 0)
      ..quadraticBezierTo(-radius * 1.1, length * 0.48, -radius * 0.82, upperLen)
      ..lineTo(radius * 0.82, upperLen)
      ..quadraticBezierTo(radius * 1.1, length * 0.48, radius * 0.85, 0)
      ..close();
    canvas.drawPath(limbFill, Paint()..color = CalfPalette.fur);

    // Soft side fur shading
    final limbShade = Path()
      ..moveTo(radius * 0.2, length * 0.08)
      ..quadraticBezierTo(radius * 0.96, length * 0.45, radius * 0.72, upperLen)
      ..lineTo(radius * 0.25, upperLen)
      ..quadraticBezierTo(radius * 0.45, length * 0.45, radius * 0.2, length * 0.08)
      ..close();
    canvas.drawPath(limbShade, Paint()..color = CalfPalette.furShade);

    // Open-shoulder plush outline starting slightly inside shoulder for clean join
    final limbStroke = Path()
      ..moveTo(-radius * 0.88, 6)
      ..quadraticBezierTo(-radius * 1.1, length * 0.50, -radius * 0.82, upperLen)
      ..moveTo(radius * 0.88, 6)
      ..quadraticBezierTo(radius * 1.1, length * 0.50, radius * 0.82, upperLen);
    canvas.drawPath(limbStroke, outlinePaint);

    // Rounded dark-brown hoof cap
    final hoofTop = upperLen - 2;
    final hoofH = length * hoofRatio + 4;
    final hoofPath = Path()
      ..moveTo(-radius * 0.82, hoofTop)
      ..quadraticBezierTo(0, hoofTop + 5, radius * 0.82, hoofTop)
      ..cubicTo(
        radius * 0.95,
        hoofTop + hoofH * 0.95,
        -radius * 0.95,
        hoofTop + hoofH * 0.95,
        -radius * 0.82,
        hoofTop,
      )
      ..close();
    canvas.drawPath(hoofPath, Paint()..color = CalfPalette.hoof);

    // Subtle warm hoof highlight
    canvas.save();
    canvas.translate(-radius * 0.24, hoofTop + hoofH * 0.45);
    canvas.rotate(-0.25);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 0.5,
        height: hoofH * 0.4,
      ),
      Paint()..color = CalfPalette.hoofHighlight,
    );
    canvas.restore();

    canvas.drawPath(hoofPath, outlinePaint);

    // Comic motion arcs strictly on the outer flank of the limb
    if (motionIntensity > 0.25) {
      final alpha = math.min(0.68, motionIntensity);
      final arcPaint = Paint()
        ..color = CalfPalette.outline.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      final startAngle = motionSign > 0 ? math.pi - 0.50 : -0.45;
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(0, length * 0.78),
          radius: radius * 1.38,
        ),
        startAngle,
        0.92,
        false,
        arcPaint,
      );
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(0, length * 0.78),
          radius: radius * 1.72,
        ),
        startAngle + 0.16,
        0.60,
        false,
        arcPaint,
      );
    }
  }

  void _drawSittingLeg(Canvas canvas, double side) {
    canvas.save();
    canvas.translate(side * 34, -8);
    canvas.rotate(side * -0.18);

    final outlinePaint = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thighRect = Rect.fromCenter(center: Offset.zero, width: 52, height: 56);
    canvas.drawOval(thighRect, Paint()..color = CalfPalette.fur);

    // Soft bottom thigh shading
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, 3), radius: 24),
      0.2,
      math.pi - 0.4,
      false,
      Paint()..color = CalfPalette.furShade,
    );

    canvas.drawOval(thighRect, outlinePaint);

    // Big cute dark-brown oval hoof pad with cloven cleft notch at the top
    // (matches the iconic seated calves in the reference artwork!)
    final padPath = Path()
      ..moveTo(0, -14.5)
      ..cubicTo(6, -19, 18.5, -15, 18.5, 3)
      ..cubicTo(18.5, 18, 9, 23.5, 0, 23.5)
      ..cubicTo(-9, 23.5, -18.5, 18, -18.5, 3)
      ..cubicTo(-18.5, -15, -6, -19, 0, -14.5)
      ..close();

    canvas.drawPath(padPath, Paint()..color = CalfPalette.hoof);
    canvas.drawPath(padPath, outlinePaint);

    // Small vertical cleft line below the notch + warm highlight
    canvas.drawLine(
      const Offset(0, -14.5),
      const Offset(0, -7.5),
      Paint()
        ..color = CalfPalette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    canvas.save();
    canvas.translate(-6, -1);
    canvas.rotate(-0.22);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 8.5, height: 12.5),
      Paint()..color = CalfPalette.hoofHighlight,
    );
    canvas.restore();

    canvas.restore();
  }

  void _drawHead(Canvas canvas, CalfPhysicsState calf) {
    canvas.save();
    canvas.translate(0, -112);
    // Slight joyful head tilt during running + tuft sway
    final runHeadTilt = calf.runBlend * -0.06;
    canvas.rotate(calf.tuftSway * 0.14 + runHeadTilt);

    final outlinePaint = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Fluffy Ears (Left & Right) with bounce
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 46, -16);
      canvas.rotate(side * (-0.28 + calf.earBounce * 0.65));

      final earPath = Path()
        ..moveTo(0, -10)
        ..quadraticBezierTo(side * 28, -19, side * 35, -2)
        ..quadraticBezierTo(side * 27, 17, 0, 10)
        ..close();

      canvas.drawPath(earPath, Paint()..color = CalfPalette.fur);

      // Soft warm inner ear
      canvas.save();
      canvas.translate(side * 15.5, 0.5);
      canvas.rotate(side * -0.1);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 10.5),
        Paint()..color = CalfPalette.earInner,
      );
      canvas.restore();

      // Subtle upper ear fold line (from artwork)
      final foldPaint = Paint()
        ..color = CalfPalette.outline.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(side * 4, -7)
          ..quadraticBezierTo(side * 17, -9, side * 26, -3),
        foldPaint,
      );

      // Ear outline
      final earOutline = Path()
        ..moveTo(0, -10)
        ..quadraticBezierTo(side * 28, -19, side * 35, -2)
        ..quadraticBezierTo(side * 27, 17, 0, 10);
      canvas.drawPath(earOutline, outlinePaint);
      canvas.restore();
    }

    // 2. Small Curved Dark-Brown Horns
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 27, -38);

      final hornPath = Path()
        ..moveTo(side * -7, 4)
        ..quadraticBezierTo(side * -6, -20, side * 7, -24)
        ..quadraticBezierTo(side * 14, -9, side * 7, 8)
        ..close();

      canvas.drawPath(hornPath, Paint()..color = CalfPalette.horn);

      canvas.save();
      canvas.translate(side * 2.8, -9.5);
      canvas.rotate(side * 0.25);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 5.0, height: 10.5),
        Paint()..color = CalfPalette.hoofHighlight,
      );
      canvas.restore();

      canvas.drawPath(hornPath, outlinePaint);
      canvas.restore();
    }

    // 3. Main Round Chubby Fluffy Head
    final headPath = Path()
      ..moveTo(-47, -12)
      ..cubicTo(-58, 12, -53, 43, -22, 47)
      ..quadraticBezierTo(0, 51, 22, 47)
      ..cubicTo(53, 43, 58, 12, 47, -12)
      ..cubicTo(45, -39, 22, -49, 0, -49)
      ..cubicTo(-22, -49, -45, -39, -47, -12)
      ..close();

    canvas.drawPath(headPath, Paint()..color = CalfPalette.fur);

    // Soft lower cheek shading
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, 29), width: 84, height: 34),
      0,
      math.pi,
      false,
      Paint()..color = CalfPalette.furShade,
    );

    canvas.drawPath(headPath, outlinePaint);

    // 4. Lush Fluffy Forehead Tuft (Хохолок) matching the artwork
    _drawForeheadTuft(canvas, calf);

    // 5. Soft Watercolor Rosy Blush Circles
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 33, 11.5);
      canvas.rotate(side * 0.1);
      canvas.scale(1.0, 0.62);
      const radius = 12.5;
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            radius,
            [
              CalfPalette.blush.withValues(alpha: 0.56),
              CalfPalette.blush.withValues(alpha: 0.26),
              CalfPalette.blush.withValues(alpha: 0),
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.restore();
    }

    // 6. Glossy Eyes (Open / Blinking / Happy ^ ^)
    final isHappy = calf.happyTimer > 0 || controller.energy > 80;
    final blinkAmount = math.sin(calf.blinkProgress);

    for (final side in const [-1.0, 1.0]) {
      final ex = side * 23;
      const ey = -3.0;

      if (isHappy) {
        final happyEyePaint = Paint()
          ..color = CalfPalette.eye
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(ex, ey + 3), radius: 6.5),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          happyEyePaint,
        );
      } else if (blinkAmount > 0.65) {
        final blinkPaint = Paint()
          ..color = CalfPalette.eye
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(ex - 6, ey + 1)
            ..quadraticBezierTo(ex, ey + 4.5, ex + 6, ey + 1),
          blinkPaint,
        );
      } else {
        final eyeScaleY = (1.0 - blinkAmount * 0.7).clamp(0.15, 1.0);
        canvas.save();
        canvas.translate(ex, ey);
        canvas.scale(1.0, eyeScaleY);

        canvas.drawCircle(
          Offset.zero,
          6.5,
          Paint()..color = CalfPalette.eye,
        );
        // Primary white shine dot
        canvas.drawCircle(
          const Offset(-2.1, -2.2),
          2.3,
          Paint()..color = Colors.white,
        );
        // Tiny secondary sparkle dot
        canvas.drawCircle(
          const Offset(2.0, 2.0),
          1.0,
          Paint()..color = Colors.white,
        );
        canvas.restore();
      }
    }

    // 7. Cute Dark-Brown Oval Snout
    _drawSnout(canvas, isHappy: isHappy);

    canvas.restore();
  }

  void _drawForeheadTuft(Canvas canvas, CalfPhysicsState calf) {
    canvas.save();
    canvas.translate(0, -40);
    canvas.scale(1.12, 1.12);
    canvas.rotate(calf.tuftSway * 0.35);

    // Rich multi-curl plush tuft sitting between horns and draping softly down
    final tuftFill = Path()
      ..moveTo(-26, 7)
      ..quadraticBezierTo(-31, -8, -18, -11)
      ..quadraticBezierTo(-17, -25, -5, -18)
      ..quadraticBezierTo(-1, -30, 8, -18)
      ..quadraticBezierTo(19, -25, 20, -10)
      ..quadraticBezierTo(31, -8, 25, 8)
      ..quadraticBezierTo(16, 20, 8, 13)
      ..quadraticBezierTo(1, 25, -7, 13)
      ..quadraticBezierTo(-17, 20, -26, 7)
      ..close();

    canvas.drawPath(tuftFill, Paint()..color = CalfPalette.fur);

    // Soft cream depth shading inside bottom curls of tuft
    canvas.drawPath(
      Path()
        ..moveTo(-21, 7)
        ..quadraticBezierTo(-14, 17, -6, 11)
        ..quadraticBezierTo(1, 22, 8, 11)
        ..quadraticBezierTo(16, 17, 21, 7)
        ..quadraticBezierTo(12, 5, 6, 8)
        ..quadraticBezierTo(0, 12, -7, 7)
        ..close(),
      Paint()..color = CalfPalette.furShade.withValues(alpha: 0.75),
    );

    // Crisp outer top outline of the tuft
    final topStroke = Path()
      ..moveTo(-26, 7)
      ..quadraticBezierTo(-31, -8, -18, -11)
      ..quadraticBezierTo(-17, -25, -5, -18)
      ..quadraticBezierTo(-1, -30, 8, -18)
      ..quadraticBezierTo(19, -25, 20, -10)
      ..quadraticBezierTo(31, -8, 25, 8);
    canvas.drawPath(
      topStroke,
      Paint()
        ..color = CalfPalette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Softer lower wispy locks resting on forehead
    final bottomFluffStroke = Path()
      ..moveTo(-22, 8)
      ..quadraticBezierTo(-14, 18, -7, 12)
      ..quadraticBezierTo(0, 23, 8, 12)
      ..quadraticBezierTo(15, 18, 22, 8)
      ..moveTo(-5, -8)
      ..quadraticBezierTo(-2, -1, 2, -7);
    canvas.drawPath(
      bottomFluffStroke,
      Paint()
        ..color = CalfPalette.outline.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  void _drawSnout(Canvas canvas, {required bool isHappy}) {
    canvas.save();
    canvas.translate(0, 15.5);

    final snoutRect = Rect.fromCenter(center: Offset.zero, width: 39, height: 26);
    canvas.drawOval(snoutRect, Paint()..color = CalfPalette.snout);

    // Soft top muzzle highlight
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -4.0), width: 24, height: 10),
      Paint()..color = CalfPalette.snoutLight,
    );

    final outlinePaint = Paint()
      ..color = CalfPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.1
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(snoutRect, outlinePaint);

    // Two tilted dark nostrils
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 7.2, -2.5);
      canvas.rotate(side * 0.22);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 5.6, height: 8.4),
        Paint()..color = CalfPalette.nostril,
      );
      canvas.restore();
    }

    // Subtle happy smile underneath snout when petted / ecstatic
    if (isHappy) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(0, 14.5), radius: 4.5),
        0.15,
        math.pi - 0.3,
        false,
        Paint()
          ..color = CalfPalette.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  void _drawParticles(Canvas canvas, List<CalfParticle> particles) {
    for (final p in particles) {
      final alpha = p.alpha.clamp(0.0, 1.0);
      if (alpha <= 0.01) continue;

      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot);

      switch (p.type) {
        case ParticleType.heart:
          final s = p.size;
          final path = Path()
            ..moveTo(0, s * 0.35)
            ..cubicTo(-s * 0.7, -s * 0.25, -s * 0.55, -s * 0.9, 0, -s * 0.35)
            ..cubicTo(s * 0.55, -s * 0.9, s * 0.7, -s * 0.25, 0, s * 0.35)
            ..close();
          canvas.drawPath(
            path,
            Paint()..color = CalfPalette.heart.withValues(alpha: alpha),
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = CalfPalette.outline.withValues(alpha: alpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..strokeJoin = StrokeJoin.round,
          );

        case ParticleType.sparkle:
          final s = p.size;
          final path = Path()
            ..moveTo(0, -s)
            ..quadraticBezierTo(0, 0, s, 0)
            ..quadraticBezierTo(0, 0, 0, s)
            ..quadraticBezierTo(0, 0, -s, 0)
            ..quadraticBezierTo(0, 0, 0, -s)
            ..close();
          canvas.drawPath(
            path,
            Paint()..color = CalfPalette.sparkle.withValues(alpha: alpha),
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = CalfPalette.outline.withValues(alpha: alpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..strokeJoin = StrokeJoin.round,
          );

        case ParticleType.dust:
          final r = p.size * 0.5;
          final fill = Paint()..color = CalfPalette.dust.withValues(alpha: alpha);
          final stroke = Paint()
            ..color = CalfPalette.outline.withValues(alpha: 0.35 * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6;
          final cloud = Path()
            ..addOval(Rect.fromCircle(center: Offset(-r * 0.4, 0), radius: r * 0.75))
            ..addOval(Rect.fromCircle(center: Offset(r * 0.45, -r * 0.15), radius: r * 0.65))
            ..addOval(Rect.fromCircle(center: Offset(0, -r * 0.45), radius: r * 0.6));
          canvas.drawPath(cloud, fill);
          canvas.drawPath(cloud, stroke);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CalfPainter oldDelegate) =>
      oldDelegate.controller != controller;
}
