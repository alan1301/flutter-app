import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/data/admin_transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Ephemeral toast event emitted by [AdminNotificationsNotifier] for the active UI shell.
@immutable
class AdminToastEvent {
  const AdminToastEvent({
    required this.seq,
    required this.title,
    required this.message,
    required this.type,
  });

  final int seq;
  final String title;
  final String message;
  final ToastType type;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminToastEvent &&
        other.seq == seq &&
        other.title == title &&
        other.message == message &&
        other.type == type;
  }

  @override
  int get hashCode => Object.hash(seq, title, message, type);
}

/// Immutable state for the Admin Realtime Notification Center & 8s fallback sync loop.
@immutable
class AdminNotificationsState {
  const AdminNotificationsState({
    this.notifications = const [],
    this.readNotificationIds = const {},
    this.isRealtimeConnected = false,
    this.isSyncing = false,
    this.lastSyncedAt,
    this.bellShakeTick = 0,
    this.latestToast,
  });

  final List<NotificationModel> notifications;
  final Set<String> readNotificationIds;
  final bool isRealtimeConnected;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final int bellShakeTick;
  final AdminToastEvent? latestToast;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  AdminNotificationsState copyWith({
    List<NotificationModel>? notifications,
    Set<String>? readNotificationIds,
    bool? isRealtimeConnected,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    int? bellShakeTick,
    AdminToastEvent? latestToast,
    bool clearLatestToast = false,
  }) {
    return AdminNotificationsState(
      notifications: notifications ?? this.notifications,
      readNotificationIds: readNotificationIds ?? this.readNotificationIds,
      isRealtimeConnected: isRealtimeConnected ?? this.isRealtimeConnected,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
      bellShakeTick: bellShakeTick ?? this.bellShakeTick,
      latestToast:
          clearLatestToast ? null : (latestToast ?? this.latestToast),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminNotificationsState &&
        listEquals(other.notifications, notifications) &&
        setEquals(other.readNotificationIds, readNotificationIds) &&
        other.isRealtimeConnected == isRealtimeConnected &&
        other.isSyncing == isSyncing &&
        other.lastSyncedAt == lastSyncedAt &&
        other.bellShakeTick == bellShakeTick &&
        other.latestToast == latestToast;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(notifications),
        Object.hashAllUnordered(readNotificationIds),
        isRealtimeConnected,
        isSyncing,
        lastSyncedAt,
        bellShakeTick,
        latestToast,
      );
}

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
      notifications: _applyReadFlags(state.notifications, readSet),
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
            .read(adminTransactionsProvider.notifier)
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
      final transactions = ref.read(adminTransactionsProvider).transactions;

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
          title: 'Đã đồng bộ dữ liệu',
          message:
              'Danh sách phòng, đơn đặt phòng và sổ quỹ đã được cập nhật mới nhất.',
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
    final type = eventJson['type']?.toString().trim() ?? '';
    if (type.isEmpty || type == NotificationEventType.connected) {
      return;
    }

    final notif = NotificationModel.fromSseEvent(eventJson);
    final rawData = notif.data;
    final entityId = rawData['id']?.toString().trim() ?? '';

    switch (type) {
      case NotificationEventType.bookingCreated:
        if (entityId.isNotEmpty) {
          _knownBookingIds.add(entityId);
        }
        _pushNotification(notif);
        final customer = rawData['customerName']?.toString() ?? '';
        final roomId = rawData['roomId']?.toString() ?? '';
        _emitToast(
          title: 'Có đơn đặt phòng mới!',
          message:
              'Khách $customer vừa đặt Phòng $roomId${entityId.isNotEmpty ? ' ($entityId)' : ''}.',
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true));
        break;

