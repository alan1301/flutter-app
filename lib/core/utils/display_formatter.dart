/// Formatting helpers that prevent raw backend database IDs from leaking into the UI.
abstract final class DisplayFormatter {
  static final RegExp _mongoObjectIdRegex = RegExp(r'^[a-fA-F0-9]{24}$');

  /// Returns `true` when [value] matches a 24-character hexadecimal Mongo ObjectId.
  static bool isMongoObjectId(String? value) {
    final trimmed = value?.trim() ?? '';
    return _mongoObjectIdRegex.hasMatch(trimmed);
  }

  /// Formats an entity ID into a short user-friendly code when it is a raw Mongo ObjectId.
  static String friendlyCode(
    String? rawId, {
    String prefix = 'GD',
    String fallback = '—',
  }) {
    final trimmed = rawId?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;
    if (isMongoObjectId(trimmed)) {
      return '$prefix-${trimmed.substring(trimmed.length - 6).toUpperCase()}';
    }
    return trimmed;
  }
}
