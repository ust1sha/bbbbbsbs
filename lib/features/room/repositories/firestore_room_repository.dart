import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/couple_note.dart';
import '../models/pet_room.dart';
import '../models/room_member.dart';
import '../models/streak_logic.dart';
import 'room_repository.dart';

/// Real-time Cloud Firestore implementation for couple calf rooms.
class FirestoreRoomRepository implements RoomRepository {
  FirestoreRoomRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final math.Random _rng = math.Random.secure();

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('rooms');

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

    for (var attempt = 0; attempt < 8; attempt++) {
      final code = (100000 + _rng.nextInt(900000)).toString();
      final docRef = _rooms.doc(code);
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

      final created = await _firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (snap.exists) return false;
        tx.set(docRef, room.toMap());
        return true;
      });

      if (created) return room;
    }

    throw const RoomException('Не удалось создать комнату, попробуй ещё раз');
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

    final docRef = _rooms.doc(cleanCode);
    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) {
        throw const RoomException('Комната с таким кодом не найдена');
      }

      final room = PetRoom.fromMap(snap.data()!);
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
      tx.update(docRef, {'members': nextRoom.toMap()['members']});
      return nextRoom;
    });
  }

  @override
  Stream<PetRoom?> watchRoom(String code) {
    return _rooms.doc(code).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return PetRoom.fromMap(snap.data()!);
    });
  }

  @override
  Future<void> updatePresence({
    required String code,
    required String userId,
    required String userName,
    required bool isOnline,
    String? fcmToken,
  }) async {
    final now = DateTime.now();
    final updates = <String, dynamic>{
      'members.$userId.id': userId,
      'members.$userId.name': userName,
      'members.$userId.isOnline': isOnline,
      'members.$userId.lastSeenAtMs': now.millisecondsSinceEpoch,
    };
    if (fcmToken != null && fcmToken.isNotEmpty) {
      updates['members.$userId.fcmToken'] = fcmToken;
    }
    await _rooms.doc(code).update(updates);
  }

  @override
  Future<void> feedCalf({
    required String code,
    required String userId,
  }) async {
    final docRef = _rooms.doc(code);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = PetRoom.fromMap(snap.data()!);
      final now = DateTime.now();

      final nextSatiety = (room.currentSatiety(now) + 25.0).clamp(0.0, 100.0);
      final streak = computeCareStreakUpdate(
        room: room,
        actorId: userId,
        now: now,
      );

      tx.update(docRef, {
        'satiety': nextSatiety,
        'lastFedAtMs': now.millisecondsSinceEpoch,
        'streakCount': streak.streakCount,
        'lastStreakDate': streak.lastStreakDate,
        'members': {
          for (final e in streak.updatedMembers.entries) e.key: e.value.toMap(),
        },
      });
    });
  }

  @override
  Future<void> syncTygidyk({
    required String code,
    required String userId,
    required double tygidyk,
  }) async {
    final docRef = _rooms.doc(code);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = PetRoom.fromMap(snap.data()!);
      final now = DateTime.now();

      final clamped = tygidyk.clamp(0.0, 100.0);
      final payload = <String, dynamic>{
        'tygidyk': clamped,
        'lastTygidykAtMs': now.millisecondsSinceEpoch,
      };

      // Count active play ("Тыгыдык >= 20%") as daily care for streak.
      if (clamped >= 20.0) {
        final streak = computeCareStreakUpdate(
          room: room,
          actorId: userId,
          now: now,
        );
        payload['streakCount'] = streak.streakCount;
        payload['lastStreakDate'] = streak.lastStreakDate;
        payload['members'] = {
          for (final e in streak.updatedMembers.entries) e.key: e.value.toMap(),
        };
      }

      tx.update(docRef, payload);
    });
  }

  @override
  Future<void> sendNote({
    required String code,
    required CoupleNote note,
  }) async {
    final docRef = _rooms.doc(code);
    final recipientTokens = <String>[];

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) return;
      final room = PetRoom.fromMap(snap.data()!);
      final now = DateTime.now();

      recipientTokens.clear();
      for (final member in room.members.values) {
        if (member.id != note.senderId &&
            member.fcmToken != null &&
            member.fcmToken!.isNotEmpty) {
          recipientTokens.add(member.fcmToken!);
        }
      }

      final streak = computeCareStreakUpdate(
        room: room,
        actorId: note.senderId,
        now: now,
      );

      tx.update(docRef, {
        'lastNote': note.toMap(),
        'streakCount': streak.streakCount,
        'lastStreakDate': streak.lastStreakDate,
        'members': {
          for (final e in streak.updatedMembers.entries) e.key: e.value.toMap(),
        },
      });
    });

    // Write event doc to trigger Cloud Function FCM push to partner device(s).
    await docRef.collection('notes').doc(note.id).set({
      ...note.toMap(),
      'roomCode': code,
      'recipientTokens': recipientTokens,
    });
  }

  @override
  Future<void> clearNote({required String code}) async {
    await _rooms.doc(code).update({'lastNote': FieldValue.delete()});
  }
}
