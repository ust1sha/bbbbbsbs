import 'package:barashik/features/pet/controllers/calf_controller.dart';
import 'package:barashik/features/pet/models/calf_physics_state.dart';
import 'package:barashik/features/room/controllers/room_controller.dart';
import 'package:barashik/features/room/models/couple_note.dart';
import 'package:barashik/features/room/models/pet_room.dart';
import 'package:barashik/features/room/models/room_member.dart';
import 'package:barashik/features/room/models/streak_logic.dart';
import 'package:barashik/features/room/repositories/local_room_repository.dart';
import 'package:barashik/features/room/repositories/room_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Streak and Satiety model logic', () {
    test('satiety decays gently over hours and stays clamped', () {
      final fedAt = DateTime(2026, 11, 28, 10, 0);
      final room = PetRoom(
        code: '123456',
        satiety: 90,
        lastFedAt: fedAt,
        tygidyk: 0,
        lastTygidykAt: fedAt,
        streakCount: 0,
        members: const {},
        createdAt: fedAt,
      );

      expect(room.currentSatiety(fedAt), 90);
      expect(
        room.currentSatiety(fedAt.add(const Duration(hours: 2))),
        closeTo(81.0, 0.01),
      );
      expect(
        room.currentSatiety(fedAt.add(const Duration(hours: 48))),
        0.0,
      );
    });

    test('streak increments only once both partners care on consecutive days', () {
      final day1 = DateTime(2026, 11, 28, 12, 0);
      final day2 = DateTime(2026, 11, 29, 13, 0);
      final day4 = DateTime(2026, 12, 1, 10, 0);

      var room = PetRoom(
        code: '654321',
        satiety: 80,
        lastFedAt: day1,
        tygidyk: 0,
        lastTygidykAt: day1,
        streakCount: 0,
        members: {
          'u1': RoomMember(
            id: 'u1',
            name: 'Саша',
            isOnline: true,
            lastSeenAt: day1,
          ),
          'u2': RoomMember(
            id: 'u2',
            name: 'Маша',
            isOnline: true,
            lastSeenAt: day1,
          ),
        },
        createdAt: day1,
      );

      // Day 1: only u1 cares -> streak stays 0
      final s1 = computeCareStreakUpdate(room: room, actorId: 'u1', now: day1);
      expect(s1.streakCount, 0);
      room = room.copyWith(
        streakCount: s1.streakCount,
        lastStreakDate: s1.lastStreakDate,
        members: s1.updatedMembers,
      );

      // Day 1: u2 also cares -> streak becomes 1
      final s2 = computeCareStreakUpdate(room: room, actorId: 'u2', now: day1);
      expect(s2.streakCount, 1);
      expect(s2.lastStreakDate, '2026-11-28');
      room = room.copyWith(
        streakCount: s2.streakCount,
        lastStreakDate: s2.lastStreakDate,
        members: s2.updatedMembers,
      );

      // Day 1: u1 feeds again -> still 1 (no double increment)
      final s3 = computeCareStreakUpdate(room: room, actorId: 'u1', now: day1);
      expect(s3.streakCount, 1);

      // Day 2: u1 then u2 care -> streak becomes 2
      final s4 = computeCareStreakUpdate(room: room, actorId: 'u1', now: day2);
      room = room.copyWith(
        streakCount: s4.streakCount,
        lastStreakDate: s4.lastStreakDate,
        members: s4.updatedMembers,
      );
      final s5 = computeCareStreakUpdate(room: room, actorId: 'u2', now: day2);
      expect(s5.streakCount, 2);
      expect(s5.lastStreakDate, '2026-11-29');
      room = room.copyWith(
        streakCount: s5.streakCount,
        lastStreakDate: s5.lastStreakDate,
        members: s5.updatedMembers,
      );

      // Skipped Day 3 -> Day 4 resets expired streak and restarts at 1 once both care
      final s6 = computeCareStreakUpdate(room: room, actorId: 'u1', now: day4);
      expect(s6.streakCount, 0);
      room = room.copyWith(
        streakCount: s6.streakCount,
        lastStreakDate: s6.lastStreakDate,
        members: s6.updatedMembers,
      );
      final s7 = computeCareStreakUpdate(room: room, actorId: 'u2', now: day4);
      expect(s7.streakCount, 1);
      expect(s7.lastStreakDate, '2026-12-01');
    });
  });

  group('LocalRoomRepository and RoomController', () {
    test('create, join (max 2 partners), feed, note, and both-online hearts', () async {
      final repo = LocalRoomRepository();
      addTearDown(repo.dispose);

      final room = await repo.createRoom(userId: 'u1', userName: 'Саша');
      expect(room.code.length, 6);
      expect(int.tryParse(room.code), isNotNull);

      final joined = await repo.joinRoom(
        code: room.code,
        userId: 'u2',
        userName: 'Маша',
      );
      expect(joined.members.length, 2);
      expect(joined.areBothOnline('u1', DateTime.now()), isTrue);

      // 3rd partner cannot join an already full couple room
      await expectLater(
        () => repo.joinRoom(code: room.code, userId: 'u3', userName: 'Гость'),
        throwsA(isA<RoomException>()),
      );

      // Feed & note
      await repo.feedCalf(code: room.code, userId: 'u1');
      await repo.sendNote(
        code: room.code,
        note: CoupleNote(
          id: 'n1',
          senderId: 'u2',
          senderName: 'Маша',
          text: 'Скучаю 🩷',
          sentAt: DateTime.now(),
        ),
      );

      final latest = await repo.watchRoom(room.code).first;
      expect(latest, isNotNull);
      expect(latest!.satiety, 100.0);
      expect(latest.streakCount, 1);
      expect(latest.lastNote?.text, 'Скучаю 🩷');

      // Calf emits hearts when both partners are online simultaneously
      final calfController = CalfController();
      addTearDown(calfController.dispose);
      calfController.setPartnerNearby(true);
      expect(
        calfController.calf.particles.where((p) => p.type == ParticleType.heart),
        isNotEmpty,
      );

      final rc = RoomController(repository: repo);
      addTearDown(rc.dispose);
      final ok = await rc.createRoom('Саша');
      expect(ok, isTrue);
      expect(rc.hasSession, isTrue);
      expect(rc.session?.roomCode.length, 6);
    });
  });
}
