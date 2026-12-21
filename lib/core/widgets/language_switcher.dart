import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_language.dart';
import 'package:hotel_mobile_app/core/l10n/locale_provider.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

enum LanguageSwitcherVariant {
  segmented,
  compactPill,
}

/// Reusable `VI | EN` quick language switcher.
///
/// - [LanguageSwitcherVariant.segmented]: Two-segment `VI | EN` pill toggle.
/// - [LanguageSwitcherVariant.compactPill]: Compact `🌐 VI` / `🌐 EN` pill button
///   designed for tight AppBar actions on narrow mobile screens (320px/360px).
class LanguageSwitcher extends ConsumerWidget {
  const LanguageSwitcher({
    super.key = const ValueKey('language_switcher'),
    this.variant = LanguageSwitcherVariant.segmented,
    this.dense = false,
  });

  final LanguageSwitcherVariant variant;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider);
    final notifier = ref.read(localeProvider.notifier);

    if (variant == LanguageSwitcherVariant.compactPill) {
      return Semantics(
        button: true,
        label: current.isEnglish
            ? 'Switch language to Vietnamese'
            : 'Chuyển ngôn ngữ sang tiếng Anh',
        child: Material(
          color: AppColors.surfaceRecessed,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            key: const ValueKey('lang_toggle_pill'),
            onTap: notifier.toggleLanguage,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: dense ? 30 : 34,
              padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.language_rounded,
                    size: dense ? 14 : 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    current.shortLabel,
                    style: TextStyle(
                      fontSize: dense ? 11 : 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: dense ? 30 : 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.surfaceRecessed,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            key: const ValueKey('lang_vi_btn'),
            label: 'VI',
            selected: current == AppLanguage.vi,
            dense: dense,
            onTap: () => notifier.setLanguage(AppLanguage.vi),
          ),
          _SegmentButton(
            key: const ValueKey('lang_en_btn'),
            label: 'EN',
            selected: current == AppLanguage.en,
            dense: dense,
            onTap: () => notifier.setLanguage(AppLanguage.en),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.dense,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool dense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(horizontal: dense ? 6.5 : 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: dense ? 10 : 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: selected ? Colors.white : AppColors.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}
