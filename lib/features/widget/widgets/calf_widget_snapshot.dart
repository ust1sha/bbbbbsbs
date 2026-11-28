import 'package:material_ui/material_ui.dart';

import '../../pet/controllers/calf_controller.dart';
import '../../pet/models/calf_physics_state.dart';
import '../../pet/painters/calf_painter.dart';

/// Pure offscreen-renderable static snapshot of the 2D storybook calf used
/// by `HomeWidget.renderFlutterWidget` for Android & iOS home screen widgets.
class CalfWidgetSnapshot extends StatelessWidget {
  const CalfWidgetSnapshot({
    super.key,
    this.isHappy = false,
    this.showHearts = false,
  });

  final bool isHappy;
  final bool showHearts;

  @override
  Widget build(BuildContext context) {
    final controller = CalfController();
    controller.updateViewport(const Size(140, 140));
    controller.calf
      ..centerX = 70
      ..groundY = 114
      ..x = 70
      ..y = 114
      ..calfScale = 0.56
      ..happyTimer = isHappy ? 1.0 : 0.0;

    if (showHearts) {
      controller.calf.particles.addAll([
        CalfParticle(
          type: ParticleType.heart,
          x: 24,
          y: 34,
          vx: 0,
          vy: 0,
          size: 8.5,
          alpha: 0.95,
          maxLife: 1.0,
          rot: -0.2,
        ),
        CalfParticle(
          type: ParticleType.heart,
          x: 116,
          y: 28,
          vx: 0,
          vy: 0,
          size: 7.5,
          alpha: 0.95,
          maxLife: 1.0,
          rot: 0.25,
        ),
      ]);
    } else if (isHappy) {
      controller.calf.particles.add(
        CalfParticle(
          type: ParticleType.sparkle,
          x: 114,
          y: 30,
          vx: 0,
          vy: 0,
          size: 7.0,
          alpha: 0.95,
          maxLife: 1.0,
          rot: 0.1,
        ),
      );
    }

    return SizedBox(
      width: 140,
      height: 140,
      child: CustomPaint(
        painter: CalfPainter(controller: controller),
      ),
    );
  }
}
