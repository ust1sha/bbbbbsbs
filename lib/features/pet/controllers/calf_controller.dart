import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/calf_mode.dart';
import '../models/calf_physics_state.dart';

/// Drives the 60fps spring-pendulum physics, touch petting/grabbing,
/// phone shake impulses, running cycle, and "Тыгыдык" energy meter.
class CalfController extends ChangeNotifier {
  CalfController({
    math.Random? random,
    this.onPetted,
    this.onBounceImpact,
    this.onModeChanged,
    this.onShakePeak,
  }) : _rng = random ?? math.Random();

  static const String defaultHintIcon = '✨';
  static const String defaultHintText = 'Схвати за голову или потряси телефон';

  static const List<String> _petPhrases = [
    'Ему очень приятно!',
    'Пушистый доволен',
    'Мягкий теленок мурчит',
  ];

  static const List<String> _shakePhrases = [
    'Тыгыдык-тыгыдык!',
    'Лапки в полете!',
    'Уиии, как весело!',
  ];

  final math.Random _rng;
  final VoidCallback? onPetted;
  final VoidCallback? onBounceImpact;
  final VoidCallback? onModeChanged;
  final VoidCallback? onShakePeak;

  final CalfPhysicsState calf = CalfPhysicsState();

  CalfMode mode = CalfMode.sit;
  double energy = 0; // 0..100 ("Тыгыдык")

  bool isDragging = false;
  int? _activePointerId;
  double _dragStartX = 0;
  double _dragStartY = 0;
  DateTime? _dragStartTime;
  bool _dragMoved = false;
  double _grabOffsetX = 0;
  double _grabOffsetY = 0;
  double _pointerX = 0;
  double _pointerY = 0;

  double _phoneShakeTimer = 0;
  double _shakeAx = 0;
  double _shakeAy = 0;
  double _shakeMagnitude = 0;
  double _lastShakeFeedbackTime = -1;

  double _time = 0;
  double _runPhase = 0;
  double _lastDustTime = 0;
  double _lastSparkleTime = 0;
  double _partnerHeartTimer = 0;

  bool isPartnerNearby = false;

  String hintIcon = defaultHintIcon;
  String hintText = defaultHintText;
  double _hintTimer = 0;

  bool get isPhoneShaking => _phoneShakeTimer > 0;
  int get energyPercent => energy.round().clamp(0, 100);
  bool get isHighEnergy => energyPercent >= 75;
  double get runPhase => _runPhase;

  void updateViewport(Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    calf.width = size.width;
    calf.height = size.height;
    calf.centerX = size.width * 0.5;
    calf.groundY = size.height * 0.62;

    // Uniform scale across compact (360x667) and tall/wide phones without HUD overlap
    final scaleByWidth = size.width / 380.0;
    final scaleByHeight = size.height / 740.0;
    calf.calfScale = math.min(scaleByWidth, scaleByHeight).clamp(0.78, 1.28);

    if (!calf.initializedPosition) {
      calf.x = calf.centerX;
      calf.y = calf.groundY;
      calf.initializedPosition = true;
    } else if (!isDragging && !isPhoneShaking && mode == CalfMode.sit) {
      calf.x = calf.centerX;
      calf.y = calf.groundY;
    }
  }

  void setMode(CalfMode newMode) {
    if (mode == newMode) return;
    mode = newMode;
    onModeChanged?.call();

    if (newMode == CalfMode.run) {
      _runPhase = 0;
      calf.happyTimer = math.max(calf.happyTimer, 0.55);
      _spawnDust(
        calf.x - 28 * calf.calfScale,
        calf.groundY + 12 * calf.calfScale,
        dirX: -1,
      );
      _spawnDust(
        calf.x + 28 * calf.calfScale,
        calf.groundY + 12 * calf.calfScale,
        dirX: 1,
      );
    }
    notifyListeners();
  }

  bool hitTestCalf(Offset position) {
    final s = calf.calfScale;
    final dx = position.dx - calf.x;
    final dy = position.dy - (calf.y - 68 * s);
    final rx = 98 * s;
    final ry = 122 * s;
    return (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry) <= 1.2;
  }

