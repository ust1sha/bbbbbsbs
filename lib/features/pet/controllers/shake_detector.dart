import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

typedef ShakeCallback = void Function(double lx, double ly, double lz);

/// Listens to the device accelerometer (via `sensors_plus`), removes gravity
/// with a low-pass filter, and forwards linear shake acceleration impulses.
class ShakeDetector {
  ShakeDetector({
    required this.onShake,
    Stream<AccelerometerEvent>? eventStream,
  }) : _customStream = eventStream;

  final ShakeCallback onShake;
  final Stream<AccelerometerEvent>? _customStream;

  StreamSubscription<AccelerometerEvent>? _subscription;
  bool _hasGravity = false;
  DateTime? _lastTimestamp;
  double _gx = 0;
  double _gy = 0;
  double _gz = 0;

  bool get isSupportedPlatform {
    if (_customStream != null) return true;
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  void start() {
    if (_subscription != null || !isSupportedPlatform) return;

    runZonedGuarded(
      () {
        final stream = _customStream ??
            accelerometerEventStream(
              samplingPeriod: SensorInterval.gameInterval,
            );
        _subscription = stream.listen(
          _handleEvent,
          onError: (_) => stop(),
          cancelOnError: false,
        );
      },
      (_, _) {
        // Gracefully ignore missing plugin / unavailable sensor hardware.
        stop();
      },
    );
  }

  void _handleEvent(AccelerometerEvent event) {
    if (!_hasGravity) {
      _gx = event.x;
      _gy = event.y;
      _gz = event.z;
      _lastTimestamp = event.timestamp;
      _hasGravity = true;
      return;
    }

    // Time-normalized low-pass constant so 50Hz iOS and 100-200Hz Android
    // sensors filter gravity identically across all phone models.
    final prevTs = _lastTimestamp;
    _lastTimestamp = event.timestamp;
    final dtSec = prevTs == null
        ? 0.02
        : (event.timestamp.difference(prevTs).inMicroseconds / 1000000.0)
            .clamp(0.004, 0.15);
    final alpha = math.exp(-dtSec / 0.14);

    _gx = alpha * _gx + (1.0 - alpha) * event.x;
    _gy = alpha * _gy + (1.0 - alpha) * event.y;
    _gz = alpha * _gz + (1.0 - alpha) * event.z;

    final lx = event.x - _gx;
    final ly = event.y - _gy;
    final lz = event.z - _gz;
    onShake(lx, ly, lz);
  }

  void stop() {
    final sub = _subscription;
    _subscription = null;
    _hasGravity = false;
    _lastTimestamp = null;
    sub?.cancel().catchError((_) {});
  }

  void dispose() => stop();
}
