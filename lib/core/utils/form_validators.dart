import 'package:hotel_mobile_app/core/constants/country_phone_codes.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';

export 'package:hotel_mobile_app/core/constants/country_phone_codes.dart';

/// Form validation helpers synchronized across Backend, Web FE, and Mobile.
abstract final class FormValidators {
  static final RegExp emailRegex = RegExp(
    r'^(?!.*\.\.)[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)*\.[^\s@.]{2,}$',
  );
  static const String defaultPhoneCountryCode = kDefaultPhoneCountryCode;
  static const List<CountryPhoneCode> countryPhoneCodes = kCountryPhoneCodes;

  static final RegExp vnPhoneRegex = RegExp(r'^0[0-9]{9}$');
  static final RegExp intlCombinedPhoneRegex =
      RegExp(r'^(\+[1-9][0-9]{0,3})\s+([0-9]{10})$');
  static final RegExp tenDigitsRegex = RegExp(r'^[0-9]{10}$');
  static final RegExp cccdRegex = RegExp(r'^([0-9]{9}|[0-9]{12})$');
  static final RegExp usernameRegex = RegExp(r'^[A-Za-z0-9._@+-]{3,100}$');
  static final RegExp taxCodeRegex = RegExp(r'^\d{10}(?:-\d{3})?$');
  static final RegExp roomIdRegex = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
  static final RegExp letterRegex = RegExp(r'\p{L}', unicode: true);
  static final RegExp base64ImageRegex = RegExp(
    r'^data:image/(?:jpeg|jpg|png|webp);base64,[A-Za-z0-9+/=\s]+$',
    caseSensitive: false,
  );

