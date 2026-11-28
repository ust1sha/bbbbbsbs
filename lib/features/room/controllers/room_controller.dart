import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../pet/models/calf_mode.dart';
import '../../widget/services/calf_home_widget_service.dart';
import '../models/couple_note.dart';
import '../models/pet_room.dart';
import '../models/user_session.dart';
import '../repositories/room_repository.dart';
import '../services/push_notification_service.dart';
import '../services/session_storage.dart';

/// Coordinates room membership, real-time Firestore/local sync, presence,
/// care meters, streak tracking, and courier note notifications.
class RoomController extends ChangeNotifier {
  RoomController({
    required RoomRepository repository,
    SessionStorage? storage,
    PushNotificationService? pushService,
    CalfHomeWidgetService? widgetService,
    this.onBothOnlineChanged,
    this.onPartnerNoteArrived,
    this.onPartnerFedCalf,
    this.onRemoteTygidykUpdated,
  })  : _repo = repository,
        _storage = storage ?? SessionStorage(),
        _pushService = pushService ?? PushNotificationService(),
        _widgetService = widgetService ?? CalfHomeWidgetService();

  final RoomRepository _repo;
  final SessionStorage _storage;
  final PushNotificationService _pushService;
  final CalfHomeWidgetService _widgetService;

  ValueChanged<bool>? onBothOnlineChanged;
  ValueChanged<CoupleNote>? onPartnerNoteArrived;
  VoidCallback? onPartnerFedCalf;
  ValueChanged<double>? onRemoteTygidykUpdated;

  UserSession? session;
  PetRoom? room;
  String? savedName;
  String? _userId;

  bool isInitializing = true;
  bool isBusy = false;
  String? errorMessage;

  StreamSubscription<PetRoom?>? _roomSub;
  Timer? _heartbeatTimer;
  Timer? _clockTimer;

  bool _wasBothOnline = false;
  String? _lastSeenNoteId;
  int? _lastFedMs;
  DateTime _lastTygidykSyncAt = DateTime.fromMillisecondsSinceEpoch(0);
  double _lastSyncedTygidyk = 0;

  CalfMode _localMode = CalfMode.sit;
  double? _localTygidyk;
  bool _localHappy = false;
  DateTime _lastWidgetSyncAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get hasSession => session != null;

  double get currentSatiety =>
      room?.currentSatiety(DateTime.now()) ?? 80.0;

  int get effectiveStreak => room?.effectiveStreak(DateTime.now()) ?? 0;

  int get caredTodayCount => room?.caredTodayCount(DateTime.now()) ?? 0;

  bool get isPartnerJoined =>
      room != null && session != null && room!.partnerOf(session!.userId) != null;

  String? get partnerName =>
      (room != null && session != null) ? room!.partnerOf(session!.userId)?.name : null;

  bool get isPartnerOnline {
    if (room == null || session == null) return false;
    return room!.isPartnerOnline(session!.userId, DateTime.now());
  }

  bool get areBothOnline {
    if (room == null || session == null) return false;
    return room!.areBothOnline(session!.userId, DateTime.now());
  }

  CoupleNote? get activeNote => room?.lastNote;

