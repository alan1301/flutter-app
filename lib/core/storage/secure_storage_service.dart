import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted storage wrapper for JWT access tokens.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String jwtTokenKey = 'grand_hotel_jwt_token';

  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await deleteToken();
      return;
    }
    await _storage.write(key: jwtTokenKey, value: trimmed);
  }

  Future<String?> readToken() async {
    final token = await _storage.read(key: jwtTokenKey);
    if (token == null || token.trim().isEmpty) {
      return null;
    }
    return token;
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: jwtTokenKey);
  }

  Future<bool> hasToken() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
