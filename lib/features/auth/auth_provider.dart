import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Session lifecycle states for the application.
enum AuthStatus {
  initializing,
  authenticated,
  guest,
}

/// Immutable Riverpod state holding the current user, session status, and auth errors.
@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.isRateLimited = false,
    this.sessionExpiredCount = 0,
  });

  final AuthStatus status;
  final UserModel? user;
  final bool isLoading;
  final String? errorMessage;
  final bool isRateLimited;
  final int sessionExpiredCount;

  bool get isInitializing => status == AuthStatus.initializing;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  bool get isGuest => status == AuthStatus.guest;

  bool get hasAdminAccess =>
      isAuthenticated && user!.hasAdminAccess && !user!.isLocked;

  Map<String, bool> get effectivePermissions =>
      user?.effectivePermissions ?? const {};

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isRateLimited,
    int? sessionExpiredCount,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isRateLimited: clearError ? false : (isRateLimited ?? this.isRateLimited),
      sessionExpiredCount: sessionExpiredCount ?? this.sessionExpiredCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthState &&
        other.status == status &&
        other.user == user &&
        other.isLoading == isLoading &&
        other.errorMessage == errorMessage &&
        other.isRateLimited == isRateLimited &&
        other.sessionExpiredCount == sessionExpiredCount;
  }

  @override
  int get hashCode => Object.hash(
        status,
        user,
        isLoading,
        errorMessage,
        isRateLimited,
        sessionExpiredCount,
      );
}

/// Riverpod notifier managing JWT bootstrap, login, registration, profile sync, and logout.
class AuthNotifier extends Notifier<AuthState> {
  Future<void>? _initFuture;
  Future<void>? _sessionExpiredFuture;

  @override
  AuthState build() => const AuthState(status: AuthStatus.initializing);

  /// Bootstraps session from `FlutterSecureStorage` and validates with `GET /auth/me`.
  Future<void> initialize({bool force = false}) {
    if (!force && _initFuture != null) {
      return _initFuture!;
    }
    final future = _performInitialize();
    _initFuture = future;
    return future.whenComplete(() {
      if (identical(_initFuture, future)) {
        _initFuture = null;
      }
    });
  }

