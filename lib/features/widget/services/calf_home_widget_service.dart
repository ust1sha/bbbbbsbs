import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../pet/models/calf_mode.dart';
import '../../room/models/pet_room.dart';
import 'calf_snapshot_renderer.dart';

class CalfWidgetDisplayState {
  const CalfWidgetDisplayState({
    required this.pose,
    required this.mood,
    required this.noteText,
    required this.noteSender,
    required this.satietyText,
    required this.tygidykText,
    required this.streakText,
    required this.partnerStatus,
    required this.satietyPercent,
    required this.tygidykPercent,
    required this.isRunning,
    required this.isHappy,
    required this.showHearts,
  });

  final String pose; // 'sit' | 'happy' | 'run'
  final String mood;
  final String noteText;
  final String noteSender;
  final String satietyText;
  final String tygidykText;
  final String streakText;
  final String partnerStatus;
  final int satietyPercent;
  final int tygidykPercent;
  final bool isRunning;
  final bool isHappy;
  final bool showHearts;
}

/// Synchronizes the live calf pose, mood, care meters, partner presence, and
/// latest courier note to Android & iOS home screen widgets.
class CalfHomeWidgetService {
  static const String appGroupId = 'group.com.barashik.barashik';
  static const String androidWidgetName = 'BarashikWidgetProvider';
  static const String iOSWidgetName = 'BarashikWidget';

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// `ui.Image.toByteData()` stalls inside Flutter's `testWidgets` FakeAsync zone,
  /// so widget tests disable offscreen PNG encoding while unit tests verify it.
  @visibleForTesting
  static bool disableSnapshotRenderingForTests = false;

