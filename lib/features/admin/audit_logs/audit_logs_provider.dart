import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/audit_logs_repository.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/audit_log_model.dart';

/// Immutable state holding SysAdmin audit logs.
@immutable
class AuditLogsState {
  const AuditLogsState({
    this.logs = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<AuditLogModel> logs;
  final bool isLoading;
  final bool isRefreshing;
  final bool hasLoaded;
  final String? errorMessage;

  AuditLogsState copyWith({
    List<AuditLogModel>? logs,
    bool? isLoading,
    bool? isRefreshing,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuditLogsState(
      logs: logs ?? this.logs,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod notifier loading and refreshing SysAdmin audit logs.
class AuditLogsNotifier extends Notifier<AuditLogsState> {
  Future<void>? _loadFuture;

  @override
  AuditLogsState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const AuditLogsState();
      }
    });
    return const AuditLogsState();
  }

  /// Loads audit logs via `GET /public/audit-logs`, deduplicating concurrent calls.
  Future<void> loadAuditLogs({bool force = false}) {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const AuditLogsState();
      return Future.value();
    }

    if (!force) {
      if (state.hasLoaded) return Future.value();
      if (_loadFuture != null) return _loadFuture!;
    }

    final future = _fetch(isRefresh: false);
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  /// Pull-to-refresh or manual refresh preserving cached entries on transient errors.
  Future<void> refresh() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const AuditLogsState();
      return;
    }
    await _fetch(isRefresh: true);
  }

  Future<void> _fetch({required bool isRefresh}) async {
    state = state.copyWith(
      isLoading: !isRefresh,
      isRefreshing: isRefresh,
      clearError: true,
    );
    try {
      final fetched =
          await ref.read(auditLogsRepositoryProvider).getAuditLogs(limit: 200);
      if (!ref.mounted) return;
      state = state.copyWith(
        logs: List<AuditLogModel>.unmodifiable(fetched),
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        clearError: true,
      );
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: AppL10n.tr(
          'Không thể tải nhật ký hoạt động lúc này.',
          'Unable to load audit logs right now.',
        ),
      );
    }
  }
}

/// Primary Riverpod provider for SysAdmin audit logs.
final auditLogsProvider =
    NotifierProvider<AuditLogsNotifier, AuditLogsState>(
  AuditLogsNotifier.new,
);