  Future<void> _performInitialize() async {
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    final repo = ref.read(authRepositoryProvider);

    final token = await secureStorage.readToken();
    if (token == null || token.trim().isEmpty) {
      await prefs.clearSessionData();
      state = const AuthState(status: AuthStatus.guest);
      return;
    }

    try {
      final fetched = await repo.getMe();
      if (fetched.isLocked) {
        await secureStorage.deleteToken();
        await prefs.clearSessionData();
        state = AuthState(
          status: AuthStatus.guest,
          errorMessage: AppL10n.tr(
            'Tài khoản của bạn đã bị khóa hoặc vô hiệu hóa.',
            'Your account has been locked or disabled.',
          ),
        );
        return;
      }

      final syncedUser = fetched.copyWith(token: token);
      await prefs.saveCachedUser(syncedUser);
      await prefs.saveActiveStaffId(
        syncedUser.hasAdminAccess ? syncedUser.id : null,
      );
      state = AuthState(
        status: AuthStatus.authenticated,
        user: syncedUser,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.isForbidden) {
        await secureStorage.deleteToken();
        await prefs.clearSessionData();
        state = const AuthState(status: AuthStatus.guest);
        return;
      }

      // Network / transient server failure: gracefully fall back to cached user if valid.
      final cached = await prefs.readCachedUser();
      if (cached != null && !cached.isLocked) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: cached.copyWith(token: token),
        );
      } else {
        state = const AuthState(status: AuthStatus.guest);
      }
    } catch (_) {
      final cached = await prefs.readCachedUser();
      if (cached != null && !cached.isLocked) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: cached.copyWith(token: token),
        );
      } else {
        state = const AuthState(status: AuthStatus.guest);
      }
    }
  }

  /// Signs in with username, email, phone, or CCCD and stores the JWT token.
  Future<UserModel?> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    final repo = ref.read(authRepositoryProvider);

    try {
      final user = await repo.login(
        usernameOrEmail: usernameOrEmail,
        password: password,
      );

      final token = user.token!;
      await secureStorage.saveToken(token);
      await prefs.saveCachedUser(user);
      await prefs.saveActiveStaffId(user.hasAdminAccess ? user.id : null);

      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
        isRateLimited: e.isRateLimited,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppL10n.tr(
          'Không thể đăng nhập lúc này. Vui lòng thử lại.',
          'Unable to sign in right now. Please try again.',
        ),
        isRateLimited: false,
      );
      return null;
    }
  }

  /// Registers a new customer account with CCCD verification and signs in immediately.
  Future<UserModel?> register(RegisterPayload payload) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    final repo = ref.read(authRepositoryProvider);

    try {
      final user = await repo.register(payload);
      final token = user.token!;
      await secureStorage.saveToken(token);
      await prefs.saveCachedUser(user);
      await prefs.saveActiveStaffId(user.hasAdminAccess ? user.id : null);

      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
        isRateLimited: e.isRateLimited,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppL10n.tr(
          'Không thể đăng ký tài khoản lúc này. Vui lòng thử lại.',
          'Unable to register your account right now. Please try again.',
        ),
        isRateLimited: false,
      );
      return null;
    }
  }

  /// Updates the current user's profile and CCCD details via `PUT /auth/profile`.
  Future<UserModel?> updateProfile(ProfileUpdatePayload payload) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    final repo = ref.read(authRepositoryProvider);

    try {
      final updated = await repo.updateProfile(payload);
      final existingToken =
          state.user?.token ?? await secureStorage.readToken();
      final syncedUser = updated.copyWith(token: existingToken);
      await prefs.saveCachedUser(syncedUser);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: syncedUser,
        isLoading: false,
        clearError: true,
      );
      return syncedUser;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await handleSessionExpired();
        return null;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
        isRateLimited: e.isRateLimited,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: AppL10n.tr(
          'Không thể cập nhật hồ sơ lúc này. Vui lòng thử lại.',
          'Unable to update your profile right now. Please try again.',
        ),
        isRateLimited: false,
      );
      return null;
    }
  }

  /// Clears JWT token, cached user, and active staff ID, returning to Guest mode.
  Future<void> logout() async {
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    await secureStorage.deleteToken();
    await prefs.clearSessionData();
    state = const AuthState(status: AuthStatus.guest);
  }

  /// Invoked when an authenticated endpoint returns HTTP 401.
  ///
  /// Concurrent 401 calls share the in-flight cleanup future so token removal
  /// and guest transition happen atomically once.
  Future<void> handleSessionExpired() {
    final existing = _sessionExpiredFuture;
    if (existing != null) {
      return existing;
    }
    final future = _performSessionExpired();
    _sessionExpiredFuture = future;
    return future.whenComplete(() {
      if (identical(_sessionExpiredFuture, future)) {
        _sessionExpiredFuture = null;
      }
    });
  }

  Future<void> _performSessionExpired() async {
    final secureStorage = ref.read(secureStorageServiceProvider);
    final prefs = ref.read(prefsServiceProvider);
    final hasToken = await secureStorage.hasToken();
    if (state.isGuest && !hasToken) {
      return;
    }
    await secureStorage.deleteToken();
    await prefs.clearSessionData();
    if (!ref.mounted) return;
    state = AuthState(
      status: AuthStatus.guest,
      errorMessage: AppL10n.tr(
        'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        'Your session has expired. Please sign in again.',
      ),
      sessionExpiredCount: state.sessionExpiredCount + 1,
    );
  }

  /// Clears transient authentication error messages.
  void clearError() {
    if (state.errorMessage != null || state.isRateLimited) {
      state = state.copyWith(clearError: true);
    }
  }
}

/// Primary authentication state provider.
final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
