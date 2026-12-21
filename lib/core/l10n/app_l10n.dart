import 'package:flutter/widgets.dart';
import 'package:hotel_mobile_app/core/l10n/app_language.dart';

/// Lightweight inline VI/EN translation helpers.
///
/// Widgets using [BuildContext.tr] or [BuildContext.isEn] automatically rebuild
/// when `MaterialApp.router`'s `locale` changes. Non-UI services/providers can
/// read [AppL10n.isEn] or call [AppL10n.tr].
abstract final class AppL10n {
  static AppLanguage current = AppLanguage.vi;

  static bool get isEn => current.isEnglish;

  static String get dateLocaleTag => isEn ? 'en_US' : 'vi_VN';

  static String tr(
    String vi,
    String en, {
    bool? isEnglish,
    Map<String, Object?>? params,
  }) {
    final useEn = isEnglish ?? isEn;
    final raw = useEn ? en : vi;
    if (params == null || params.isEmpty) return raw;
    var out = raw;
    params.forEach((key, value) {
      if (value != null) {
        out = out.replaceAll('{$key}', value.toString());
      }
    });
    return out;
  }
}

extension AppL10nContext on BuildContext {
  /// Returns `true` when the active [MaterialApp] locale is English (`en`).
  bool get isEn {
    // Subscribe to locale changes so widgets rebuild when the app locale flips,
    // but resolve the language from [AppL10n.current] (default Vietnamese) so a
    // bare MaterialApp (default en_US test locale) never forces English.
    Localizations.maybeLocaleOf(this);
    return AppL10n.isEn;
  }

  /// Active locale tag suitable for `intl` formatters (`en_US` or `vi_VN`).
  String get dateLocaleTag => isEn ? 'en_US' : 'vi_VN';

  /// Translates inline Vietnamese / English text with optional `{key}` params.
  String tr(String vi, String en, {Map<String, Object?>? params}) {
    return AppL10n.tr(vi, en, isEnglish: isEn, params: params);
  }
}
