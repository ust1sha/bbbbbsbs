import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/couple_note.dart';
import '../models/pet_room.dart';
import '../models/room_member.dart';
import '../models/streak_logic.dart';
import 'room_repository.dart';

/// Local offline fallback repository used when Firebase config isn't attached yet
/// or in unit/widget tests.
class LocalRoomRepository implements RoomRepository {
  static const _storagePrefix = 'barashik_local_room_';

  final Map<String, PetRoom> _cache = {};
  final Map<String, StreamController<PetRoom?>> _controllers = {};
  final math.Random _rng = math.Random();

  StreamController<PetRoom?> _controllerFor(String code) {
    return _controllers.putIfAbsent(
      code,
      () => StreamController<PetRoom?>.broadcast(),
    );
  }

  Future<PetRoom?> _loadRoom(String code) async {
    if (_cache.containsKey(code)) return _cache[code];
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_storagePrefix$code');
    if (raw == null) return null;
    final room = PetRoom.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    _cache[code] = room;
    return room;
  }

  Future<void> _saveRoom(PetRoom room) async {
    _cache[room.code] = room;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_storagePrefix${room.code}', jsonEncode(room.toMap()));
    _controllerFor(room.code).add(room);
  }

  @override
  Future<PetRoom> createRoom({
    required String userId,
    required String userName,
    String? fcmToken,
  }) async {
    final cleanName = userName.trim();
    if (cleanName.isEmpty) {
      throw const RoomException('Введи своё имя');
    }

    final code = (100000 + _rng.nextInt(900000)).toString();
    final now = DateTime.now();
    final room = PetRoom(
      code: code,
      satiety: 80.0,
      lastFedAt: now,
      tygidyk: 0.0,
      lastTygidykAt: now,
      streakCount: 0,
      members: {
        userId: RoomMember(
          id: userId,
          name: cleanName,
          isOnline: true,
          lastSeenAt: now,
          fcmToken: fcmToken,
        ),
      },
      createdAt: now,
    );
    await _saveRoom(room);
    return room;
  }

  @override
  Future<PetRoom> joinRoom({
    required String code,
    required String userId,
    required String userName,
    String? fcmToken,
  }) async {
    final cleanCode = code.trim();
    final cleanName = userName.trim();
    if (cleanName.isEmpty) {
      throw const RoomException('Введи своё имя');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(cleanCode)) {
      throw const RoomException('Код комнаты должен состоять из 6 цифр');
    }

    final room = await _loadRoom(cleanCode);
    if (room == null) {
      throw const RoomException(
        'Комната не найдена локально. Подключите Firebase для синка между телефонами.',
      );
    }

    final existingMember = room.members[userId];
    if (existingMember == null && room.members.length >= 2) {
      throw const RoomException('В этой комнате уже два партнёра');
    }

    final now = DateTime.now();
    final updatedMembers = Map<String, RoomMember>.from(room.members);
    updatedMembers[userId] = RoomMember(
      id: userId,
      name: cleanName,
      isOnline: true,
      lastSeenAt: now,
      lastCareDate: existingMember?.lastCareDate,
      fcmToken: fcmToken ?? existingMember?.fcmToken,
    );

    final nextRoom = room.copyWith(members: updatedMembers);
    await _saveRoom(nextRoom);
    return nextRoom;
  }

  @override
  Stream<PetRoom?> watchRoom(String code) async* {
    yield await _loadRoom(code);
    yield* _controllerFor(code).stream;
  }

  @override
  Future<void> updatePresence({
    required String code,
    required String userId,
    required String userName,
    required bool isOnline,
    String? fcmToken,
  }) async {
    final room = await _loadRoom(code);
    if (room == null) return;
    final now = DateTime.now();
    final updatedMembers = Map<String, RoomMember>.from(room.members);
    final prev = updatedMembers[userId];
    updatedMembers[userId] = RoomMember(
      id: userId,
      name: userName,
      isOnline: isOnline,
      lastSeenAt: now,
      lastCareDate: prev?.lastCareDate,
      fcmToken: fcmToken ?? prev?.fcmToken,
    );
    await _saveRoom(room.copyWith(members: updatedMembers));
  }

  @override
  Future<void> feedCalf({
    required String code,
    required String userId,
  }) async {
    final room = await _loadRoom(code);
    if (room == null) return;
    final now = DateTime.now();
    final nextSatiety = (room.currentSatiety(now) + 25.0).clamp(0.0, 100.0);
    final streak = computeCareStreakUpdate(
      room: room,
      actorId: userId,
      now: now,
    );
    await _saveRoom(
      room.copyWith(
        satiety: nextSatiety,
        lastFedAt: now,
        streakCount: streak.streakCount,
        lastStreakDate: streak.lastStreakDate,
        members: streak.updatedMembers,
      ),
    );
  }

  @override
  Future<void> syncTygidyk({
    required String code,
    required String userId,
    required double tygidyk,
  }) async {
    final room = await _loadRoom(code);
    if (room == null) return;
    final now = DateTime.now();
    final clamped = tygidyk.clamp(0.0, 100.0);

    var next = room.copyWith(tygidyk: clamped, lastTygidykAt: now);
    if (clamped >= 20.0) {
      final streak = computeCareStreakUpdate(
        room: next,
        actorId: userId,
        now: now,
      );
      next = next.copyWith(
        streakCount: streak.streakCount,
        lastStreakDate: streak.lastStreakDate,
        members: streak.updatedMembers,
      );
    }
    await _saveRoom(next);
  }

  @override
  Future<void> sendNote({
    required String code,
    required CoupleNote note,
  }) async {
    final room = await _loadRoom(code);
    if (room == null) return;
    final now = DateTime.now();
    final streak = computeCareStreakUpdate(
      room: room,
      actorId: note.senderId,
      now: now,
    );
    await _saveRoom(
      room.copyWith(
        lastNote: note,
        streakCount: streak.streakCount,
        lastStreakDate: streak.lastStreakDate,
        members: streak.updatedMembers,
      ),
    );
  }

  @override
  Future<void> clearNote({required String code}) async {
    final room = await _loadRoom(code);
    if (room == null) return;
    await _saveRoom(room.copyWith(clearLastNote: true));
  }

  void dispose() {
    for (final c in _controllers.values) {
      c.close();
    }
    _controllers.clear();
  }
}