      case NotificationEventType.bookingHeld:
        if (entityId.isNotEmpty) {
          _knownBookingIds.add(entityId);
        }
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true));
        break;

      case NotificationEventType.bookingExpired:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.warning,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true));
        break;

      case NotificationEventType.sagaCompensated:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.warning,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true, sagas: true));
        break;

      case NotificationEventType.transactionCreated:
        if (entityId.isNotEmpty) {
          _knownTxIds.add(entityId);
        }
        final status = rawData['status']?.toString() ?? '';
        final isPending = status == TransactionStatus.pendingConfirmation;
        _pushNotification(notif);
        if (isPending) {
          final customer = rawData['customerName']?.toString() ?? 'Khách';
          final amount = (rawData['amount'] as num?)?.toDouble() ?? 0;
          _emitToast(
            title: 'Có giao dịch VietQR chờ duyệt!',
            message:
                '$customer vừa báo chuyển ${CurrencyFormatter.formatVND(amount)}.',
            type: ToastType.info,
          );
        }
        unawaited(_syncRelatedData(transactions: true, bookings: true));
        break;

      case NotificationEventType.bookingUpdated:
        if (entityId.isNotEmpty) {
          _knownBookingIds.add(entityId);
        }
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true));
        break;

      case NotificationEventType.transactionConfirmed:
        if (entityId.isNotEmpty) {
          _knownTxIds.add(entityId);
        }
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.success,
        );
        unawaited(_syncRelatedData(transactions: true, bookings: true));
        break;

      case NotificationEventType.roomUpdated:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(rooms: true));
        break;

      case NotificationEventType.roomDeleted:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(rooms: true));
        break;

      case NotificationEventType.bookingDeleted:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(bookings: true, rooms: true));
        break;

      case NotificationEventType.rolesUpdated:
      case NotificationEventType.staffUpdated:
      case NotificationEventType.staffDeleted:
        _pushNotification(notif);
        _emitToast(
          title: notif.title,
          message: notif.message,
          type: ToastType.info,
        );
        unawaited(_syncRelatedData(staffAndRoles: true));
        break;

      default:
        _pushNotification(notif);
        break;
    }
  }

  Future<void> _syncRelatedData({
    bool rooms = false,
    bool bookings = false,
    bool transactions = false,
    bool sagas = false,
    bool staffAndRoles = false,
  }) async {
    if (!ref.mounted) return;
    if (_isSyncInFlight) {
      _pendingSyncAfterFlight = true;
      return;
    }

    _isSyncInFlight = true;
    try {
      await Future.wait([
        if (rooms) ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        if (bookings)
          ref.read(bookingsProvider.notifier).refresh().catchError((_) {}),
        if (transactions)
          ref
              .read(adminTransactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
        if (sagas) ref.read(sagasProvider.notifier).refresh().catchError((_) {}),
        if (staffAndRoles) ...[
          ref
              .read(adminContextProvider.notifier)
              .loadStaffAndRoles()
              .catchError((_) {}),
          ref.read(staffProvider.notifier).loadStaff(force: true).catchError((_) {}),
          ref.read(rolesProvider.notifier).loadRoles(force: true).catchError((_) {}),
        ],
      ]);
      if (!ref.mounted) return;

      if (bookings) {
        for (final b in ref.read(bookingsProvider).bookings) {
          if (b.id.isNotEmpty) _knownBookingIds.add(b.id);
        }
      }
      if (transactions) {
        for (final t in ref.read(adminTransactionsProvider).transactions) {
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
    if (notifyNew && _hasLoadedBookings) {
      final newPending = bookings
          .where(
            (b) =>
                b.id.isNotEmpty &&
                !_knownBookingIds.contains(b.id) &&
                b.status == BookingStatus.pendingCheckIn,
          )
          .toList(growable: false);

      for (final b in newPending) {
        _pushNotification(_bookingPendingNotification(b));
      }
      if (newPending.length == 1) {
        final b = newPending.first;
        _emitToast(
          title: 'Có đơn đặt phòng mới!',
          message:
              'Khách ${b.customerName} vừa đặt Phòng ${b.roomId} (${b.id}).',
          type: ToastType.info,
        );
      } else if (newPending.length > 1) {
        _emitToast(
          title: 'Có đơn đặt phòng mới!',
          message:
              'Có ${newPending.length} đơn đặt phòng mới đang chờ check-in.',
          type: ToastType.info,
        );
      }
    }

    _knownBookingIds
      ..clear()
      ..addAll(bookings.map((b) => b.id).where((id) => id.isNotEmpty));
    _hasLoadedBookings = true;

    if (notifyNew && _hasLoadedTxs) {
      final newPendingTxs = transactions
          .where(
            (t) =>
                t.id.isNotEmpty &&
                !_knownTxIds.contains(t.id) &&
                t.status == TransactionStatus.pendingConfirmation,
          )
          .toList(growable: false);

      for (final t in newPendingTxs) {
        _pushNotification(_txPendingNotification(t));
      }
      if (newPendingTxs.length == 1) {
        final t = newPendingTxs.first;
        _emitToast(
          title: 'Có giao dịch VietQR chờ duyệt!',
          message:
              '${t.customerName} vừa báo chuyển ${CurrencyFormatter.formatVND(t.amount)}.',
          type: ToastType.info,
        );
      } else if (newPendingTxs.length > 1) {
        _emitToast(
          title: 'Có giao dịch VietQR chờ duyệt!',
          message:
              'Có ${newPendingTxs.length} giao dịch VietQR mới đang chờ xác nhận.',
          type: ToastType.info,
        );
      }
    }

    _knownTxIds
      ..clear()
      ..addAll(transactions.map((t) => t.id).where((id) => id.isNotEmpty));
    _hasLoadedTxs = true;

    if (!_hasSeededInitialNotifs) {
      _hasSeededInitialNotifs = true;
      final initial = <NotificationModel>[];

      for (final t in transactions
          .where((t) =>
              t.id.isNotEmpty &&
              t.status == TransactionStatus.pendingConfirmation)
          .take(15)) {
        initial.add(_txPendingNotification(t));
      }

      for (final b in bookings
          .where((b) =>
              b.id.isNotEmpty && b.status == BookingStatus.pendingCheckIn)
          .take(20)) {
        initial.add(_bookingPendingNotification(b, isSeed: true));
      }

      if (initial.isNotEmpty) {
        final existingIds = state.notifications.map((e) => e.id).toSet();
        final combined = [
          ...state.notifications,
          ...initial.where((item) => !existingIds.contains(item.id)),
        ];
        final capped = combined.length > maxNotifications
            ? combined.sublist(0, maxNotifications)
            : combined;
        state = state.copyWith(
          notifications: _applyReadFlags(capped, state.readNotificationIds),
        );
      }
    }
  }

  NotificationModel _bookingPendingNotification(
    BookingModel b, {
    bool isSeed = false,
  }) {
    return NotificationModel(
      id: 'bk-pending-${b.id}',
      type: NotificationEventType.bookingCreated,
      title: isSeed ? 'Đơn đang chờ check-in' : 'Đơn đặt phòng mới',
      message: isSeed
          ? '${b.customerName} • Phòng ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}'
          : 'Khách ${b.customerName} đặt Phòng ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}',
      category: 'booking',
      targetTab: AdminTabIds.bookingsManagement,
      icon: 'calendar_check',
      timestamp: b.createdAtInstant ??
          DateTime.tryParse(b.createdAt ?? '') ??
          DateTime.now().toUtc(),
      data: b.toJson(),
    );
  }

  NotificationModel _txPendingNotification(TransactionModel t) {
    return NotificationModel(
      id: 'tx-pending-${t.id}',
      type: NotificationEventType.transactionCreated,
      title: 'Chuyển khoản VietQR chờ duyệt',
      message:
          '${t.customerName} • ${CurrencyFormatter.formatVND(t.amount)} (${t.bookingId ?? t.id})',
      category: 'payment',
      targetTab: AdminTabIds.financialLedger,
      icon: 'qrcode',
      timestamp: t.createdAtInstant ?? DateTime.now().toUtc(),
      data: t.toJson(),
    );
  }

  void _pushNotification(NotificationModel notif) {
    if (notif.id.trim().isEmpty || !ref.mounted) return;

    final isAlreadyRead = state.readNotificationIds.contains(notif.id);
    final resolved = notif.copyWith(isRead: isAlreadyRead);

    final current = state.notifications;
    final exists = current.any((item) => item.id == resolved.id);
    final List<NotificationModel> updated;
    if (exists) {
      updated = [
        for (final item in current)
          if (item.id == resolved.id) resolved else item,
      ];
    } else {
      final prepended = [resolved, ...current];
      updated = prepended.length > maxNotifications
          ? prepended.sublist(0, maxNotifications)
          : prepended;
    }

    state = state.copyWith(
      notifications: List<NotificationModel>.unmodifiable(updated),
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
      notifications: _applyReadFlags(state.notifications, nextReadIds),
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
      notifications: _applyReadFlags(state.notifications, nextReadIds),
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

  List<NotificationModel> _applyReadFlags(
    List<NotificationModel> list,
    Set<String> readIds,
  ) {
    return List<NotificationModel>.unmodifiable(
      list.map((n) => n.copyWith(isRead: readIds.contains(n.id))),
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
