import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../pet/controllers/calf_controller.dart';
import '../../pet/models/calf_physics_state.dart';
import '../../pet/painters/calf_painter.dart';

/// Renders crisp transparent PNG snapshots of the exact 2D storybook calf
/// directly via `PictureRecorder` + `CalfPainter` for home screen widgets.
abstract final class CalfSnapshotRenderer {
  static Future<Uint8List?> renderPngBytes({
    bool isRunning = false,
    bool isHappy = false,
    bool showHearts = false,
    int sizePx = 280,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, sizePx.toDouble(), sizePx.toDouble()),
    );

    final scale = sizePx / 140.0;
    canvas.scale(scale, scale);

    final controller = CalfController();
    controller.updateViewport(const ui.Size(140, 140));
    controller.calf
      ..centerX = 70
      ..groundY = 114
      ..x = 70
      ..y = isRunning ? 106 : 114
      ..calfScale = isRunning ? 0.50 : 0.54
      ..happyTimer = isHappy ? 1.0 : 0.0
      ..airBlend = isRunning ? 1.0 : 0.0
      ..runBlend = isRunning ? 1.0 : 0.0;

    if (isRunning) {
      controller.calf.leftArm.angle = 0.14;
      controller.calf.rightArm.angle = -0.14;
      controller.calf.leftLeg.angle = 0.42;
      controller.calf.rightLeg.angle = -0.35;
      controller.calf.bodyTilt = -0.05;
      controller.calf.particles.add(
        CalfParticle(
          type: ParticleType.dust,
          x: 118,
          y: 114,
          vx: 0,
          vy: 0,
          size: 7.0,
          alpha: 0.85,
          maxLife: 1.0,
          rot: 0,
        ),
      );
    }

    if (showHearts) {
      controller.calf.particles.addAll([
        CalfParticle(
          type: ParticleType.heart,
          x: 20,
          y: 22,
          vx: 0,
          vy: 0,
          size: 7.5,
          alpha: 0.95,
          maxLife: 1.0,
          rot: -0.2,
        ),
        CalfParticle(
          type: ParticleType.heart,
          x: 118,
          y: 20,
          vx: 0,
          vy: 0,
          size: 7.0,
          alpha: 0.95,
          maxLife: 1.0,
          rot: 0.25,
        ),
      ]);
    } else if (isHappy || isRunning) {
      controller.calf.particles.add(
        CalfParticle(
          type: ParticleType.sparkle,
          x: 116,
          y: 24,
          vx: 0,
          vy: 0,
          size: 7.0,
          alpha: 0.95,
          maxLife: 1.0,
          rot: 0.1,
        ),
      );
    }

    final painter = CalfPainter(controller: controller);
    painter.paint(canvas, const ui.Size(140, 140));
    controller.dispose();

    final picture = recorder.endRecording();
    final image = await picture.toImage(sizePx, sizePx);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();

    return byteData?.buffer.asUint8List();
  }
}
