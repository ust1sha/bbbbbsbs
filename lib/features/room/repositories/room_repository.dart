import '../models/couple_note.dart';
import '../models/pet_room.dart';

class RoomException implements Exception {
  const RoomException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Synchronization contract for couple calf rooms (Firestore or local fallback).
abstract class RoomRepository {
  Future<PetRoom> createRoom({
    required String userId,
    required String userName,
    String? fcmToken,
  });

  Future<PetRoom> joinRoom({
    required String code,
    required String userId,
    required String userName,
    String? fcmToken,
  });

  Stream<PetRoom?> watchRoom(String code);

  Future<void> updatePresence({
    required String code,
    required String userId,
    required String userName,
    required bool isOnline,
    String? fcmToken,
  });

  Future<void> feedCalf({
    required String code,
    required String userId,
  });

  Future<void> syncTygidyk({
    required String code,
    required String userId,
    required double tygidyk,
  });

  Future<void> sendNote({
    required String code,
    required CoupleNote note,
  });

  Future<void> clearNote({required String code});
}
