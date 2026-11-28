import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:barashik/features/pet/controllers/calf_controller.dart';
import 'package:barashik/features/pet/controllers/shake_detector.dart';
import 'package:barashik/features/pet/models/calf_mode.dart';
import 'package:barashik/features/pet/models/calf_physics_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  group('CalfController physics and interactions', () {
    late CalfController controller;

    setUp(() {
      controller = CalfController(random: math.Random(42));
      controller.updateViewport(const Size(400, 800));
    });

    tearDown(() {
      controller.dispose();
    });

    test('starts in sit mode at center ground with breathing and blinking', () {
      expect(controller.mode, CalfMode.sit);
      expect(controller.calf.x, 200);
      expect(controller.calf.y, closeTo(496, 0.01));
      expect(controller.energy, 0);

      for (var i = 0; i < 40; i++) {
        controller.step(1 / 60);
      }

      // Smooth breathing subtly varies scaleY around 1.0
      expect(controller.calf.scaleY, isNot(1.0));
      expect(controller.calf.airBlend, closeTo(0.0, 0.01));
    });

    test('tapping the calf triggers petting hearts and happy state', () {
      final headPos = Offset(
        controller.calf.x,
        controller.calf.y - 112 * controller.calf.calfScale,
      );

      controller.handlePointerDown(1, headPos);
      controller.handlePointerUp(1);

      expect(controller.calf.happyTimer, greaterThan(0.8));
      expect(
        controller.calf.particles.where((p) => p.type == ParticleType.heart),
        isNotEmpty,
      );
      expect(controller.hintIcon, '🩷');
    });

    test('grabbing head and shaking vertically swings limbs and fills Тыгыдык', () {
      final s = controller.calf.calfScale;
      final headPos = Offset(controller.calf.x, controller.calf.y - 112 * s);

      controller.handlePointerDown(1, headPos);
      expect(controller.isDragging, isTrue);

      // Shake vigorously up and down
      for (var i = 0; i < 45; i++) {
        final offsetY = math.sin(i * 0.45) * 90;
        controller.handlePointerMove(1, Offset(headPos.dx, headPos.dy + offsetY));
        controller.step(1 / 60);
      }

      expect(controller.calf.airBlend, greaterThan(0.6));
      expect(controller.energy, greaterThan(15));
      final totalLimbMotion = controller.calf.leftArm.angle.abs() +
          controller.calf.rightArm.angle.abs() +
          controller.calf.leftLeg.angle.abs() +
          controller.calf.rightLeg.angle.abs();
      expect(totalLimbMotion, greaterThan(0.2));

      // Release above ground and simulate fall back to ground
      controller.handlePointerUp(1);
      expect(controller.isDragging, isFalse);

      for (var i = 0; i < 90; i++) {
        controller.step(1 / 60);
      }
      expect(controller.calf.y, closeTo(controller.calf.groundY, 1.5));
    });

    test('switching to run mode drives joyful hopping, limbs, and energy', () {
      controller.setMode(CalfMode.run);
      expect(controller.mode, CalfMode.run);

      for (var i = 0; i < 50; i++) {
        controller.step(1 / 60);
      }

      expect(controller.calf.runBlend, greaterThan(0.9));
      expect(controller.calf.airBlend, greaterThan(0.9));
      expect(controller.energy, greaterThan(20));
      expect(controller.calf.y, lessThan(controller.calf.groundY));
    });

    test('ShakeDetector cancels steady gravity and triggers shake physics', () async {
      final streamController = StreamController<AccelerometerEvent>();
      final detector = ShakeDetector(
        onShake: controller.applyShakeAcceleration,
        eventStream: streamController.stream,
      );
      detector.start();

      // Steady gravity (~9.81 m/s^2) should not trigger shaking
      for (var i = 0; i < 5; i++) {
        streamController.add(AccelerometerEvent(0.0, 9.81, 0.0, DateTime.now()));
      }
      await pumpEventQueue();
      controller.step(1 / 60);
      expect(controller.isPhoneShaking, isFalse);

      // Rapid vertical shaking spikes should activate phone shake physics
      for (var i = 0; i < 15; i++) {
        final shake = (i.isEven ? 14.0 : -14.0);
        streamController.add(
          AccelerometerEvent(1.5, 9.81 + shake, 2.0, DateTime.now()),
        );
        await pumpEventQueue();
        controller.step(1 / 60);
      }

      expect(controller.isPhoneShaking, isTrue);
      expect(controller.calf.airBlend, greaterThan(0.5));
      expect(controller.energy, greaterThan(5));

      detector.dispose();
      await streamController.close();
    });
  });
}
