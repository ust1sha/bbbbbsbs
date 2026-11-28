import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../room/models/pet_room.dart';
import '../widgets/calf_widget_snapshot.dart';

class CalfWidgetDisplayState {
  const CalfWidgetDisplayState({
    required this.mood,
    required this.noteText,
    required this.noteSender,
    required this.satietyText,
    required this.streakText,
    required this.isHappy,
    required this.showHearts,
  });

  final String mood;
  final String noteText;
  final String noteSender;
  final String satietyText;
  final String streakText;
  final bool isHappy;
  final bool showHearts;
}

/// Synchronizes the calf's mood, latest courier note, care stats, and static
/// 2D calf snapshot to the Android & iOS home screen widgets.
class CalfHomeWidgetService {
  static const String appGroupId = 'group.com.barashik.barashik';
  static const String androidWidgetName = 'BarashikWidgetProvider';
  static const String iOSWidgetName = 'BarashikWidget';

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String? _lastSignature;
  bool _initialized = false;

  Future<void> initialize() async {
    if (!isSupportedPlatform || _initialized) return;
    _initialized = true;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (_) {}
  }

  static CalfWidgetDisplayState computeDisplayState({
    required PetRoom room,
    required String myUserId,
    required DateTime now,
  }) {
    final satiety = room.currentSatiety(now).round().clamp(0, 100);
    final tygidyk = room.currentRemoteTygidyk(now).round().clamp(0, 100);
    final streak = room.effectiveStreak(now);
    final bothOnline = room.areBothOnline(myUserId, now);

    final String mood;
    final bool isHappy;
    final bool showHearts;

    if (bothOnline) {
      mood = 'Вы оба рядом 🩷';
      isHappy = true;
      showHearts = true;
    } else if (satiety < 30) {
      mood = 'Проголодался 🥺';
      isHappy = false;
      showHearts = false;
    } else if (tygidyk >= 65) {
      mood = 'Полный тыгыдык! ⚡';
      isHappy = true;
      showHearts = false;
    } else {
      mood = 'Сыт и спокоен ✨';
      isHappy = false;
      showHearts = false;
    }

    final note = room.lastNote;
    final String noteText;
    final String noteSender;
    if (note == null || note.text.trim().isEmpty) {
      noteText = 'Напиши тёплую записку партнёру 💌';
      noteSender = 'Телёнок-курьер';
    } else {
      noteText = note.text;
      noteSender = note.senderId == myUserId
          ? 'Твоя записка'
          : '${note.senderName} пишет:';
    }

    return CalfWidgetDisplayState(
      mood: mood,
      noteText: noteText,
      noteSender: noteSender,
      satietyText: '🥛 $satiety%',
      streakText: '🔥 $streak дн.',
      isHappy: isHappy,
      showHearts: showHearts,
    );
  }

  Future<void> syncRoom({
    required PetRoom room,
    required String myUserId,
    bool force = false,
  }) async {
    if (!isSupportedPlatform) return;
    await initialize();

    final state = computeDisplayState(
      room: room,
      myUserId: myUserId,
      now: DateTime.now(),
    );

    final signature =
        '${state.mood}|${state.noteText}|${state.noteSender}|${state.satietyText}|${state.streakText}|${state.isHappy}|${state.showHearts}';
    if (!force && signature == _lastSignature) return;
    _lastSignature = signature;

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('calf_mood', state.mood),
        HomeWidget.saveWidgetData<String>('calf_note', state.noteText),
        HomeWidget.saveWidgetData<String>('calf_note_sender', state.noteSender),
        HomeWidget.saveWidgetData<String>('calf_satiety', state.satietyText),
        HomeWidget.saveWidgetData<String>('calf_streak', state.streakText),
      ]);

      // Render exact 2D calf snapshot when a Flutter view is active.
      if (PlatformDispatcher.instance.implicitView != null) {
        await HomeWidget.renderFlutterWidget(
          CalfWidgetSnapshot(
            isHappy: state.isHappy,
            showHearts: state.showHearts,
          ),
          key: 'calf_image',
          logicalSize: const Size(140, 140),
          pixelRatio: 2.0,
        );
      }

      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {
      // Never interrupt main UI if launcher widget update fails.
    }
  }

  /// Updates widget directly from background FCM data when the app is closed.
  static Future<void> updateFromBackgroundNote({
    required String senderName,
    required String text,
  }) async {
    if (!isSupportedPlatform) return;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
      await Future.wait([
        HomeWidget.saveWidgetData<String>('calf_mood', 'Новая записка 💌'),
        HomeWidget.saveWidgetData<String>('calf_note', text),
        HomeWidget.saveWidgetData<String>(
          'calf_note_sender',
          '$senderName пишет:',
        ),
      ]);
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {}
  }
}
