/// A partner participating in a shared calf room.
class RoomMember {
  const RoomMember({
    required this.id,
    required this.name,
    required this.isOnline,
    required this.lastSeenAt,
    this.lastCareDate,
    this.fcmToken,
  });

  final String id;
  final String name;
  final bool isOnline;
  final DateTime lastSeenAt;
  final String? lastCareDate;
  final String? fcmToken;

  /// Considers a partner online if they marked online and pinged within 45s.
  bool isActiveOnline(DateTime now) {
    if (!isOnline) return false;
    return now.difference(lastSeenAt).inSeconds.abs() <= 45;
  }

  RoomMember copyWith({
    String? name,
    bool? isOnline,
    DateTime? lastSeenAt,
    String? lastCareDate,
    String? fcmToken,
  }) {
    return RoomMember(
      id: id,
      name: name ?? this.name,
      isOnline: isOnline ?? this.isOnline,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      lastCareDate: lastCareDate ?? this.lastCareDate,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'isOnline': isOnline,
      'lastSeenAtMs': lastSeenAt.millisecondsSinceEpoch,
      if (lastCareDate != null) 'lastCareDate': lastCareDate,
      if (fcmToken != null && fcmToken!.isNotEmpty) 'fcmToken': fcmToken,
    };
  }

  factory RoomMember.fromMap(String id, Map<String, dynamic> map) {
    final rawMs = map['lastSeenAtMs'];
    final lastSeen = rawMs is num
        ? DateTime.fromMillisecondsSinceEpoch(rawMs.toInt())
        : DateTime.fromMillisecondsSinceEpoch(0);
    return RoomMember(
      id: id,
      name: (map['name'] ?? 'Партнёр').toString(),
      isOnline: map['isOnline'] == true,
      lastSeenAt: lastSeen,
      lastCareDate: map['lastCareDate'] as String?,
      fcmToken: map['fcmToken'] as String?,
    );
  }
}