  void handlePointerDown(int pointerId, Offset position) {
    if (isDragging) return;
    if (!hitTestCalf(position)) return;

    isDragging = true;
    _activePointerId = pointerId;
    _dragStartX = position.dx;
    _dragStartY = position.dy;
    _pointerX = position.dx;
    _pointerY = position.dy;
    _dragStartTime = DateTime.now();
    _dragMoved = false;

    _grabOffsetX = calf.x - position.dx;
    _grabOffsetY = calf.y - position.dy;
    notifyListeners();
  }

  void handlePointerMove(int pointerId, Offset position) {
    if (!isDragging || pointerId != _activePointerId) return;

    _pointerX = position.dx;
    _pointerY = position.dy;

    final dist = _hypot(
      position.dx - _dragStartX,
      position.dy - _dragStartY,
    );
    if (dist > 10.0) {
      _dragMoved = true;
    }
  }

  void handlePointerUp(int pointerId) {
    if (!isDragging || pointerId != _activePointerId) return;

    final startTime = _dragStartTime;
    final elapsedMs = startTime == null
        ? 999
        : DateTime.now().difference(startTime).inMilliseconds;

    if (!_dragMoved && elapsedMs < 320) {
      triggerPet();
    }

    isDragging = false;
    _activePointerId = null;
    notifyListeners();
  }

  void handlePointerCancel(int pointerId) {
    if (!isDragging || pointerId != _activePointerId) return;
    isDragging = false;
    _activePointerId = null;
    notifyListeners();
  }

  void triggerPet() {
    calf.happyTimer = 0.95;
    calf.squashVel = -3.8;
    calf.earBounceVel = 6.5;
    onPetted?.call();

    final s = calf.calfScale;
    final headY = calf.y - 108 * s;
    for (var i = 0; i < 4; i++) {
      _spawnHeart(
        calf.x + (_rng.nextDouble() - 0.5) * 85 * s,
        headY + (_rng.nextDouble() - 0.5) * 30 * s,
      );
    }
    _spawnSparkle(calf.x - 65 * s, headY - 10 * s);
    _spawnSparkle(calf.x + 65 * s, headY - 15 * s);

    _setTemporaryHint(
      '🩷',
      _petPhrases[_rng.nextInt(_petPhrases.length)],
      duration: 1.6,
    );
    notifyListeners();
  }

  /// Called when both partners open the app at the same time.
  void setPartnerNearby(bool nearby) {
    if (isPartnerNearby == nearby) return;
    isPartnerNearby = nearby;
    if (nearby) {
      calf.happyTimer = math.max(calf.happyTimer, 1.2);
      calf.squashVel = -3.0;
      final s = calf.calfScale;
      final headY = calf.y - 115 * s;
      for (var i = 0; i < 4; i++) {
        _spawnHeart(
          calf.x + (_rng.nextDouble() - 0.5) * 90 * s,
          headY + (_rng.nextDouble() - 0.5) * 28 * s,
        );
      }
      _setTemporaryHint('💕', 'Вы оба рядом! Телёнок счастлив', duration: 2.2);
    }
    notifyListeners();
  }

  /// Called when either partner feeds the calf.
  void triggerFeedReaction({bool fromPartner = false}) {
    calf.happyTimer = math.max(calf.happyTimer, 1.3);
    calf.squashVel = -4.2;
    calf.earBounceVel = 7.0;
    onPetted?.call();

    final s = calf.calfScale;
    final headY = calf.y - 108 * s;
    for (var i = 0; i < 4; i++) {
      _spawnHeart(
        calf.x + (_rng.nextDouble() - 0.5) * 85 * s,
        headY + (_rng.nextDouble() - 0.5) * 28 * s,
      );
    }
    _spawnSparkle(calf.x - 62 * s, headY - 12 * s);
    _spawnSparkle(calf.x + 62 * s, headY - 14 * s);

    _setTemporaryHint(
      '🥛',
      fromPartner ? 'Партнёр покормил телёнка!' : 'Ммм, тёплое молочко!',
      duration: 1.9,
    );
    notifyListeners();
  }

  /// Called when a new courier note arrives from the partner.
  void triggerNoteArrivedReaction(String senderName) {
    calf.happyTimer = math.max(calf.happyTimer, 1.25);
    calf.squashVel = -3.8;
    calf.earBounceVel = 6.5;
    onPetted?.call();

    final s = calf.calfScale;
    final headY = calf.y - 115 * s;
    for (var i = 0; i < 3; i++) {
      _spawnHeart(
        calf.x + (_rng.nextDouble() - 0.5) * 80 * s,
        headY + (_rng.nextDouble() - 0.5) * 24 * s,
      );
    }
    _spawnSparkle(calf.x + 60 * s, headY - 14 * s);
    _setTemporaryHint('💌', 'Записка от $senderName!', duration: 2.2);
    notifyListeners();
  }

