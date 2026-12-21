/// Helpers for deriving clean avatar initials without brackets or symbols.
abstract final class AvatarHelper {
  static final RegExp _leadingTagRegex = RegExp(r'^(\[[^\]]*\]|\([^\)]*\)|\s)+');
  static final RegExp _validCharRegex = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// Returns an uppercase single alphanumeric initial skipping leading bracketed tags or parenthesized labels.
  static String getAvatarInitial(String? name, {String fallback = 'K'}) {
    final raw = name?.trim() ?? '';
    if (raw.isEmpty) return fallback;

    final stripped = raw.replaceFirst(_leadingTagRegex, '').trim();
    final candidate = stripped.isNotEmpty ? stripped : raw;

    final match = _validCharRegex.firstMatch(candidate);
    if (match != null) {
      return match.group(0)!.toUpperCase();
    }
    return fallback;
  }
}
