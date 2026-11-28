import 'package:barashik/features/room/models/couple_note.dart';
import 'package:barashik/features/room/models/pet_room.dart';
import 'package:barashik/features/room/models/room_member.dart';
import 'package:barashik/features/widget/services/calf_home_widget_service.dart';
import 'package:barashik/features/widget/widgets/calf_widget_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('CalfHomeWidgetService display state', () {
    test('reflects both-online happy mood and partner note', () {
      final now = DateTime(2026, 11, 28, 16, 0);
      final room = PetRoom(
        code: '123456',
        satiety: 85,
        lastFedAt: now,
        tygidyk: 10,
        lastTygidykAt: now,
        streakCount: 4,
        lastStreakDate: '2026-11-28',
        members: {
          'u1': RoomMember(
            id: 'u1',
            name: 'Саша',
            isOnline: true,
            lastSeenAt: now,
          ),
          'u2': RoomMember(
            id: 'u2',
            name: 'Маша',
            isOnline: true,
            lastSeenAt: now,
          ),
        },
        lastNote: CoupleNote(
          id: 'n1',
          senderId: 'u2',
          senderName: 'Маша',
          text: 'Скучаю 🩷',
          sentAt: now,
        ),
        createdAt: now,
      );

      final state = CalfHomeWidgetService.computeDisplayState(
        room: room,
        myUserId: 'u1',
        now: now,
      );

      expect(state.mood, 'Вы оба рядом 🩷');
      expect(state.noteText, 'Скучаю 🩷');
      expect(state.noteSender, 'Маша пишет:');
      expect(state.satietyText, '🥛 85%');
      expect(state.streakText, '🔥 4 дн.');
      expect(state.isHappy, isTrue);
      expect(state.showHearts, isTrue);
    });

    test('reflects hungry mood when satiety drops below 30%', () {
      final now = DateTime(2026, 11, 28, 16, 0);
      final room = PetRoom(
        code: '123456',
        satiety: 20,
        lastFedAt: now,
        tygidyk: 0,
        lastTygidykAt: now,
        streakCount: 1,
        lastStreakDate: '2026-11-28',
        members: {
          'u1': RoomMember(
            id: 'u1',
            name: 'Саша',
            isOnline: true,
            lastSeenAt: now,
          ),
        },
        createdAt: now,
      );

      final state = CalfHomeWidgetService.computeDisplayState(
        room: room,
        myUserId: 'u1',
        now: now,
      );

      expect(state.mood, 'Проголодался 🥺');
      expect(state.isHappy, isFalse);
      expect(state.showHearts, isFalse);
      expect(state.noteSender, 'Телёнок-курьер');
    });
  });

  testWidgets('CalfWidgetSnapshot renders standalone without Theme/MediaQuery', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: CalfWidgetSnapshot(isHappy: true, showHearts: true),
        ),
      ),
    );
    expect(find.byType(CalfWidgetSnapshot), findsOneWidget);
  });
}
