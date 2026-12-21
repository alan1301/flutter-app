import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';

/// Form validation helpers matching backend `RegisterRequest` and `ProfileUpdateRequest`.
abstract final class FormValidators {
  static final RegExp emailRegex = RegExp(
    r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)*\.[^\s@.]{2,}$',
  );
  static final RegExp vnPhoneRegex = RegExp(r'^(0|\+84)[0-9]{9}$');
  static final RegExp cccdRegex = RegExp(r'^([0-9]{9}|[0-9]{12})$');

  static bool isValidEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && emailRegex.hasMatch(trimmed);
  }

  static bool isValidVnPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && vnPhoneRegex.hasMatch(trimmed);
  }

  static bool isValidCccd(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && cccdRegex.hasMatch(trimmed);
  }

  static String? validateEmail(String? value, {bool required = true, bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter your email address.' : 'Vui lòng nhập địa chỉ email.')
          : null;
    }
    if (!emailRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Invalid email format (e.g. user@example.com).'
          : 'Email không đúng định dạng (VD: user@example.com).';
    }
    return null;
  }

  static String? validateVnPhone(String? value, {bool required = true, bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter your phone number.' : 'Vui lòng nhập số điện thoại.')
          : null;
    }
    if (!vnPhoneRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Invalid VN phone number (10 digits starting with 0 or +84 followed by 9 digits).'
          : 'Số điện thoại VN không hợp lệ (10 số bắt đầu bằng 0 hoặc +84 và 9 số).';
    }
    return null;
  }

  static String? validateCccd(String? value, {bool required = true, bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter your ID number.' : 'Vui lòng nhập số CCCD.')
          : null;
    }
    if (!cccdRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Invalid ID number (must be 9 or 12 digits).'
          : 'Số CCCD không hợp lệ (chỉ gồm 9 hoặc 12 chữ số).';
    }
    return null;
  }
}
