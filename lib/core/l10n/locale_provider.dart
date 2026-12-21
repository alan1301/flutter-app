import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/app_language.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';

/// Persisted language state notifier (`vi` default | `en`).
class LocaleNotifier extends Notifier<AppLanguage> {
  bool _hasExplicitUpdate = false;

  @override
  AppLanguage build() {
    // Keep default Vietnamese on initial synchronous boot; saved value is loaded
    // asynchronously via [loadSavedLanguage].
    return AppLanguage.vi;
  }

  Future<void> loadSavedLanguage() async {
    final prefs = ref.read(prefsServiceProvider);
    final savedCode = await prefs.readLanguageCode();
    if (_hasExplicitUpdate) return;
    final resolved = AppLanguage.fromCode(savedCode);
    AppL10n.current = resolved;
    state = resolved;
  }

  Future<void> setLanguage(AppLanguage next) async {
    _hasExplicitUpdate = true;
    AppL10n.current = next;
    state = next;
    final prefs = ref.read(prefsServiceProvider);
    await prefs.saveLanguageCode(next.code);
  }

  Future<void> toggleLanguage() async {
    final next = state == AppLanguage.en ? AppLanguage.vi : AppLanguage.en;
    await setLanguage(next);
  }
}

final localeProvider =
    NotifierProvider<LocaleNotifier, AppLanguage>(LocaleNotifier.new);
