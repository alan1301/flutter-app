import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';

/// Ephemeral toast event emitted by `AdminNotificationsNotifier` for the active UI shell.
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