  Future<void> restoreSession() async {
    isInitializing = true;
    notifyListeners();

    try {
      _userId = await _storage.getOrCreateUserId();
      savedName = await _storage.loadSavedName();
      await _widgetService.initialize();

      await _pushService.initialize(
        onTokenChanged: _handleFcmTokenUpdated,
        onNoteTapped: (_) {
          // App opens directly into the active room where the bubble is displayed.
        },
      );

      final loaded = await _storage.loadSession();
      if (loaded != null) {
        session = loaded;
        _attachToRoom(loaded);
      } else {
        unawaited(_widgetService.syncPlaceholderIfNeeded());
      }
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> createRoom(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      errorMessage = 'Пожалуйста, введи своё имя';
      notifyListeners();
      return false;
    }

    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final uid = _userId ?? await _storage.getOrCreateUserId();
      _userId = uid;

      final created = await _repo.createRoom(
        userId: uid,
        userName: cleanName,
        fcmToken: _pushService.currentToken,
      );

      final nextSession = UserSession(
        userId: uid,
        userName: cleanName,
        roomCode: created.code,
      );
      await _storage.saveSession(nextSession);

      savedName = cleanName;
      session = nextSession;
      room = created;
      _attachToRoom(nextSession);
      await _syncWidgetNow(force: true);
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> joinRoom({
    required String name,
    required String code,
  }) async {
    final cleanName = name.trim();
    final cleanCode = code.trim();
    if (cleanName.isEmpty) {
      errorMessage = 'Пожалуйста, введи своё имя';
      notifyListeners();
      return false;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(cleanCode)) {
      errorMessage = 'Введи 6-значный код комнаты';
      notifyListeners();
      return false;
    }

    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final uid = _userId ?? await _storage.getOrCreateUserId();
      _userId = uid;

      final joined = await _repo.joinRoom(
        code: cleanCode,
        userId: uid,
        userName: cleanName,
        fcmToken: _pushService.currentToken,
      );

      final nextSession = UserSession(
        userId: uid,
        userName: cleanName,
        roomCode: joined.code,
      );
      await _storage.saveSession(nextSession);

      savedName = cleanName;
      session = nextSession;
      room = joined;
      _attachToRoom(nextSession);
      await _syncWidgetNow(force: true);
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> leaveRoom() async {
    final current = session;
    _detachRoom();
    if (current != null) {
      try {
        await _repo.updatePresence(
          code: current.roomCode,
          userId: current.userId,
          userName: current.userName,
          isOnline: false,
        );
      } catch (_) {}
    }
    await _storage.clearRoom();
    session = null;
    room = null;
    errorMessage = null;
    _wasBothOnline = false;
    _lastSeenNoteId = null;
    _lastFedMs = null;
    notifyListeners();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> setAppForeground(bool isForeground) async {
    final current = session;
    if (current == null) return;

    if (isForeground) {
      _startTimers(current);
    } else {
      _heartbeatTimer?.cancel();
      _heartbeatTimer = null;
    }

    try {
      await _repo.updatePresence(
        code: current.roomCode,
        userId: current.userId,
        userName: current.userName,
        isOnline: isForeground,
        fcmToken: _pushService.currentToken,
      );
    } catch (_) {}
  }

  /// Mirrors the live app state (Sit/Run, Тыгыдык, happy reaction) directly
  /// to the home screen widget so the widget always matches the app.
  Future<void> syncWidgetFromApp({
    CalfMode? mode,
    double? tygidyk,
    bool? isHappy,
    bool force = false,
  }) async {
    if (mode != null) _localMode = mode;
    if (tygidyk != null) _localTygidyk = tygidyk;
    if (isHappy != null) _localHappy = isHappy;

    final now = DateTime.now();
    if (!force && now.difference(_lastWidgetSyncAt).inMilliseconds < 800) {
      return;
    }
    await _syncWidgetNow(force: force);
  }

  Future<void> _syncWidgetNow({bool force = false}) async {
    final currentSession = session;
    final currentRoom = room;
    if (currentSession == null || currentRoom == null) return;
    _lastWidgetSyncAt = DateTime.now();
    await _widgetService.syncRoom(
      room: currentRoom,
      myUserId: currentSession.userId,
      localMode: _localMode,
      localTygidyk: _localTygidyk,
      localIsHappy: _localHappy,
      force: force,
    );
  }

  Future<void> feedCalf() async {
    final current = session;
    if (current == null) return;
    _lastFedMs = DateTime.now().millisecondsSinceEpoch;
    _localHappy = true;
    try {
      await _repo.feedCalf(code: current.roomCode, userId: current.userId);
    } catch (_) {}
    await _syncWidgetNow(force: true);
  }

  Future<void> reportTygidyk(double value, {bool force = false}) async {
    final current = session;
    if (current == null) return;

    final now = DateTime.now();
    final elapsedMs = now.difference(_lastTygidykSyncAt).inMilliseconds;
    final diff = (value - _lastSyncedTygidyk).abs();

    if (!force && (elapsedMs < 1200 || diff < 4.0)) return;
    if (value < 2.0 && _lastSyncedTygidyk < 2.0) return;

    _lastTygidykSyncAt = now;
    _lastSyncedTygidyk = value;
    try {
      await _repo.syncTygidyk(
        code: current.roomCode,
        userId: current.userId,
        tygidyk: value,
      );
    } catch (_) {}
  }

  Future<void> sendNote(String text) async {
    final current = session;
    final clean = text.trim();
    if (current == null || clean.isEmpty) return;

    final now = DateTime.now();
    final note = CoupleNote(
      id: '${now.millisecondsSinceEpoch}_${current.userId}',
      senderId: current.userId,
      senderName: current.userName,
      text: clean,
      sentAt: now,
    );
    _lastSeenNoteId = note.id;

    try {
      await _repo.sendNote(code: current.roomCode, note: note);
    } catch (_) {}
  }

  Future<void> dismissNote() async {
    final current = session;
    if (current == null) return;
    try {
      await _repo.clearNote(code: current.roomCode);
    } catch (_) {}
  }

  void _attachToRoom(UserSession s) {
    _detachRoom();

    _roomSub = _repo.watchRoom(s.roomCode).listen(
      (updated) {
        if (updated == null) return;
        _handleRoomUpdate(updated, s);
      },
      onError: (_) {},
    );

    _repo
        .updatePresence(
          code: s.roomCode,
          userId: s.userId,
          userName: s.userName,
          isOnline: true,
          fcmToken: _pushService.currentToken,
        )
        .catchError((_) {});

    _startTimers(s);
  }

  void _startTimers(UserSession s) {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _repo
          .updatePresence(
            code: s.roomCode,
            userId: s.userId,
            userName: s.userName,
            isOnline: true,
            fcmToken: _pushService.currentToken,
          )
          .catchError((_) {});
    });

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _evaluateOnlineState();
      _syncWidgetNow();
      notifyListeners();
    });
  }

