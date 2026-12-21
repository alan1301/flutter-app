import 'dart:convert';

import 'package:hotel_mobile_app/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence wrapper using [SharedPreferences] for non-sensitive session caches.
class PrefsService {
  PrefsService({SharedPreferences? prefs})
      : _prefsFuture = prefs != null ? Future.value(prefs) : null;

  static const String cachedUserKey = 'cached_user';
  static const String activeStaffIdKey = 'active_staff_id';
  static const String readNotificationIdsKey = 'read_notification_ids';
  static const String languageCodeKey = 'app_language_code';
  static const int maxReadNotificationIds = 200;

  Future<SharedPreferences>? _prefsFuture;

  Future<SharedPreferences> _getPrefs() {
    return _prefsFuture ??= SharedPreferences.getInstance();
  }

  Future<void> saveCachedUser(UserModel user) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(user.toJson());
    await prefs.setString(cachedUserKey, encoded);
  }

  Future<UserModel?> readCachedUser() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(cachedUserKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserModel.fromJson(decoded);
      }
      if (decoded is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(decoded));
      }
      await prefs.remove(cachedUserKey);
      return null;
    } catch (_) {
      await prefs.remove(cachedUserKey);
      return null;
    }
  }

  Future<void> clearCachedUser() async {
    final prefs = await _getPrefs();
    await prefs.remove(cachedUserKey);
  }

  Future<void> saveActiveStaffId(String? staffId) async {
    final prefs = await _getPrefs();
    if (staffId == null || staffId.trim().isEmpty) {
      await prefs.remove(activeStaffIdKey);
    } else {
      await prefs.setString(activeStaffIdKey, staffId.trim());
    }
  }

  Future<String?> readActiveStaffId() async {
    final prefs = await _getPrefs();
    final id = prefs.getString(activeStaffIdKey);
    if (id == null || id.trim().isEmpty) return null;
    return id;
  }

  Future<void> clearActiveStaffId() async {
    final prefs = await _getPrefs();
    await prefs.remove(activeStaffIdKey);
  }

  Future<void> saveReadNotificationIds(List<String> ids) async {
    final prefs = await _getPrefs();
    final deduped = <String>[];
    final seen = <String>{};
    for (final id in ids) {
      final cleaned = id.trim();
      if (cleaned.isEmpty || seen.contains(cleaned)) continue;
      seen.add(cleaned);
      deduped.add(cleaned);
    }
    final capped = deduped.length > maxReadNotificationIds
        ? deduped.sublist(deduped.length - maxReadNotificationIds)
        : deduped;
    await prefs.setStringList(readNotificationIdsKey, capped);
  }

  Future<List<String>> readReadNotificationIds() async {
    final prefs = await _getPrefs();
    final stored = prefs.getStringList(readNotificationIdsKey);
    if (stored == null) return const [];
    return List<String>.unmodifiable(stored);
  }

  Future<void> markNotificationRead(String notificationId) async {
    final cleaned = notificationId.trim();
    if (cleaned.isEmpty) return;
    final current = (await readReadNotificationIds()).toList()
      ..remove(cleaned)
      ..add(cleaned);
    await saveReadNotificationIds(current);
  }

  Future<void> clearReadNotificationIds() async {
    final prefs = await _getPrefs();
    await prefs.remove(readNotificationIdsKey);
  }

  Future<void> saveLanguageCode(String code) async {
    final prefs = await _getPrefs();
    final normalized = code.trim().toLowerCase() == 'en' ? 'en' : 'vi';
    await prefs.setString(languageCodeKey, normalized);
  }

  Future<String?> readLanguageCode() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(languageCodeKey);
    if (raw == null || raw.trim().isEmpty) return null;
    return raw.trim().toLowerCase();
  }

  Future<void> clearSessionData() async {
    await clearCachedUser();
    await clearActiveStaffId();
  }
}
