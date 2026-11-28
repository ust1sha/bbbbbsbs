import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_session.dart';

/// Persists partner identity and current room locally via SharedPreferences.
class SessionStorage {
  static const _keyUserId = 'barashik_user_id';
  static const _keyUserName = 'barashik_user_name';
  static const _keyRoomCode = 'barashik_room_code';

  Future<String> getOrCreateUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_keyUserId);
    if (existing != null && existing.isNotEmpty) return existing;

    final generated = _generateId();
    await prefs.setString(_keyUserId, generated);
    return generated;
  }

  Future<UserSession?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_keyUserId);
    final userName = prefs.getString(_keyUserName);
    final roomCode = prefs.getString(_keyRoomCode);
    if (userId == null ||
        userId.isEmpty ||
        userName == null ||
        userName.trim().isEmpty ||
        roomCode == null ||
        roomCode.length != 6) {
      return null;
    }
    return UserSession(
      userId: userId,
      userName: userName.trim(),
      roomCode: roomCode,
    );
  }

  Future<String?> loadSavedName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserName);
  }

  Future<void> saveSession(UserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, session.userId);
    await prefs.setString(_keyUserName, session.userName.trim());
    await prefs.setString(_keyRoomCode, session.roomCode);
  }

  Future<void> clearRoom() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRoomCode);
  }

  String _generateId() {
    final rng = math.Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(16, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
