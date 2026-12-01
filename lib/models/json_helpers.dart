/// Shared defensive JSON parsing helpers for backend DTOs and models.
abstract final class JsonHelpers {
  static String parseString(Object? value, {String fallback = ''}) {
    if (value == null) return fallback;
    return value.toString();
  }

  static String? parseNullableString(Object? value) {
    if (value == null) return null;
    return value.toString();
  }

  static double parseDouble(Object? value, {double fallback = 0.0}) {
    return parseNullableDouble(value) ?? fallback;
  }

  static double? parseNullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int parseInt(Object? value, {int fallback = 0}) {
    return parseNullableInt(value) ?? fallback;
  }

  static int? parseNullableInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final trimmed = value.toString().trim();
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
  }

  static bool parseBool(Object? value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value.toString().trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
    return fallback;
  }

  static DateTime? parseDateTime(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static List<String> parseStringList(Object? value) {
    if (value is! Iterable) return const [];
    return value
        .where((item) => item != null)
        .map((item) => item.toString())
        .toList(growable: false);
  }

  static Map<String, bool> parseBoolMap(Object? value) {
    if (value is! Map) return const {};
    final result = <String, bool>{};
    for (final entry in value.entries) {
      if (entry.key == null) continue;
      result[entry.key.toString()] = parseBool(entry.value);
    }
    return Map<String, bool>.unmodifiable(result);
  }

  static Map<String, dynamic> parseDynamicMap(Object? value) {
    if (value is! Map) return const {};
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key == null) continue;
      result[entry.key.toString()] = entry.value;
    }
    return Map<String, dynamic>.unmodifiable(result);
  }
}
