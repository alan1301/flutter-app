import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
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

  /// Formats [amount] compactly for chart axes (`12.5Tr`/`1.2Tỷ` in VI, `12.5M`/`1.2B` in EN).
  static String formatCompactVND(num? amount, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final value = _safeFinite(amount).toDouble();
    final absVal = value.abs();
    final sign = value < 0 ? '-' : '';
    if (absVal >= 1e9) {
      return '$sign${_trimTrailingZero(absVal / 1e9)}${useEn ? 'B' : 'Tỷ'}';
    }
    if (absVal >= 1e6) {
      return '$sign${_trimTrailingZero(absVal / 1e6)}${useEn ? 'M' : 'Tr'}';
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
