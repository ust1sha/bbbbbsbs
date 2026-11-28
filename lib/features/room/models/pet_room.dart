import 'couple_note.dart';
import 'room_member.dart';
import 'streak_logic.dart';

/// Shared state of a couple's virtual calf room synchronized via Firestore.
class PetRoom {
  const PetRoom({
    required this.code,
    required this.satiety,
    required this.lastFedAt,
    required this.tygidyk,
    required this.lastTygidykAt,
    required this.streakCount,
    this.lastStreakDate,
    required this.members,
    this.lastNote,
    required this.createdAt,
  });

  final String code;
  final double satiety; // 0..100 stored at lastFedAt
  final DateTime lastFedAt;
  final double tygidyk; // 0..100 stored at lastTygidykAt
  final DateTime lastTygidykAt;
  final int streakCount;
  final String? lastStreakDate;
  final Map<String, RoomMember> members;
  final CoupleNote? lastNote;
  final DateTime createdAt;

  /// Satiety gently decreases by ~4.5 points per hour (~22h full -> empty).
  double currentSatiety(DateTime now) {
    final hours =
        now.difference(lastFedAt).inMinutes.clamp(0, 60 * 72) / 60.0;
    return (satiety - hours * 4.5).clamp(0.0, 100.0);
  }

  /// Partner-driven "Тыгыдык" fades gently if nobody shook/ran recently.
  double currentRemoteTygidyk(DateTime now) {
    final seconds =
        now.difference(lastTygidykAt).inSeconds.clamp(0, 3600).toDouble();
    return (tygidyk - seconds * 0.6).clamp(0.0, 100.0);
  }

  RoomMember? partnerOf(String myId) {
    for (final entry in members.entries) {
      if (entry.key != myId) return entry.value;
    }
    return null;
  }

  bool isPartnerOnline(String myId, DateTime now) {
    return partnerOf(myId)?.isActiveOnline(now) ?? false;
  }

  bool areBothOnline(String myId, DateTime now) {
    final me = members[myId];
    final partner = partnerOf(myId);
    if (me == null || partner == null) return false;
    return me.isActiveOnline(now) && partner.isActiveOnline(now);
  }

  int effectiveStreak(DateTime now) {
    if (lastStreakDate == null) return 0;
    final today = formatDateKey(now);
    final yesterday = formatDateKey(now.subtract(const Duration(days: 1)));
    if (lastStreakDate == today || lastStreakDate == yesterday) {
      return streakCount;
    }
    return 0;
  }

  int caredTodayCount(DateTime now) {
    final today = formatDateKey(now);
    return members.values.where((m) => m.lastCareDate == today).length;
  }

  PetRoom copyWith({
    double? satiety,
    DateTime? lastFedAt,
    double? tygidyk,
    DateTime? lastTygidykAt,
    int? streakCount,
    String? lastStreakDate,
    bool clearLastStreakDate = false,
    Map<String, RoomMember>? members,
    CoupleNote? lastNote,
    bool clearLastNote = false,
  }) {
    return PetRoom(
      code: code,
      satiety: satiety ?? this.satiety,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      tygidyk: tygidyk ?? this.tygidyk,
      lastTygidykAt: lastTygidykAt ?? this.lastTygidykAt,
      streakCount: streakCount ?? this.streakCount,
      lastStreakDate:
          clearLastStreakDate ? null : (lastStreakDate ?? this.lastStreakDate),
      members: members ?? this.members,
      lastNote: clearLastNote ? null : (lastNote ?? this.lastNote),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'satiety': satiety,
      'lastFedAtMs': lastFedAt.millisecondsSinceEpoch,
      'tygidyk': tygidyk,
      'lastTygidykAtMs': lastTygidykAt.millisecondsSinceEpoch,
      'streakCount': streakCount,
      if (lastStreakDate != null) 'lastStreakDate': lastStreakDate,
      'members': {
        for (final entry in members.entries) entry.key: entry.value.toMap(),
      },
      if (lastNote != null) 'lastNote': lastNote!.toMap(),
      'createdAtMs': createdAt.millisecondsSinceEpoch,
    };
  }

  factory PetRoom.fromMap(Map<String, dynamic> map) {
    final rawMembers = map['members'];
    final membersMap = <String, RoomMember>{};
    if (rawMembers is Map) {
      for (final entry in rawMembers.entries) {
        final key = entry.key.toString();
        if (entry.value is Map) {
          membersMap[key] = RoomMember.fromMap(
            key,
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final rawNote = map['lastNote'];
    CoupleNote? note;
    if (rawNote is Map) {
      note = CoupleNote.fromMap(Map<String, dynamic>.from(rawNote));
    }

    DateTime parseMs(dynamic val) => val is num
        ? DateTime.fromMillisecondsSinceEpoch(val.toInt())
        : DateTime.now();

    return PetRoom(
      code: (map['code'] ?? '').toString(),
      satiety: (map['satiety'] is num ? (map['satiety'] as num).toDouble() : 80.0)
          .clamp(0.0, 100.0),
      lastFedAt: parseMs(map['lastFedAtMs']),
      tygidyk: (map['tygidyk'] is num ? (map['tygidyk'] as num).toDouble() : 0.0)
          .clamp(0.0, 100.0),
      lastTygidykAt: parseMs(map['lastTygidykAtMs']),
      streakCount:
          map['streakCount'] is num ? (map['streakCount'] as num).toInt() : 0,
      lastStreakDate: map['lastStreakDate'] as String?,
      members: membersMap,
      lastNote: note,
      createdAt: parseMs(map['createdAtMs']),
    );
  }
}
