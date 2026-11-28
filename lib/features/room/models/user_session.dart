/// Locally persisted partner identity and active room code.
class UserSession {
  const UserSession({
    required this.userId,
    required this.userName,
    required this.roomCode,
  });

  final String userId;
  final String userName;
  final String roomCode;
}