  static ({String countryCode, String localNumber}) splitPhoneNumber(
    String? raw,
  ) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return (countryCode: defaultPhoneCountryCode, localNumber: '');
    }
    final intlMatch = RegExp(r'^(\+[1-9][0-9]{0,3})\s+(.*)$').firstMatch(trimmed);
    if (intlMatch != null) {
      return (
        countryCode: intlMatch.group(1)!,
        localNumber: intlMatch.group(2)!.trim(),
      );
    }
    final legacyVnZero = RegExp(r'^\+84(0[0-9]{9})$').firstMatch(trimmed);
    if (legacyVnZero != null) {
      return (countryCode: '+84', localNumber: legacyVnZero.group(1)!);
    }
    final legacyVnNoZero = RegExp(r'^\+84([0-9]{9})$').firstMatch(trimmed);
    if (legacyVnNoZero != null) {
      return (countryCode: '+84', localNumber: '0${legacyVnNoZero.group(1)!}');
    }
    return (countryCode: defaultPhoneCountryCode, localNumber: trimmed);
  }

  static String composePhoneNumber(String countryCode, String localNumber) {
    final local = localNumber.trim();
    if (local.isEmpty) return '';
    final code = countryCode.trim().isEmpty
        ? defaultPhoneCountryCode
        : countryCode.trim();
    return '$code $local';
  }

  static String normalizePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    final intlMatch = intlCombinedPhoneRegex.firstMatch(trimmed);
    if (intlMatch != null) {
      return '${intlMatch.group(1)} ${intlMatch.group(2)}';
    }
    if (vnPhoneRegex.hasMatch(trimmed)) {
      return '+84 $trimmed';
    }
    return trimmed;
  }

  static bool isValidEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty &&
        trimmed.length <= 150 &&
        emailRegex.hasMatch(trimmed);
  }

  static bool isValidVnPhone(String? value, {String? countryCode}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    if (countryCode != null && countryCode.trim().isNotEmpty) {
      final code = countryCode.trim();
      if (!tenDigitsRegex.hasMatch(trimmed)) return false;
      if (RegExp(r'^0+$').hasMatch(trimmed)) return false;
      if (code == '+84' && !trimmed.startsWith('0')) return false;
      return true;
    }
    if (vnPhoneRegex.hasMatch(trimmed)) {
      return !RegExp(r'^0+$').hasMatch(trimmed);
    }
    final intlMatch = intlCombinedPhoneRegex.firstMatch(trimmed);
    if (intlMatch != null) {
      final dialCode = intlMatch.group(1)!;
      final local = intlMatch.group(2)!;
      if (RegExp(r'^0+$').hasMatch(local)) return false;
      if (dialCode == '+84' && !local.startsWith('0')) return false;
      return true;
    }
    return false;
  }

  static bool isValidCccd(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && cccdRegex.hasMatch(trimmed);
  }

  static String? validateEmail(
    String? value, {
    bool required = true,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please enter your email address.'
              : 'Vui lòng nhập địa chỉ email.')
          : null;
    }
    if (trimmed.length > 150 || !emailRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Invalid email format (e.g. user@example.com, max 150 chars).'
          : 'Email không đúng định dạng (VD: user@example.com, tối đa 150 ký tự).';
    }
    return null;
  }

  static String? validateVnPhone(
    String? value, {
    bool required = true,
    String? countryCode,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please enter your phone number.'
              : 'Vui lòng nhập số điện thoại.')
          : null;
    }
    if (!isValidVnPhone(trimmed, countryCode: countryCode)) {
      final effectiveCode = (countryCode != null && countryCode.trim().isNotEmpty)
          ? countryCode.trim()
          : splitPhoneNumber(trimmed).countryCode;
      if (effectiveCode == '+84') {
        return useEn
            ? 'Vietnam (+84) phone number must be 10 digits starting with 0 (e.g. 0987612345).'
            : 'Số điện thoại Việt Nam (+84) phải gồm đúng 10 chữ số bắt đầu bằng 0 (VD: 0987612345).';
      }
      return useEn
          ? 'Phone number must be exactly 10 digits (e.g. 4155552671).'
          : 'Số điện thoại phải gồm đúng 10 chữ số (VD: 4155552671).';
    }
    return null;
  }

  static String? validateCccd(
    String? value, {
    bool required = true,
    bool? isEn,
  }) {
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

  static String? validateHumanName(
    String? value, {
    bool required = true,
    int min = 2,
    int max = 100,
    String labelVi = 'họ và tên đầy đủ',
    String labelEn = 'full name',
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please enter your $labelEn.'
              : 'Vui lòng nhập $labelVi.')
          : null;
    }
    if (trimmed.length < min || trimmed.length > max) {
      return useEn
          ? 'Must be between $min and $max characters.'
          : 'Phải từ $min đến $max ký tự.';
    }
    if (!letterRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Must contain at least one letter.'
          : 'Phải chứa ít nhất một chữ cái hợp lệ.';
    }
    return null;
  }

  static String? validateUsername(
    String? value, {
    bool required = true,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please enter a username.'
              : 'Vui lòng nhập tên đăng nhập.')
          : null;
    }
    if (!usernameRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Username must be 3–100 ASCII characters (letters, digits, . _ @ + -).'
          : 'Tên đăng nhập từ 3–100 ký tự (chữ không dấu, số, . _ @ + -).';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    bool required = true,
    int min = 8,
    int max = 100,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final raw = value ?? '';
    if (raw.isEmpty) {
      return required
          ? (useEn ? 'Please enter a password.' : 'Vui lòng nhập mật khẩu.')
          : null;
    }
    if (raw.length > max) {
      return useEn
          ? 'Password must not exceed $max characters.'
          : 'Mật khẩu không được vượt quá $max ký tự.';
    }
    if (raw.trim().length < min) {
      return useEn
          ? 'Password must be at least $min characters.'
          : 'Mật khẩu phải có ít nhất $min ký tự.';
    }
    return null;
  }

  static int _ageYears(DateTime dob, DateTime now) {
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  static String? validateDob(
    String? value, {
    bool required = true,
    int minAge = 14,
    int maxAge = 120,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please select your date of birth.'
              : 'Vui lòng chọn ngày sinh.')
          : null;
    }
    final dob = DateFormatter.tryParseFlexible(trimmed);
    if (dob == null) {
      return useEn ? 'Invalid date of birth.' : 'Ngày sinh không hợp lệ.';
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final normalizedDob = DateTime(dob.year, dob.month, dob.day);
    if (normalizedDob.isAfter(today)) {
      return useEn
          ? 'Date of birth cannot be in the future.'
          : 'Ngày sinh không được ở tương lai.';
    }
    if (dob.year < 1900) {
      return useEn
          ? 'Date of birth must be in 1900 or later.'
          : 'Ngày sinh phải từ năm 1900 trở về sau.';
    }
    final age = _ageYears(normalizedDob, today);
    if (age < minAge || age > maxAge) {
      return useEn
          ? 'Age must be between $minAge and $maxAge years.'
          : 'Độ tuổi không hợp lệ (từ $minAge đến $maxAge tuổi).';
    }
    return null;
  }

  static String? validateCccdDate(
    String? value, {
    bool required = true,
    String? dobText,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please select the ID issue date.'
              : 'Vui lòng chọn ngày cấp CCCD.')
          : null;
    }
    final issue = DateFormatter.tryParseFlexible(trimmed);
    if (issue == null) {
      return useEn ? 'Invalid issue date.' : 'Ngày cấp CCCD không hợp lệ.';
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final normalizedIssue = DateTime(issue.year, issue.month, issue.day);
    if (normalizedIssue.isAfter(today)) {
      return useEn
          ? 'Issue date cannot be in the future.'
          : 'Ngày cấp CCCD không được ở tương lai.';
    }
    if (issue.year < 1950) {
      return useEn
          ? 'Issue date must be in 1950 or later.'
          : 'Ngày cấp CCCD phải từ năm 1950 trở về sau.';
    }
    final dob = dobText != null && dobText.trim().isNotEmpty
        ? DateFormatter.tryParseFlexible(dobText.trim())
        : null;
    if (dob != null) {
      final normalizedDob = DateTime(dob.year, dob.month, dob.day);
      if (normalizedIssue.isBefore(normalizedDob)) {
        return useEn
            ? 'ID issue date cannot be earlier than date of birth.'
            : 'Ngày cấp CCCD không được sớm hơn ngày sinh.';
      }
    }
    return null;
  }

  static String? validateTaxCode(
    String? value, {
    bool required = false,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn
              ? 'Please enter a tax ID.'
              : 'Vui lòng nhập mã số thuế.')
          : null;
    }
    if (!taxCodeRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Invalid tax ID (10 digits or 10-3 format).'
          : 'Mã số thuế không hợp lệ (10 số hoặc dạng 10-3).';
    }
    return null;
  }

  static String? validatePositiveVnd(
    String? value, {
    bool required = true,
    bool allowZero = false,
    int max = 10000000000,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter an amount.' : 'Vui lòng nhập số tiền.')
          : null;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return useEn
          ? 'Please enter a valid whole number.'
          : 'Vui lòng nhập số nguyên hợp lệ.';
    }
    final minVal = allowZero ? 0 : 1;
    if (parsed < minVal) {
      return useEn
          ? (allowZero ? 'Amount cannot be negative.' : 'Amount must be greater than 0.')
          : (allowZero ? 'Số tiền không được âm.' : 'Số tiền phải lớn hơn 0.');
    }
    if (parsed > max) {
      return useEn
          ? 'Amount exceeds maximum limit ($max VND).'
          : 'Số tiền vượt quá giới hạn tối đa ($max ₫).';
    }
    return null;
  }

  static String? validateIntRange(
    String? value, {
    bool required = true,
    int min = 1,
    int max = 50,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter a number.' : 'Vui lòng nhập giá trị.')
          : null;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < min || parsed > max) {
      return useEn
          ? 'Must be an integer between $min and $max.'
          : 'Phải là số nguyên từ $min đến $max.';
    }
    return null;
  }

  static String? validateRoomId(String? value, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return useEn ? 'Please enter a room number.' : 'Vui lòng nhập số phòng.';
    }
    if (!roomIdRegex.hasMatch(trimmed)) {
      return useEn
          ? 'Room code: 1–64 ASCII letters, digits, _ or -.'
          : 'Mã phòng 1–64 ký tự (chữ không dấu, số, _ hoặc -).';
    }
    return null;
  }

  static String? validateHttpOrDataImageUrl(
    String? value, {
    bool required = false,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? (useEn ? 'Please enter an image URL.' : 'Vui lòng nhập đường dẫn ảnh.')
          : null;
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('data:')) {
      if (trimmed.length > 3000000 || !base64ImageRegex.hasMatch(trimmed)) {
        return useEn
            ? 'Invalid base64 image (JPEG/PNG/WEBP, max ~2MB).'
            : 'Ảnh Base64 không hợp lệ (chỉ JPEG/PNG/WEBP, tối đa ~2MB).';
      }
      return null;
    }
    if (trimmed.length > 2048) {
      return useEn
          ? 'Image URL must not exceed 2048 characters.'
          : 'URL ảnh không được vượt quá 2048 ký tự.';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return useEn
          ? 'URL must start with http:// or https:// with a valid host.'
          : 'URL phải bắt đầu bằng http:// hoặc https:// hợp lệ.';
    }
    return null;
  }
}
