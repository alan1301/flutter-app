import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/features/admin/bookings/checkout_billing_screen.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/screens/login_screen.dart';
import 'package:hotel_mobile_app/features/auth/screens/profile_screen.dart';
import 'package:hotel_mobile_app/features/auth/screens/register_screen.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_detail_screen.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_flow_screen.dart';
import 'package:hotel_mobile_app/features/booking/screens/my_bookings_screen.dart';
import 'package:hotel_mobile_app/features/booking/screens/vietqr_payment_screen.dart';
import 'package:hotel_mobile_app/features/rooms/screens/explore_home_screen.dart';
import 'package:hotel_mobile_app/features/rooms/screens/room_detail_screen.dart';
import 'package:hotel_mobile_app/features/shell/customer_shell.dart';
import 'package:hotel_mobile_app/features/shell/splash_screen.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Centralized GoRouter path constants.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String explore = '/explore';
  static const String roomDetail = '/rooms/:roomId';
  static String roomDetailPath(String roomId) =>
      '/rooms/${Uri.encodeComponent(roomId)}';
  static const String bookingFlow = '/booking';
  static const String vietQrPayment = '/booking/vietqr';
  static const String myBookings = '/my-bookings';
  static const String bookingDetail = '/my-bookings/:bookingId';
  static String bookingDetailPath(String bookingId) =>
      '/my-bookings/${Uri.encodeComponent(bookingId)}';
  static const String account = '/account';
  static const String login = '/login';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String admin = '/admin';
  static const String adminDashboard = '/admin/dashboard';
  static const String adminRooms = '/admin/rooms';
  static const String adminBookings = '/admin/bookings';
  static const String adminCustomers = '/admin/customers';
  static const String adminSagas = '/admin/sagas';
  static const String adminLedger = '/admin/ledger';
  static const String adminStaff = '/admin/staff';
  static const String adminPermissions = '/admin/permissions';
  static const String adminAuditLogs = '/admin/audit-logs';
  static const String adminCheckout = '/admin/checkout';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() {
    notifyListeners();
  }
}

/// Provides the single application [GoRouter] with RBAC & auth session guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen<AuthState>(authProvider, (previous, next) {
    final shouldRefresh = previous?.status != next.status ||
        previous?.hasAdminAccess != next.hasAdminAccess ||
        previous?.user?.id != next.user?.id;
    if (shouldRefresh) {
      refreshNotifier.notify();
    }
  });

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (authState.isInitializing) {
        return loc == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (loc == AppRoutes.splash || loc == '/') {
        return authState.hasAdminAccess
            ? AppRoutes.admin
            : AppRoutes.explore;
      }

      if (loc == AppRoutes.admin || loc.startsWith('${AppRoutes.admin}/')) {
        if (!authState.isAuthenticated) {
          return AppRoutes.login;
        }
        if (!authState.hasAdminAccess) {
          return AppRoutes.explore;
        }
        return null;
      }

      if ((loc == AppRoutes.profile ||
              loc == AppRoutes.bookingFlow ||
              loc == AppRoutes.vietQrPayment ||
              loc.startsWith('${AppRoutes.myBookings}/')) &&
          !authState.isAuthenticated) {
        return AppRoutes.login;
      }

      if ((loc == AppRoutes.login || loc == AppRoutes.register) &&
          authState.isAuthenticated) {
        return authState.hasAdminAccess
            ? AppRoutes.admin
            : AppRoutes.explore;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CustomerShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => const ExploreHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.myBookings,
                builder: (context, state) => const MyBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => const AccountTabScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.bookingDetail,
        builder: (context, state) {
          final bookingId =
              Uri.decodeComponent(state.pathParameters['bookingId'] ?? '');
          final extraBooking =
              state.extra is BookingModel ? state.extra as BookingModel : null;
          return BookingDetailScreen(
            bookingId: bookingId,
            initialBooking: extraBooking,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomDetail,
        builder: (context, state) {
          final roomId =
              Uri.decodeComponent(state.pathParameters['roomId'] ?? '');
          final extraRoom =
              state.extra is RoomModel ? state.extra as RoomModel : null;
          return RoomDetailScreen(
            roomId: roomId,
            initialRoom: extraRoom,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bookingFlow,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is BookingFlowArgs) {
            return BookingFlowScreen(args: extra);
          }
          return const ExploreHomeScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.vietQrPayment,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is PendingVietQrBooking) {
            return VietQrPaymentScreen(pending: extra);
          }
          return const ExploreHomeScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(embeddedInShell: false),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.dashboard),
      ),
      GoRoute(
        path: AppRoutes.adminRooms,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.roomsManagement),
      ),
      GoRoute(
        path: AppRoutes.adminBookings,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.bookingsManagement),
      ),
      GoRoute(
        path: AppRoutes.adminCustomers,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.customersManagement),
      ),
      GoRoute(
        path: AppRoutes.adminSagas,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.sagaMonitor),
      ),
      GoRoute(
        path: AppRoutes.adminLedger,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.financialLedger),
      ),
      GoRoute(
        path: AppRoutes.adminStaff,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.usersManagement),
      ),
      GoRoute(
        path: AppRoutes.adminPermissions,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.permissionsConfig),
      ),
      GoRoute(
        path: AppRoutes.adminAuditLogs,
        builder: (context, state) =>
            const AdminShellScreen(initialTabId: AdminTabIds.auditLogs),
      ),
      GoRoute(
        path: AppRoutes.adminCheckout,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is CheckoutBillingArgs) {
            return CheckoutBillingScreen(args: extra);
          }
          return const AdminShellScreen();
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