  void _handleRoomUpdate(PetRoom updated, UserSession s) {
    final prevRoom = room;
    room = updated;

    // Detect partner feeding event
    final fedMs = updated.lastFedAtMsSafe;
    if (prevRoom != null && _lastFedMs != null && fedMs > _lastFedMs! + 1500) {
      _lastFedMs = fedMs;
      onPartnerFedCalf?.call();
    } else {
      _lastFedMs ??= fedMs;
    }

    // Detect new incoming courier note from partner
    final note = updated.lastNote;
    if (note != null && note.id != _lastSeenNoteId) {
      _lastSeenNoteId = note.id;
      if (prevRoom != null && note.senderId != s.userId) {
        onPartnerNoteArrived?.call(note);
      }
    }

    // Propagate remote partner's active "Тыгыдык" level
    final remoteEnergy = updated.currentRemoteTygidyk(DateTime.now());
    if (remoteEnergy > 8.0) {
      onRemoteTygidykUpdated?.call(remoteEnergy);
    }

    _evaluateOnlineState();
    _syncWidgetNow();
    notifyListeners();
  }

  void _evaluateOnlineState() {
    final both = areBothOnline;
    if (both != _wasBothOnline) {
      _wasBothOnline = both;
      onBothOnlineChanged?.call(both);
    }
  }

  void _handleFcmTokenUpdated(String token) {
    final current = session;
    if (current == null) return;
    _repo
        .updatePresence(
          code: current.roomCode,
          userId: current.userId,
          userName: current.userName,
          isOnline: true,
          fcmToken: token,
        )
        .catchError((_) {});
  }

  void _detachRoom() {
    _roomSub?.cancel();
    _roomSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  @override
  void dispose() {
    _detachRoom();
    _pushService.dispose();
    super.dispose();
  }
}

extension on PetRoom {
  int get lastFedAtMsSafe => lastFedAt.millisecondsSinceEpoch;
}