  String? _lastDataSignature;
  String? _lastImageSignature;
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
    CalfMode localMode = CalfMode.sit,
    double? localTygidyk,
    bool localIsHappy = false,
  }) {
    final satiety = room.currentSatiety(now).round().clamp(0, 100);
    final remoteTygidyk = room.currentRemoteTygidyk(now);
    final tygidyk = (localTygidyk ?? remoteTygidyk).round().clamp(0, 100);
    final streak = room.effectiveStreak(now);
    final bothOnline = room.areBothOnline(myUserId, now);
    final partner = room.partnerOf(myUserId);
    final isRunning = localMode == CalfMode.run;

    final String mood;
    final String pose;
    final bool isHappy;
    final bool showHearts;

    if (isRunning) {
      pose = 'run';
      mood = 'Бежит! Тыгыдык ⚡';
      isHappy = true;
      showHearts = bothOnline;
    } else if (bothOnline) {
      pose = 'happy';
      mood = 'Вы оба рядом 🩷';
      isHappy = true;
      showHearts = true;
    } else if (localIsHappy) {
      pose = 'happy';
      mood = 'Доволен и мурчит 🩷';
      isHappy = true;
      showHearts = true;
    } else if (satiety < 30) {
      pose = 'sit';
      mood = 'Проголодался 🥺';
      isHappy = false;
      showHearts = false;
    } else if (tygidyk >= 65) {
      pose = 'happy';
      mood = 'Полный тыгыдык! ⚡';
      isHappy = true;
      showHearts = false;
    } else {
      pose = 'sit';
      mood = 'Сыт и спокоен ✨';
      isHappy = false;
      showHearts = false;
    }

    final String partnerStatus;
    if (partner == null) {
      partnerStatus = 'Код ${room.code}';
    } else if (bothOnline) {
      partnerStatus = '${partner.name} рядом 🟢';
    } else {
      partnerStatus = '${partner.name} не в сети';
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
      pose: pose,
      mood: mood,
      noteText: noteText,
      noteSender: noteSender,
      satietyText: '🥛 $satiety%',
      tygidykText: '⚡ $tygidyk%',
      streakText: '🔥 $streak дн.',
      partnerStatus: partnerStatus,
      satietyPercent: satiety,
      tygidykPercent: tygidyk,
      isRunning: isRunning,
      isHappy: isHappy,
      showHearts: showHearts,
    );
  }

  /// Ensures a clean default calf widget is populated before any room is joined.
  Future<void> syncPlaceholderIfNeeded() async {
    if (!isSupportedPlatform) return;
    await initialize();
    if (_lastDataSignature != null) return;

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('calf_pose', 'sit'),
        HomeWidget.saveWidgetData<String>('calf_mood', 'Ждёт тебя ✨'),
        HomeWidget.saveWidgetData<String>(
          'calf_note',
          'Открой приложение и создай комнату 💌',
        ),
        HomeWidget.saveWidgetData<String>('calf_note_sender', 'Пушистый телёнок'),
        HomeWidget.saveWidgetData<String>('calf_satiety', '🥛 80%'),
        HomeWidget.saveWidgetData<String>('calf_tygidyk', '⚡ 0%'),
        HomeWidget.saveWidgetData<int>('calf_satiety_num', 80),
        HomeWidget.saveWidgetData<String>('calf_streak', '🔥 0 дн.'),
        HomeWidget.saveWidgetData<String>('calf_partner_status', 'Комната не выбрана'),
      ]);

      if (!disableSnapshotRenderingForTests) {
        final pngBytes = await CalfSnapshotRenderer.renderPngBytes();
        if (pngBytes != null) {
          await HomeWidget.saveFile(
            'calf_image',
            pngBytes,
            extension: 'png',
            appGroupId: appGroupId,
          );
        }
      }

      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {}
  }

  Future<void> syncRoom({
    required PetRoom room,
    required String myUserId,
    CalfMode localMode = CalfMode.sit,
    double? localTygidyk,
    bool localIsHappy = false,
    bool force = false,
  }) async {
    if (!isSupportedPlatform) return;
    await initialize();

    final state = computeDisplayState(
      room: room,
      myUserId: myUserId,
      now: DateTime.now(),
      localMode: localMode,
      localTygidyk: localTygidyk,
      localIsHappy: localIsHappy,
    );

    final dataSig =
        '${state.pose}|${state.mood}|${state.noteText}|${state.noteSender}|${state.satietyText}|${state.tygidykText}|${state.streakText}|${state.partnerStatus}';
    if (!force && dataSig == _lastDataSignature) return;
    _lastDataSignature = dataSig;

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('calf_pose', state.pose),
        HomeWidget.saveWidgetData<String>('calf_mood', state.mood),
        HomeWidget.saveWidgetData<String>('calf_note', state.noteText),
        HomeWidget.saveWidgetData<String>('calf_note_sender', state.noteSender),
        HomeWidget.saveWidgetData<String>('calf_satiety', state.satietyText),
        HomeWidget.saveWidgetData<String>('calf_tygidyk', state.tygidykText),
        HomeWidget.saveWidgetData<int>('calf_satiety_num', state.satietyPercent),
        HomeWidget.saveWidgetData<String>('calf_streak', state.streakText),
        HomeWidget.saveWidgetData<String>(
          'calf_partner_status',
          state.partnerStatus,
        ),
      ]);
    } catch (_) {}

    // Render live PNG snapshot independently so text/stats always update even
    // if image generation fails.
    final imageSig = '${state.pose}|${state.isHappy}|${state.showHearts}';
    if (!disableSnapshotRenderingForTests &&
        (force || imageSig != _lastImageSignature)) {
      _lastImageSignature = imageSig;
      try {
        final pngBytes = await CalfSnapshotRenderer.renderPngBytes(
          isRunning: state.isRunning,
          isHappy: state.isHappy,
          showHearts: state.showHearts,
        );
        if (pngBytes != null) {
          await HomeWidget.saveFile(
            'calf_image',
            pngBytes,
            extension: 'png',
            appGroupId: appGroupId,
          );
        }
      } catch (_) {}
    }

    try {
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {}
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
        HomeWidget.saveWidgetData<String>('calf_pose', 'happy'),
        HomeWidget.saveWidgetData<String>('calf_mood', 'Новая записка 💌'),
        HomeWidget.saveWidgetData<String>('calf_note', text),
        HomeWidget.saveWidgetData<String>(
          'calf_note_sender',
          '$senderName пишет:',
        ),
      ]);
      final pngBytes = await CalfSnapshotRenderer.renderPngBytes(
        isHappy: true,
        showHearts: true,
      );
      if (pngBytes != null) {
        await HomeWidget.saveFile(
          'calf_image',
          pngBytes,
          extension: 'png',
          appGroupId: appGroupId,
        );
      }
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {}
  }
}
