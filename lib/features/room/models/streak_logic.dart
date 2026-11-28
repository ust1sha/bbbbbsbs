import 'pet_room.dart';
import 'room_member.dart';

/// Formats a local calendar date as `YYYY-MM-DD` for daily streak comparisons.
String formatDateKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class StreakComputation {
  const StreakComputation({
    required this.streakCount,
    required this.lastStreakDate,
    required this.updatedMembers,
  });

  final int streakCount;
  final String? lastStreakDate;
  final Map<String, RoomMember> updatedMembers;
}

/// Computes the next room streak state when [actorId] performs a care action
/// (feeding, playing/shaking, or sending a courier note) on [now].
///
/// The streak increments once per calendar day when at least two partners are
/// in the room and every member has cared for the calf today.
StreakComputation computeCareStreakUpdate({
  required PetRoom room,
  required String actorId,
  required DateTime now,
}) {
  final today = formatDateKey(now);
  final yesterday = formatDateKey(now.subtract(const Duration(days: 1)));

  final updatedMembers = Map<String, RoomMember>.from(room.members);
  final actor = updatedMembers[actorId];
  if (actor != null) {
    updatedMembers[actorId] = actor.copyWith(
      lastCareDate: today,
      isOnline: true,
      lastSeenAt: now,
    );
  }

  var nextStreak = room.streakCount;
  var nextStreakDate = room.lastStreakDate;

  // Reset expired streaks when a calendar day was skipped.
  if (nextStreakDate != null &&
      nextStreakDate != today &&
      nextStreakDate != yesterday) {
    nextStreak = 0;
  }

  final hasPartner = updatedMembers.length >= 2;
  final allCaredToday = hasPartner &&
      updatedMembers.values.every((member) => member.lastCareDate == today);

  if (allCaredToday && nextStreakDate != today) {
    nextStreak = (nextStreakDate == yesterday) ? nextStreak + 1 : 1;
    nextStreakDate = today;
  }

  return StreakComputation(
    streakCount: nextStreak,
    lastStreakDate: nextStreakDate,
    updatedMembers: updatedMembers,
  );
}