  /// Mirrors partner's active "Тыгыдык" spike when idle locally.
  void applyRemoteTygidyk(double remoteValue) {
    if (isDragging || isPhoneShaking || mode == CalfMode.run) return;
    if (remoteValue > energy + 8.0) {
      energy = remoteValue.clamp(0.0, 100.0);
      notifyListeners();
    }
  }

  /// Feeds linear acceleration (m/s^2, gravity removed) from the device
  /// accelerometer so shaking the phone feels just like grabbing & shaking.
  void applyShakeAcceleration(double lx, double ly, double lz) {
    final mag = math.sqrt(lx * lx + ly * ly + lz * lz);
    if (mag < 2.8) return;

    _phoneShakeTimer = 0.30;
    _shakeMagnitude = mag;

    // Combine up-down (Y) and forward-back (Z) into vertical limb bounce so
    // any natural hand-shaking orientation makes the calf's limbs flop!
    final effectiveY = ly + lz * 0.65;
    _shakeAx = (lx * 260).clamp(-4500.0, 4500.0);
    _shakeAy = (effectiveY * 320).clamp(-5500.0, 5500.0);

    if (mag > 9.5 && _time - _lastShakeFeedbackTime > 0.25) {
      _lastShakeFeedbackTime = _time;
      onShakePeak?.call();
      if (_hintTimer <= 0) {
        _setTemporaryHint(
          '⚡',
          _shakePhrases[_rng.nextInt(_shakePhrases.length)],
          duration: 1.4,
        );
      }
    }
  }

  void _setTemporaryHint(
    String icon,
    String text, {
    double duration = 2.0,
  }) {
    hintIcon = icon;
    hintText = text;
    _hintTimer = duration;
  }

