import 'package:intl/intl.dart';

/// Vietnamese currency formatting helpers.
abstract final class CurrencyFormatter {
  static final NumberFormat _vnIntegerFormat = NumberFormat('#,##0', 'vi_VN');

  static num _safeFinite(num? amount) =>
      (amount == null || !amount.isFinite) ? 0 : amount;

  /// Formats [amount] as Vietnamese Dong, e.g. `1.500.000 ₫`.
  static String formatVND(num? amount) {
    final value = _safeFinite(amount).round();
    return '${_vnIntegerFormat.format(value)} ₫';
  }

  /// Formats [amount] as a dot-grouped Vietnamese integer without currency symbol.
  static String formatNumber(num? amount) {
    final value = _safeFinite(amount).round();
    return _vnIntegerFormat.format(value);
  }

  /// Formats [amount] compactly for chart axes (e.g., `12.5Tr`, `1.2Tỷ`).
  static String formatCompactVND(num? amount) {
    final value = _safeFinite(amount).toDouble();
    final absVal = value.abs();
    final sign = value < 0 ? '-' : '';
    if (absVal >= 1e9) {
      return '$sign${_trimTrailingZero(absVal / 1e9)}Tỷ';
    }
    if (absVal >= 1e6) {
      return '$sign${_trimTrailingZero(absVal / 1e6)}Tr';
    }
    if (absVal >= 1e3) {
      return '$sign${_trimTrailingZero(absVal / 1e3)}K';
    }
    return formatVND(value);
  }

  static String _trimTrailingZero(double val) {
    final fixed = val.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }
}
