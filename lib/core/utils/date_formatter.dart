import 'package:intl/intl.dart';

/// Shared date and timestamp formatting helpers for UI (`dd/MM/yyyy`) and API (`YYYY-MM-DD`).
abstract final class DateFormatter {
  static const Duration hotelUtcOffset = Duration(hours: 7);
  static final RegExp _isoDateRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');
  static final RegExp _viDateRegex = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');
  static final RegExp _viDateTimeRegex =
      RegExp(r'^(\d{2})/(\d{2})/(\d{4})\s+(\d{2}):(\d{2})');
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _isoFormat = DateFormat('yyyy-MM-dd');

  /// Current wall-clock date/time in the hotel's timezone (`Asia/Ho_Chi_Minh`, UTC+7).
  static DateTime hotelNow({DateTime? now}) {
    final shifted = (now ?? DateTime.now()).toUtc().add(hotelUtcOffset);
    return DateTime(
      shifted.year,
      shifted.month,
      shifted.day,
      shifted.hour,
      shifted.minute,
      shifted.second,
      shifted.millisecond,
      shifted.microsecond,
    );
  }

  /// Calendar date for "today" in the hotel's timezone (`Asia/Ho_Chi_Minh`, UTC+7).
  static DateTime hotelToday({DateTime? now}) {
    final vn = (now ?? DateTime.now()).toUtc().add(hotelUtcOffset);
    return DateTime(vn.year, vn.month, vn.day);
  }

  /// Formats "today" in `Asia/Ho_Chi_Minh` (UTC+7) as ISO `YYYY-MM-DD`.
  static String hotelTodayIso({DateTime? now}) {
    return _isoFormat.format(hotelToday(now: now));
  }

  /// Formats the remaining hold duration derived from backend [holdExpiresAt].
  /// Returns `null` when [holdExpiresAt] is absent or already expired.
  static String? formatHoldDuration(
    DateTime? holdExpiresAt, {
    DateTime? now,
    required bool isEn,
  }) {
    if (holdExpiresAt == null) return null;
    final ref = (now ?? DateTime.now()).toUtc();
    final remainingMs =
        holdExpiresAt.toUtc().millisecondsSinceEpoch - ref.millisecondsSinceEpoch;
    if (remainingMs <= 0) return null;
    if (remainingMs < 50000) {
      final seconds = (remainingMs / 1000).round().clamp(1, 59);
      return isEn
          ? '$seconds ${seconds == 1 ? 'second' : 'seconds'}'
          : '$seconds giây';
    }
    final minutes = (remainingMs / 60000).round().clamp(1, 999999);
    return isEn
        ? '$minutes ${minutes == 1 ? 'minute' : 'minutes'}'
        : '$minutes phút';
  }

  /// Converts an ISO `YYYY-MM-DD` (or ISO-8601 datetime) string to `dd/MM/yyyy`.
  /// Preserves strings already formatted as `dd/MM/yyyy`.
  static String formatDate(String? raw, {String fallback = '—'}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;

    final isoMatch = _isoDateRegex.firstMatch(trimmed);
    if (isoMatch != null) {
      return '${isoMatch.group(3)}/${isoMatch.group(2)}/${isoMatch.group(1)}';
    }

    if (_viDateRegex.hasMatch(trimmed)) {
      return trimmed;
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return _dateFormat.format(parsed.toLocal());
    }

    return trimmed;
  }

  /// Formats a [DateTime] instance as `dd/MM/yyyy`.
  static String formatDateObj(DateTime date) => _dateFormat.format(date);

  /// Formats a nullable [DateTime] in local time as `dd/MM/yyyy HH:mm`.
  static String formatDateTime(DateTime? dt, {String fallback = '—'}) {
    if (dt == null) return fallback;
    return _dateTimeFormat.format(dt.toLocal());
  }

  /// Formats a timestamp string to `dd/MM/yyyy HH:mm` (or `dd/MM/yyyy` if date-only).
  static String formatDateTimeString(String? raw, {String fallback = '—'}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;

    if (_viDateTimeRegex.hasMatch(trimmed) || _viDateRegex.hasMatch(trimmed)) {
      return trimmed;
    }

    if (trimmed.contains('T') || trimmed.contains(':')) {
      final parsed = DateTime.tryParse(trimmed);
      if (parsed != null) {
        return _dateTimeFormat.format(parsed.toLocal());
      }
    }

    final isoMatch = _isoDateRegex.firstMatch(trimmed);
    if (isoMatch != null) {
      return '${isoMatch.group(3)}/${isoMatch.group(2)}/${isoMatch.group(1)}';
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return _dateTimeFormat.format(parsed.toLocal());
    }

    return trimmed;
  }

  /// Converts an ISO `YYYY-MM-DD` (or `dd/MM/yyyy`) date string to short `dd/MM`.
  static String formatShortDayMonth(String? raw, {String fallback = '—'}) {
    final formatted = formatDate(raw, fallback: '');
    if (formatted.isEmpty) return fallback;
    final viMatch = _viDateRegex.firstMatch(formatted);
    if (viMatch != null) {
      return '${viMatch.group(1)}/${viMatch.group(2)}';
    }
    return formatted;
  }

  /// Formats a check-in / check-out date range as `dd/MM/yyyy → dd/MM/yyyy`.
  static String formatRange(String? start, String? end) {
    return '${formatDate(start)} → ${formatDate(end)}';
  }

  /// Parses either `dd/MM/yyyy` or ISO `YYYY-MM-DD` into a local calendar [DateTime].
  static DateTime? tryParseFlexible(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final viMatch = _viDateRegex.firstMatch(trimmed);
    if (viMatch != null) {
      final day = int.tryParse(viMatch.group(1)!);
      final month = int.tryParse(viMatch.group(2)!);
      final year = int.tryParse(viMatch.group(3)!);
      if (day != null &&
          month != null &&
          year != null &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31) {
        final candidate = DateTime(year, month, day);
        if (candidate.year == year &&
            candidate.month == month &&
            candidate.day == day) {
          return candidate;
        }
      }
      return null;
    }

    final isoMatch = _isoDateRegex.firstMatch(trimmed);
    if (isoMatch != null) {
      final year = int.tryParse(isoMatch.group(1)!);
      final month = int.tryParse(isoMatch.group(2)!);
      final day = int.tryParse(isoMatch.group(3)!);
      if (year != null &&
          month != null &&
          day != null &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31) {
        final candidate = DateTime(year, month, day);
        if (candidate.year == year &&
            candidate.month == month &&
            candidate.day == day) {
          return candidate;
        }
      }
      return null;
    }

    return DateTime.tryParse(trimmed);
  }

  /// Converts `dd/MM/yyyy` back to ISO `YYYY-MM-DD` for backend API payloads.
  static String toIsoDate(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return '';

    final viMatch = _viDateRegex.firstMatch(trimmed);
    if (viMatch != null) {
      final parsed = tryParseFlexible(trimmed);
      if (parsed != null) {
        return _isoFormat.format(parsed);
      }
    }

    final isoMatch = _isoDateRegex.firstMatch(trimmed);
    if (isoMatch != null && trimmed.length == 10) {
      return trimmed;
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return _isoFormat.format(parsed);
    }

    return trimmed;
  }
}
