import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_provider.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_state.dart';
import 'package:hotel_mobile_app/features/admin/shell/utils/notification_event_mapper.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

export 'package:hotel_mobile_app/features/admin/shell/admin_notifications_state.dart';

/// Manages SSE realtime events, 8s fallback polling, lifecycle pause/resume, and read persistence.
class AdminNotificationsNotifier extends Notifier<AdminNotificationsState>
    with WidgetsBindingObserver {
  static const int maxNotifications = 50;
  static const Duration pollInterval = Duration(seconds: 8);

  SseClient? _sseClient;
  Timer? _pollTimer;
  bool _isStarted = false;
  bool _isObserverAttached = false;
  bool _isBackgrounded = false;
  bool _isSyncInFlight = false;
  bool _pendingSyncAfterFlight = false;

  final Set<String> _knownBookingIds = {};
  bool _hasLoadedBookings = false;
  final Set<String> _knownTxIds = {};
  bool _hasLoadedTxs = false;
  bool _hasSeededInitialNotifs = false;
  int _toastSeq = 0;

  @override
  AdminNotificationsState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        stop(disposeSse: true);
        _resetTracking();
        state = const AdminNotificationsState();
      }
    });

    ref.onDispose(() {
      stop(disposeSse: true, updateState: false);
    });

    return const AdminNotificationsState();
  }

  /// Starts SSE subscription, 8s fallback polling, lifecycle observer, and initial sync.
  Future<void> start({bool observeLifecycle = true}) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      return;
    }

    if (_isStarted) return;
    _isStarted = true;
    _isBackgrounded = false;

    final savedIds =
        await ref.read(prefsServiceProvider).readReadNotificationIds();
    if (!ref.mounted || !_isStarted) return;

    final readSet = Set<String>.unmodifiable(savedIds);
    state = state.copyWith(
      readNotificationIds: readSet,
      notifications: NotificationEventMapper.applyReadFlags(
        state.notifications,
        readSet,
      ),
    );

    if (observeLifecycle && !_isObserverAttached) {
      WidgetsBinding.instance.addObserver(this);
      _isObserverAttached = true;
    }

    _connectSse();
    _startPollingTimer();

    await syncAll(lightSync: false, notifyNew: false);
  }

  /// Stops SSE streaming, polling timer, and lifecycle observation.
  void stop({bool disposeSse = false, bool updateState = true}) {
    _isStarted = false;
    _isBackgrounded = false;

    if (_isObserverAttached) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserverAttached = false;
    }

    _pollTimer?.cancel();
    _pollTimer = null;

    if (disposeSse) {
      _sseClient?.dispose();
      _sseClient = null;
    } else {
      _sseClient?.disconnect();
    }

    if (updateState && ref.mounted) {
      state = state.copyWith(isRealtimeConnected: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isStarted || !ref.mounted) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (_isBackgrounded) return;
        _isBackgrounded = true;
        _pollTimer?.cancel();
        _pollTimer = null;
        _sseClient?.disconnect();
        if (ref.mounted) {
          super.state = super.state.copyWith(isRealtimeConnected: false);
        }
        break;

      case AppLifecycleState.resumed:
        if (!_isBackgrounded) return;
        _isBackgrounded = false;
        _connectSse();
        _startPollingTimer();
        unawaited(syncAll(lightSync: true, notifyNew: true));
        break;
    }
  }

  void _connectSse() {
    if (!_isStarted || _isBackgrounded || !ref.mounted) return;

    final auth = ref.read(authProvider);
    final token = auth.user?.token;
    if (!auth.isAuthenticated || !auth.hasAdminAccess) return;

    _sseClient ??= ref.read(sseClientFactoryProvider)();
    _sseClient!.connect(
      token: token,
      onOpen: () {
        if (!ref.mounted || !_isStarted || _isBackgrounded) return;
        state = state.copyWith(isRealtimeConnected: true);
        unawaited(syncAll(lightSync: false, notifyNew: false));
      },
      onEvent: (eventJson) {
        if (!ref.mounted || !_isStarted || _isBackgrounded) return;
        handleSseEvent(eventJson);
      },
      onError: (_) {
        if (!ref.mounted) return;
        state = state.copyWith(isRealtimeConnected: false);
      },
      onUnauthorized: () {
        if (!ref.mounted) return;
        unawaited(ref.read(authProvider.notifier).handleSessionExpired());
      },
    );
  }

  void _startPollingTimer() {
    _pollTimer?.cancel();
    if (!_isStarted || _isBackgrounded) return;
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (!_isStarted ||
          _isBackgrounded ||
          !ref.mounted ||
          state.isRealtimeConnected) {
        return;
      }
      unawaited(syncAll(lightSync: true, notifyNew: true));
    });
  }

  /// Synchronizes rooms, bookings, transactions, and (when not [lightSync]) staff & roles.
  Future<void> syncAll({
    bool lightSync = false,
    bool notifyNew = false,
    bool showSuccessToast = false,
    bool forceFollowUp = false,
  }) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) return;

    if (_isSyncInFlight) {
      if (forceFollowUp) {
        _pendingSyncAfterFlight = true;
      }
      return;
    }

    _isSyncInFlight = true;
    if (ref.mounted) {
      state = state.copyWith(isSyncing: true);
    }

    try {
      await Future.wait([
        ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        ref.read(bookingsProvider.notifier).refresh().catchError((_) {}),
        ref
            .read(transactionsProvider.notifier)
            .refresh()
            .catchError((_) {}),
        if (!lightSync)
          ref
              .read(adminContextProvider.notifier)
              .loadStaffAndRoles()
              .catchError((_) {}),
      ]);

      if (!ref.mounted) return;

      final bookings = ref.read(bookingsProvider).bookings;
      final transactions = ref.read(transactionsProvider).transactions;

      _processSyncedData(
        bookings: bookings,
        transactions: transactions,
        notifyNew: notifyNew,
      );

      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: DateTime.now(),
      );

      if (showSuccessToast) {
        _emitToast(
          title: AppL10n.tr('Đã đồng bộ dữ liệu', 'Data synced'),
          message: AppL10n.tr(
            'Danh sách phòng, đơn đặt phòng và sổ quỹ đã được cập nhật mới nhất.',
            'Rooms, bookings, and the financial ledger are up to date.',
          ),
          type: ToastType.info,
        );
      }
    } finally {
      _isSyncInFlight = false;
      if (ref.mounted && state.isSyncing) {
        state = state.copyWith(isSyncing: false);
      }
      if (_pendingSyncAfterFlight && ref.mounted && _isStarted) {
        _pendingSyncAfterFlight = false;
        unawaited(syncAll(lightSync: true, notifyNew: false));
      }
    }
  }

  /// Triggered by the user tapping manual refresh in AppBar, Drawer, or NotificationsSheet.
  Future<void> manualSync() {
    return syncAll(lightSync: false, notifyNew: true, showSuccessToast: true);
  }

  /// Processes a parsed JSON event from the SSE stream.
  void handleSseEvent(Map<String, dynamic> eventJson) {
    final mapped = NotificationEventMapper.mapSseEvent(eventJson);
    if (mapped == null) return;

    if (mapped.knownBookingId != null) {
      _knownBookingIds.add(mapped.knownBookingId!);
    }
    if (mapped.knownTxId != null) {
      _knownTxIds.add(mapped.knownTxId!);
    }

    if (mapped.notification != null) {
      _pushNotification(mapped.notification!);
    }

    final toast = mapped.toast;
    if (toast != null) {
      _emitToast(
        title: toast.title,
        message: toast.message,
        type: toast.type,
      );
    }

    if (mapped.needsSync) {
      unawaited(
        _syncRelatedData(
          rooms: mapped.syncRooms,
          bookings: mapped.syncBookings,
          transactions: mapped.syncTransactions,
          sagas: mapped.syncSagas,
          staffAndRoles: mapped.syncStaffAndRoles,
          customers: mapped.syncCustomers,
        ),
      );
    }
  }

  Future<void> _syncRelatedData({
    bool rooms = false,
    bool bookings = false,
    bool transactions = false,
    bool sagas = false,
    bool staffAndRoles = false,
    bool customers = false,
  }) async {
    if (!ref.mounted) return;
    if (_isSyncInFlight) {
      _pendingSyncAfterFlight = true;
      return;
    }

    final shouldSyncCustomers = customers &&
        (ref.read(customersProvider).hasLoaded ||
            ref.read(adminContextProvider).activeTabId ==
                AdminTabIds.customersManagement);

    _isSyncInFlight = true;
    try {
      await Future.wait([
        if (rooms) ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        if (bookings)
          ref.read(bookingsProvider.notifier).refresh().catchError((_) {}),
        if (transactions)
          ref
              .read(transactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
        if (sagas) ref.read(sagasProvider.notifier).refresh().catchError((_) {}),
        if (shouldSyncCustomers)
          ref
              .read(customersProvider.notifier)
              .loadCustomers(silent: true)
              .catchError((_) {}),
        if (staffAndRoles) ...[
          ref
              .read(adminContextProvider.notifier)
              .loadStaffAndRoles()
              .catchError((_) {}),
          ref
              .read(staffProvider.notifier)
              .loadStaff(force: true)
              .catchError((_) {}),
          ref
              .read(rolesProvider.notifier)
              .loadRoles(force: true)
              .catchError((_) {}),
        ],
      ]);
      if (!ref.mounted) return;

      if (bookings) {
        for (final b in ref.read(bookingsProvider).bookings) {
          if (b.id.isNotEmpty) _knownBookingIds.add(b.id);
        }
      }
      if (transactions) {
        for (final t in ref.read(transactionsProvider).transactions) {
          if (t.id.isNotEmpty) _knownTxIds.add(t.id);
        }
      }

      state = state.copyWith(lastSyncedAt: DateTime.now());
    } finally {
      _isSyncInFlight = false;
      if (_pendingSyncAfterFlight && ref.mounted && _isStarted) {
        _pendingSyncAfterFlight = false;
        unawaited(syncAll(lightSync: true, notifyNew: false));
      }
    }
  }

  void _processSyncedData({
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    required bool notifyNew,
  }) {
    final diff = NotificationEventMapper.computeSyncedDiff(
      bookings: bookings,
      transactions: transactions,
      knownBookingIds: _knownBookingIds,
      hasLoadedBookings: _hasLoadedBookings,
      knownTxIds: _knownTxIds,
      hasLoadedTxs: _hasLoadedTxs,
      hasSeededInitialNotifs: _hasSeededInitialNotifs,
      notifyNew: notifyNew,
    );

    for (final notif in diff.newNotifications) {
      _pushNotification(notif);
    }
    for (final toast in diff.toasts) {
      _emitToast(
        title: toast.title,
        message: toast.message,
        type: toast.type,
      );
    }

    _knownBookingIds
      ..clear()
      ..addAll(bookings.map((b) => b.id).where((id) => id.isNotEmpty));
    _hasLoadedBookings = true;

    _knownTxIds
      ..clear()
      ..addAll(transactions.map((t) => t.id).where((id) => id.isNotEmpty));
    _hasLoadedTxs = true;

    if (!_hasSeededInitialNotifs) {
      _hasSeededInitialNotifs = true;
      if (diff.initialSeed.isNotEmpty) {
        state = state.copyWith(
          notifications: NotificationEventMapper.mergeInitialSeed(
            current: state.notifications,
            initial: diff.initialSeed,
            readIds: state.readNotificationIds,
            maxNotifications: maxNotifications,
          ),
        );
      }
    }
  }

  void _pushNotification(NotificationModel notif) {
    if (notif.id.trim().isEmpty || !ref.mounted) return;

    final isAlreadyRead = state.readNotificationIds.contains(notif.id);
    final resolved = notif.copyWith(isRead: isAlreadyRead);
    final updated = NotificationEventMapper.upsertNotification(
      current: state.notifications,
      resolved: resolved,
      maxNotifications: maxNotifications,
    );

    state = state.copyWith(
      notifications: updated,
      bellShakeTick:
          isAlreadyRead ? state.bellShakeTick : state.bellShakeTick + 1,
    );
  }

  /// Marks a single notification as read and persists to `SharedPreferences`.
  Future<void> markAsRead(String notificationId) async {
    final cleaned = notificationId.trim();
    if (cleaned.isEmpty || !ref.mounted) return;

    final nextReadIds = Set<String>.unmodifiable(
      <String>{...state.readNotificationIds, cleaned},
    );
    state = state.copyWith(
      readNotificationIds: nextReadIds,
      notifications: NotificationEventMapper.applyReadFlags(
        state.notifications,
        nextReadIds,
      ),
    );
    await ref
        .read(prefsServiceProvider)
        .saveReadNotificationIds(nextReadIds.toList(growable: false));
  }

  /// Marks all current notifications as read and persists to `SharedPreferences`.
  Future<void> markAllAsRead() async {
    if (!ref.mounted) return;

    final nextReadIds = Set<String>.unmodifiable(<String>{
      ...state.readNotificationIds,
      for (final n in state.notifications)
        if (n.id.trim().isNotEmpty) n.id,
    });
    state = state.copyWith(
      readNotificationIds: nextReadIds,
      notifications: NotificationEventMapper.applyReadFlags(
        state.notifications,
        nextReadIds,
      ),
    );
    await ref
        .read(prefsServiceProvider)
        .saveReadNotificationIds(nextReadIds.toList(growable: false));
  }

  void _emitToast({
    required String title,
    required String message,
    required ToastType type,
  }) {
    if (!ref.mounted) return;
    _toastSeq++;
    state = state.copyWith(
      latestToast: AdminToastEvent(
        seq: _toastSeq,
        title: title,
        message: message,
        type: type,
      ),
    );
  }

  void _resetTracking() {
    _knownBookingIds.clear();
    _hasLoadedBookings = false;
    _knownTxIds.clear();
    _hasLoadedTxs = false;
    _hasSeededInitialNotifs = false;
    _pendingSyncAfterFlight = false;
  }
}

/// Primary Riverpod provider for Admin realtime notifications & polling sync.
final adminNotificationsProvider =
    NotifierProvider<AdminNotificationsNotifier, AdminNotificationsState>(
  AdminNotificationsNotifier.new,
);
