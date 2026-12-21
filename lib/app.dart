import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/locale_provider.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';

/// Scroll behavior disabling Material 3 stretch overscroll distortion and
/// using clamping scroll physics so pull-to-refresh never drags content
/// off-screen into a blank void.
class LuxuryScrollBehavior extends MaterialScrollBehavior {
  const LuxuryScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

/// Root application widget configured with luxury themes, auth bootstrap, and GoRouter.
class GrandHotelApp extends ConsumerStatefulWidget {
  const GrandHotelApp({super.key});

  @override
  ConsumerState<GrandHotelApp> createState() => _GrandHotelAppState();
}

class _GrandHotelAppState extends ConsumerState<GrandHotelApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(localeProvider.notifier).loadSavedLanguage();
      ref.read(authProvider.notifier).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final appLang = ref.watch(localeProvider);
    AppL10n.current = appLang;

    ref.listen<AuthState>(authProvider, (previous, next) {
      final didExpire =
          next.sessionExpiredCount > (previous?.sessionExpiredCount ?? 0);
      if (!didExpire || next.errorMessage == null) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final currentLoc =
            router.routerDelegate.currentConfiguration.uri.path;
        if (currentLoc == AppRoutes.login ||
            currentLoc == AppRoutes.register) {
          return;
        }
        final messenger = _scaffoldMessengerKey.currentState;
        if (messenger == null) return;
        ToastHelper.showOnMessenger(
          messenger,
          title: appLang.isEnglish ? 'Session expired' : 'Phiên đăng nhập hết hạn',
          message: next.errorMessage!,
          type: ToastType.warning,
          duration: const Duration(seconds: 4),
        );
      });
    });

    return MaterialApp.router(
      title: 'Grand Hotel',
      locale: appLang.locale,
      supportedLocales: const [
        Locale('vi'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      scaffoldMessengerKey: _scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const LuxuryScrollBehavior(),
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
