/// A short courier note or quick status sent by one partner via the calf.
class CoupleNote {
  const CoupleNote({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'sentAtMs': sentAt.millisecondsSinceEpoch,
    };
  }

  factory CoupleNote.fromMap(Map<String, dynamic> map) {
    return CoupleNote(
      id: (map['id'] ?? '').toString(),
      senderId: (map['senderId'] ?? '').toString(),
      senderName: (map['senderName'] ?? 'Партнёр').toString(),
      text: (map['text'] ?? '').toString(),
      sentAt: _parseTimestamp(map['sentAtMs']),
    );
  }
}

DateTime _parseTimestamp(dynamic raw) {
  if (raw is int) {
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }
  if (raw is num) {
    return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
  }
  return DateTime.now();
}