  /// Advances the physics simulation by [rawDt] seconds.
  void step(double rawDt) {
    final dt = rawDt.clamp(0.001, 0.033);
    _time += dt;

    if (_hintTimer > 0) {
      _hintTimer -= dt;
      if (_hintTimer <= 0) {
        hintIcon = defaultHintIcon;
        hintText = defaultHintText;
      }
    }

    if (_phoneShakeTimer > 0) {
      _phoneShakeTimer = math.max(0, _phoneShakeTimer - dt);
      _shakeAx *= math.exp(-7.5 * dt);
      _shakeAy *= math.exp(-7.5 * dt);
    } else {
      _shakeAx = 0;
      _shakeAy = 0;
      _shakeMagnitude = 0;
    }

    // Periodic blinking
    calf.blinkTimer -= dt;
    if (calf.blinkTimer <= 0) {
      calf.blinkProgress += dt * 9.5;
      if (calf.blinkProgress >= math.pi) {
        calf.blinkProgress = 0;
        calf.blinkTimer = 2.4 + _rng.nextDouble() * 2.8;
      }
    }

    if (calf.happyTimer > 0) {
      calf.happyTimer = math.max(0, calf.happyTimer - dt);
    }

    // Continuous cozy hearts when both partners are online simultaneously
    if (isPartnerNearby) {
      _partnerHeartTimer += dt;
      if (_partnerHeartTimer >= 1.55) {
        _partnerHeartTimer = 0;
        final s = calf.calfScale;
        _spawnHeart(
          calf.x + (_rng.nextDouble() - 0.5) * 84 * s,
          calf.y - 122 * s,
        );
        calf.happyTimer = math.max(calf.happyTimer, 0.45);
      }
    } else {
      _partnerHeartTimer = 0;
    }

    // --- Position & Velocity ---
    calf.prevVx = calf.vx;
    calf.prevVy = calf.vy;

    final s = calf.calfScale;

    if (isDragging) {
      final padX = 60 * s;
      final minY = math.min(calf.height - 95, 130 * s + 60);
      final maxY = math.max(minY + 10, calf.height - 85);

      final targetX = (_pointerX + _grabOffsetX).clamp(
        padX,
        math.max(padX, calf.width - padX),
      );
      final targetY = (_pointerY + _grabOffsetY).clamp(minY, maxY);

      const followStiffness = 28.0;
      final newVx = (targetX - calf.x) * followStiffness;
      final newVy = (targetY - calf.y) * followStiffness;

      calf.vx = calf.vx * 0.35 + newVx * 0.65;
      calf.vy = calf.vy * 0.35 + newVy * 0.65;

      calf.x += calf.vx * dt;
      calf.y += calf.vy * dt;
    } else if (isPhoneShaking) {
      // Lift the calf smoothly into the air and drive bounce from phone motion
      final hoverX = calf.centerX + (_shakeAx * 0.011).clamp(-48.0, 48.0) * s;
      final hoverY =
          calf.groundY - 46 * s + (_shakeAy * 0.014).clamp(-58.0, 44.0) * s;

      final targetVx = (hoverX - calf.x) * 22 + _shakeAx * 0.085;
      final targetVy = (hoverY - calf.y) * 24 + _shakeAy * 0.095;

      calf.vx = calf.vx * 0.4 + targetVx * 0.6;
      calf.vy = calf.vy * 0.4 + targetVy * 0.6;

      calf.x += calf.vx * dt;
      calf.y += calf.vy * dt;
    } else if (mode == CalfMode.run) {
      _runPhase += dt * 13.0;
      final hopHeight = math.sin(_runPhase).abs() * 32 * s;
      final targetX = calf.centerX + math.sin(_runPhase * 0.5) * 14 * s;
      final targetY = calf.groundY - 24 * s - hopHeight;

      final prevX = calf.x;
      final prevY = calf.y;
      calf.x += (targetX - calf.x) * math.min(1.0, dt * 12);
      calf.y += (targetY - calf.y) * math.min(1.0, dt * 16);

      calf.vx = (calf.x - prevX) / math.max(dt, 0.001);
      calf.vy = (calf.y - prevY) / math.max(dt, 0.001);

      if (math.sin(_runPhase) < 0.18 && _time - _lastDustTime > 0.22) {
        _lastDustTime = _time;
        final side = math.cos(_runPhase) > 0 ? 1.0 : -1.0;
        _spawnDust(
          calf.x + side * 34 * s,
          calf.groundY + 10 * s,
          dirX: side,
        );
      }

      if (_time - _lastSparkleTime > 0.52) {
        _lastSparkleTime = _time;
        if (_rng.nextDouble() < 0.45) {
          _spawnHeart(
            calf.x + (_rng.nextDouble() - 0.5) * 90 * s,
            calf.y - 115 * s,
          );
        } else {
          _spawnSparkle(
            calf.x + (_rng.nextDouble() - 0.5) * 120 * s,
            calf.y - 90 * s,
          );
        }
      }
    } else {
      // Sitting mode: spring back to center and settle with gravity + plush bounce
      calf.vx += (calf.centerX - calf.x) * 18 * dt;
      calf.vx *= math.exp(-7 * dt);
      calf.x += calf.vx * dt;

      if (calf.y < calf.groundY - 0.5 || calf.vy < 0) {
        calf.vy += 1750 * dt;
        calf.y += calf.vy * dt;

        if (calf.y >= calf.groundY) {
          final impactSpeed = calf.vy;
          calf.y = calf.groundY;
          if (impactSpeed > 180) {
            calf.vy = -impactSpeed * 0.22;
            calf.squashVel = -math.min(5.2, impactSpeed * 0.0065);
            calf.earBounceVel = math.min(7.0, impactSpeed * 0.008);
            _spawnDust(calf.x - 32 * s, calf.groundY + 12 * s, dirX: -1);
            _spawnDust(calf.x + 32 * s, calf.groundY + 12 * s, dirX: 1);
            onBounceImpact?.call();
          } else {
            calf.vy = 0;
          }
        }
      } else {
        calf.y = calf.groundY;
        calf.vy = 0;
      }
    }

    // Acceleration (with external phone shake acceleration combined)
    final rawAx = (calf.vx - calf.prevVx) / math.max(dt, 0.008);
    final rawAy = (calf.vy - calf.prevVy) / math.max(dt, 0.008);
    calf.ax = (rawAx + (isPhoneShaking ? _shakeAx * 0.55 : 0)).clamp(
      -6500.0,
      6500.0,
    );
    calf.ay = (rawAy + (isPhoneShaking ? _shakeAy * 0.65 : 0)).clamp(
      -6500.0,
      6500.0,
    );

    // Pose blends
    final liftHeight = math.max(0.0, calf.groundY - calf.y);
    final targetAir =
        (isDragging ||
                isPhoneShaking ||
                mode == CalfMode.run ||
                liftHeight > 14 * s)
            ? 1.0
            : 0.0;
    calf.airBlend += (targetAir - calf.airBlend) * math.min(1.0, dt * 11);

    final targetRun =
        (mode == CalfMode.run && !isDragging && !isPhoneShaking) ? 1.0 : 0.0;
    calf.runBlend += (targetRun - calf.runBlend) * math.min(1.0, dt * 10);

    // --- Тыгыдык Energy Meter ---
    final speedMag = _hypot(calf.vx, calf.vy);
    final accelMag = _hypot(calf.ax, calf.ay);

    if ((isDragging && _dragMoved) || isPhoneShaking) {
      final shakeBonus = isPhoneShaking ? _shakeMagnitude * 2.4 : 0.0;
      final shakePower =
          (speedMag * 0.055 + accelMag * 0.0045 + shakeBonus) * dt;
      energy = math.min(100.0, energy + shakePower);
      if (speedMag < 120 && !isPhoneShaking) {
        energy = math.max(0.0, energy - 16 * dt);
      }
    } else if (mode == CalfMode.run) {
      energy = math.min(88.0, energy + 35 * dt);
    } else {
      energy = math.max(0.0, energy - 28 * dt);
    }

    // Spawn sparkles/hearts/dust when vigorously shaking (pointer or phone)
    final vigorousShake =
        (isDragging && speedMag > 340) ||
        (isPhoneShaking && _shakeMagnitude > 5.0);
    if (vigorousShake && _time - _lastSparkleTime > 0.16) {
      _lastSparkleTime = _time;
      if (energy > 65 && _rng.nextDouble() < 0.5) {
        _spawnHeart(
          calf.x + (_rng.nextDouble() - 0.5) * 95 * s,
          calf.y - 105 * s,
        );
      } else {
        _spawnSparkle(
          calf.x + (_rng.nextDouble() - 0.5) * 110 * s,
          calf.y - 75 * s,
        );
      }
      if (_rng.nextDouble() < 0.45) {
        _spawnDust(
          calf.x + (_rng.nextDouble() - 0.5) * 70 * s,
          calf.y - 10 * s,
          dirX: _rng.nextBool() ? -1 : 1,
        );
      }
    }

    // --- Limb Spring-Pendulum Physics ---
    final vertTorque = (-calf.ay * 0.011) + (-calf.vy * 0.028);
    final horizTorque = -calf.ax * 0.0055;

    if (mode == CalfMode.run && !isDragging && !isPhoneShaking) {
      final sVal = math.sin(_runPhase);
      // Cheerful raised arms waving + true alternating running stride
      // (same-sign wave keeps one leg planted down while the other kicks high)
      calf.leftArm.step(0.14 + sVal * 0.34, 0, dt);
      calf.rightArm.step(-0.14 - math.sin(_runPhase + 0.45) * 0.34, 0, dt);
      calf.leftLeg.step(0.28 + sVal * 0.46, 0, dt);
      calf.rightLeg.step(-0.28 + sVal * 0.46, 0, dt);
    } else {
      final restArmL = calf.airBlend * 0.22;
      final restArmR = -calf.airBlend * 0.22;
      final restLegL = calf.airBlend * 0.12;
      final restLegR = -calf.airBlend * 0.12;

      final phaseOsc = math.sin(_time * 16);
      final shakeGain = (isDragging || isPhoneShaking) ? 1.0 : 0.45;
      final highVert = calf.vy.abs() > 150 || _shakeMagnitude > 6.0;

      final tArmL = (vertTorque * 1.15 + horizTorque) * shakeGain;
      final tArmR = (-vertTorque * 1.15 + horizTorque) * shakeGain;
      final tLegL =
          (-vertTorque * 1.05 +
              horizTorque * 0.8 +
              (highVert ? phaseOsc * 14 : 0)) *
          shakeGain;
      final tLegR =
          (vertTorque * 1.05 +
              horizTorque * 0.8 -
              (highVert ? phaseOsc * 14 : 0)) *
          shakeGain;

      calf.leftArm.step(restArmL, tArmL, dt);
      calf.rightArm.step(restArmR, tArmR, dt);
      calf.leftLeg.step(restLegL, tLegL, dt);
      calf.rightLeg.step(restLegR, tLegR, dt);
    }

    // --- Secondary Plush Physics ---
    final targetTilt = (mode == CalfMode.run && !isDragging && !isPhoneShaking)
        ? math.sin(_runPhase * 0.5) * 0.085
        : (-calf.vx * 0.00038).clamp(-0.28, 0.28);

    calf.bodyTiltVel += (targetTilt - calf.bodyTilt) * 85 * dt;
    calf.bodyTiltVel *= math.exp(-9 * dt);
    calf.bodyTilt += calf.bodyTiltVel * dt;

    // Breathing + stretch
    final breath = (mode == CalfMode.sit && !isDragging && !isPhoneShaking)
        ? math.sin(_time * 2.5) * 0.022
        : 0.0;
    final velocityStretch = (-calf.vy * 0.00009).clamp(-0.08, 0.08);
    final targetScaleY = 1.0 + breath + velocityStretch;

    calf.squashVel += (targetScaleY - calf.scaleY) * 140 * dt;
    calf.squashVel *= math.exp(-10 * dt);
    calf.scaleY += calf.squashVel * dt;
    calf.scaleX = 1.0 / math.sqrt(calf.scaleY.clamp(0.78, 1.25));

    // Ear & tuft bounce
    calf.earBounceVel += (-calf.earBounce * 130 + (-calf.vy * 0.014)) * dt;
    calf.earBounceVel *= math.exp(-8.5 * dt);
    calf.earBounce = (calf.earBounce + calf.earBounceVel * dt).clamp(
      -0.45,
      0.45,
    );

    calf.tuftSwayVel += (-calf.tuftSway * 110 + (-calf.vx * 0.012)) * dt;
    calf.tuftSwayVel *= math.exp(-8 * dt);
    calf.tuftSway = (calf.tuftSway + calf.tuftSwayVel * dt).clamp(-0.4, 0.4);

    // --- Particles ---
    for (var i = calf.particles.length - 1; i >= 0; i--) {
      final p = calf.particles[i];
      p.life += dt;
      if (p.life >= p.maxLife) {
        calf.particles.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= math.exp(-2.2 * dt);
      if (p.type == ParticleType.dust) {
        p.size += 12 * dt;
      }
      p.alpha = (1.0 - (p.life / p.maxLife)).clamp(0.0, 1.0);
    }

    notifyListeners();
  }

  void _spawnHeart(double x, double y) {
    final s = calf.calfScale;
    calf.particles.add(
      CalfParticle(
        type: ParticleType.heart,
        x: x,
        y: y,
        vx: (_rng.nextDouble() - 0.5) * 45,
        vy: -65 - _rng.nextDouble() * 35,
        size: (9 + _rng.nextDouble() * 6) * s,
        alpha: 1.0,
        maxLife: 0.9 + _rng.nextDouble() * 0.45,
        rot: (_rng.nextDouble() - 0.5) * 0.5,
      ),
    );
  }

  void _spawnSparkle(double x, double y) {
    final s = calf.calfScale;
    calf.particles.add(
      CalfParticle(
        type: ParticleType.sparkle,
        x: x,
        y: y,
        vx: (_rng.nextDouble() - 0.5) * 60,
        vy: -25 - _rng.nextDouble() * 45,
        size: (6 + _rng.nextDouble() * 6) * s,
        alpha: 1.0,
        maxLife: 0.65 + _rng.nextDouble() * 0.35,
        rot: _rng.nextDouble() * math.pi,
      ),
    );
  }

  void _spawnDust(double x, double y, {double dirX = 0}) {
    final s = calf.calfScale;
    calf.particles.add(
      CalfParticle(
        type: ParticleType.dust,
        x: x,
        y: y,
        vx: dirX * (25 + _rng.nextDouble() * 35) +
            (_rng.nextDouble() - 0.5) * 30,
        vy: -10 - _rng.nextDouble() * 25,
        size: (8 + _rng.nextDouble() * 8) * s,
        alpha: 0.85,
        maxLife: 0.5 + _rng.nextDouble() * 0.3,
        rot: _rng.nextDouble() * math.pi * 2,
      ),
    );
  }
}

double _hypot(double dx, double dy) => math.sqrt(dx * dx + dy * dy);
