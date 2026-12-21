import 'package:flutter/material.dart';

/// Supported UI languages for the Grand Hotel mobile app.
/// Default is Vietnamese ([vi]) to match existing backend copy and tests.
enum AppLanguage {
  vi('vi', Locale('vi'), 'VI', 'Tiếng Việt'),
  en('en', Locale('en'), 'EN', 'English');

  const AppLanguage(this.code, this.locale, this.shortLabel, this.nativeName);

  final String code;
  final Locale locale;
  final String shortLabel;
  final String nativeName;

  bool get isEnglish => this == AppLanguage.en;

  static AppLanguage fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    return normalized == 'en' ? AppLanguage.en : AppLanguage.vi;
  }
}
