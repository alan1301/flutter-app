import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Toast payload generated from an SSE or polling notification event.
@immutable
class NotificationToastPayload {
  const NotificationToastPayload({
    required this.title,
    required this.message,
    required this.type,
  });

  final String title;
  final String message;
  final ToastType type;
}

/// Result of mapping a raw SSE JSON payload to notification, toast, and sync flags.
@immutable
class MappedSseEvent {
  const MappedSseEvent({
    this.notification,
    this.knownBookingId,
    this.knownTxId,
    this.toast,
    this.syncRooms = false,
    this.syncBookings = false,
    this.syncTransactions = false,
    this.syncSagas = false,
    this.syncStaffAndRoles = false,
    this.syncCustomers = false,
  });

  final NotificationModel? notification;
  final String? knownBookingId;
  final String? knownTxId;
  final NotificationToastPayload? toast;
  final bool syncRooms;
  final bool syncBookings;
  final bool syncTransactions;
  final bool syncSagas;
  final bool syncStaffAndRoles;
  final bool syncCustomers;

  bool get needsSync =>
      syncRooms ||
      syncBookings ||
      syncTransactions ||
      syncSagas ||
      syncStaffAndRoles ||
      syncCustomers;
}

/// Diff output computed when reconciling polled bookings and transactions.
@immutable
class SyncedNotificationsDiff {
  const SyncedNotificationsDiff({
    required this.newNotifications,
    required this.toasts,
    required this.initialSeed,
  });

  final List<NotificationModel> newNotifications;
  final List<NotificationToastPayload> toasts;
  final List<NotificationModel> initialSeed;
}

/// Pure mappers and diff helpers for admin realtime and fallback notifications.
abstract final class NotificationEventMapper {
  /// Maps a raw SSE event JSON map to a [MappedSseEvent], or `null` if ignored.
  static MappedSseEvent? mapSseEvent(Map<String, dynamic> eventJson) {
    final type = eventJson['type']?.toString().trim() ?? '';
    if (type.isEmpty || type == NotificationEventType.connected) {
      return null;
    }

    if (type == NotificationEventType.customerUpdated) {
      return const MappedSseEvent(
        notification: null,
        toast: null,
        syncCustomers: true,
      );
    }

    final notif = NotificationModel.fromSseEvent(eventJson);
    final rawData = notif.data;
    final entityId = rawData['id']?.toString().trim() ?? '';
    final nonEmptyEntityId = entityId.isNotEmpty ? entityId : null;

    switch (type) {
      case NotificationEventType.bookingCreated:
        final customer = rawData['customerName']?.toString() ?? '';
        final roomId = rawData['roomId']?.toString() ?? '';
        return MappedSseEvent(
          notification: notif,
          knownBookingId: nonEmptyEntityId,
          toast: NotificationToastPayload(
            title: AppL10n.tr('Có đơn đặt phòng mới!', 'New booking!'),
            message: AppL10n.tr(
              'Khách $customer vừa đặt Phòng $roomId${entityId.isNotEmpty ? ' ($entityId)' : ''}.',
              '$customer just booked Room $roomId${entityId.isNotEmpty ? ' ($entityId)' : ''}.',
            ),
            type: ToastType.info,
          ),
          syncBookings: true,
          syncRooms: true,
          syncCustomers: true,
        );

      case NotificationEventType.bookingHeld:
        return MappedSseEvent(
          notification: notif,
          knownBookingId: nonEmptyEntityId,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.info,
          ),
          syncBookings: true,
          syncRooms: true,
        );

      case NotificationEventType.bookingExpired:
        return MappedSseEvent(
          notification: notif,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.warning,
          ),
          syncBookings: true,
          syncRooms: true,
        );

      case NotificationEventType.sagaCompensated:
        return MappedSseEvent(
          notification: notif,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.warning,
          ),
          syncBookings: true,
          syncRooms: true,
          syncSagas: false,
        );

      case NotificationEventType.transactionCreated:
        final status = rawData['status']?.toString() ?? '';
        final isPending = status == TransactionStatus.pendingConfirmation;
        NotificationToastPayload? toast;
        if (isPending) {
          final customer = rawData['customerName']?.toString() ?? 'Khách';
          final amount = (rawData['amount'] as num?)?.toDouble() ?? 0;
          toast = NotificationToastPayload(
            title: AppL10n.tr(
              'Có giao dịch VietQR chờ duyệt!',
              'VietQR transfer pending approval!',
            ),
            message: AppL10n.tr(
              '$customer vừa báo chuyển ${CurrencyFormatter.formatVND(amount)}.',
              '$customer reported a transfer of ${CurrencyFormatter.formatVND(amount)}.',
            ),
            type: ToastType.info,
          );
        }
        return MappedSseEvent(
          notification: notif,
          knownTxId: nonEmptyEntityId,
          toast: toast,
          syncTransactions: true,
          syncBookings: true,
        );

      case NotificationEventType.bookingUpdated:
        return MappedSseEvent(
          notification: notif,
          knownBookingId: nonEmptyEntityId,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.info,
          ),
          syncBookings: true,
          syncRooms: true,
          syncCustomers: true,
        );

      case NotificationEventType.transactionConfirmed:
        return MappedSseEvent(
          notification: notif,
          knownTxId: nonEmptyEntityId,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.success,
          ),
          syncTransactions: true,
          syncBookings: true,
        );

      case NotificationEventType.roomUpdated:
      case NotificationEventType.roomDeleted:
        return MappedSseEvent(
          notification: notif,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.info,
          ),
          syncRooms: true,
        );

      case NotificationEventType.bookingDeleted:
        return MappedSseEvent(
          notification: notif,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.info,
          ),
          syncBookings: true,
          syncRooms: true,
        );

      case NotificationEventType.rolesUpdated:
      case NotificationEventType.staffUpdated:
      case NotificationEventType.staffDeleted:
        return MappedSseEvent(
          notification: notif,
          toast: NotificationToastPayload(
            title: notif.title,
            message: notif.message,
            type: ToastType.info,
          ),
          syncStaffAndRoles: true,
        );

      case NotificationEventType.customerUpdated:
        return const MappedSseEvent(
          notification: null,
          toast: null,
          syncCustomers: true,
        );

      default:
        return MappedSseEvent(notification: notif);
    }
  }

  /// Creates a notification representing a pending check-in booking.
  static NotificationModel bookingPendingNotification(
    BookingModel b, {
    bool isSeed = false,
  }) {
    return NotificationModel(
      id: 'bk-pending-${b.id}',
      type: NotificationEventType.bookingCreated,
      title: isSeed
          ? AppL10n.tr('Đơn đang chờ check-in', 'Pending check-in')
          : AppL10n.tr('Đơn đặt phòng mới', 'New booking'),
      message: isSeed
          ? AppL10n.tr(
              '${b.customerName} • Phòng ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}',
              '${b.customerName} • Room ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}',
            )
          : AppL10n.tr(
              'Khách ${b.customerName} đặt Phòng ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}',
              '${b.customerName} booked Room ${b.roomId} (${b.id}) • ${CurrencyFormatter.formatVND(b.totalAmount)}',
            ),
      category: 'booking',
      targetTab: AdminTabIds.bookingsManagement,
      icon: 'calendar_check',
      timestamp: b.createdAtInstant ??
          DateTime.tryParse(b.createdAt ?? '') ??
          DateTime.now().toUtc(),
      data: b.toJson(),
    );
  }

  /// Creates a notification representing a pending VietQR transaction.
  static NotificationModel txPendingNotification(TransactionModel t) {
    return NotificationModel(
      id: 'tx-pending-${t.id}',
      type: NotificationEventType.transactionCreated,
      title: AppL10n.tr(
        'Chuyển khoản VietQR chờ duyệt',
        'VietQR transfer awaiting approval',
      ),
      message:
          '${t.customerName} • ${CurrencyFormatter.formatVND(t.amount)} (${t.bookingId ?? t.id})',
      category: 'payment',
      targetTab: AdminTabIds.financialLedger,
      icon: 'qrcode',
      timestamp: t.createdAtInstant ?? DateTime.now().toUtc(),
      data: t.toJson(),
    );
  }

  /// Computes newly discovered notifications, summary toasts, and initial seed items.
  static SyncedNotificationsDiff computeSyncedDiff({
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    required Set<String> knownBookingIds,
    required bool hasLoadedBookings,
    required Set<String> knownTxIds,
    required bool hasLoadedTxs,
    required bool hasSeededInitialNotifs,
    required bool notifyNew,
  }) {
    final newNotifications = <NotificationModel>[];
    final toasts = <NotificationToastPayload>[];
    final initialSeed = <NotificationModel>[];

    if (notifyNew && hasLoadedBookings) {
      final newPending = bookings
          .where(
            (b) =>
                b.id.isNotEmpty &&
                !knownBookingIds.contains(b.id) &&
                b.status == BookingStatus.pendingCheckIn,
          )
          .toList(growable: false);

      for (final b in newPending) {
        newNotifications.add(bookingPendingNotification(b));
      }
      if (newPending.length == 1) {
        final b = newPending.first;
        toasts.add(
          NotificationToastPayload(
            title: AppL10n.tr('Có đơn đặt phòng mới!', 'New booking!'),
            message: AppL10n.tr(
              'Khách ${b.customerName} vừa đặt Phòng ${b.roomId} (${b.id}).',
              '${b.customerName} just booked Room ${b.roomId} (${b.id}).',
            ),
            type: ToastType.info,
          ),
        );
      } else if (newPending.length > 1) {
        toasts.add(
          NotificationToastPayload(
            title: AppL10n.tr('Có đơn đặt phòng mới!', 'New bookings!'),
            message: AppL10n.tr(
              'Có ${newPending.length} đơn đặt phòng mới đang chờ check-in.',
              '${newPending.length} new bookings awaiting check-in.',
            ),
            type: ToastType.info,
          ),
        );
      }
    }

    if (notifyNew && hasLoadedTxs) {
      final newPendingTxs = transactions
          .where(
            (t) =>
                t.id.isNotEmpty &&
                !knownTxIds.contains(t.id) &&
                t.status == TransactionStatus.pendingConfirmation,
          )
          .toList(growable: false);

      for (final t in newPendingTxs) {
        newNotifications.add(txPendingNotification(t));
      }
      if (newPendingTxs.length == 1) {
        final t = newPendingTxs.first;
        toasts.add(
          NotificationToastPayload(
            title: AppL10n.tr(
              'Có giao dịch VietQR chờ duyệt!',
              'VietQR transfer awaiting approval!',
            ),
            message: AppL10n.tr(
              '${t.customerName} vừa báo chuyển ${CurrencyFormatter.formatVND(t.amount)}.',
              '${t.customerName} reported a transfer of ${CurrencyFormatter.formatVND(t.amount)}.',
            ),
            type: ToastType.info,
          ),
        );
      } else if (newPendingTxs.length > 1) {
        toasts.add(
          NotificationToastPayload(
            title: AppL10n.tr(
              'Có giao dịch VietQR chờ duyệt!',
              'VietQR transfers awaiting approval!',
            ),
            message: AppL10n.tr(
              'Có ${newPendingTxs.length} giao dịch VietQR mới đang chờ xác nhận.',
              '${newPendingTxs.length} new VietQR transfers awaiting confirmation.',
            ),
            type: ToastType.info,
          ),
        );
      }
    }

    if (!hasSeededInitialNotifs) {
      for (final t in transactions
          .where((t) =>
              t.id.isNotEmpty &&
              t.status == TransactionStatus.pendingConfirmation)
          .take(15)) {
        initialSeed.add(txPendingNotification(t));
      }

      for (final b in bookings
          .where((b) =>
              b.id.isNotEmpty && b.status == BookingStatus.pendingCheckIn)
          .take(20)) {
        initialSeed.add(bookingPendingNotification(b, isSeed: true));
      }
    }

    return SyncedNotificationsDiff(
      newNotifications: newNotifications,
      toasts: toasts,
      initialSeed: initialSeed,
    );
  }

  /// Applies read state flags to every notification in [list].
  static List<NotificationModel> applyReadFlags(
    List<NotificationModel> list,
    Set<String> readIds,
  ) {
    return List<NotificationModel>.unmodifiable(
      list.map((n) => n.copyWith(isRead: readIds.contains(n.id))),
    );
  }

  /// Merges initial seed notifications after existing notifications without duplicates.
  static List<NotificationModel> mergeInitialSeed({
    required List<NotificationModel> current,
    required List<NotificationModel> initial,
    required Set<String> readIds,
    required int maxNotifications,
  }) {
    final existingIds = current.map((e) => e.id).toSet();
    final combined = [
      ...current,
      ...initial.where((item) => !existingIds.contains(item.id)),
    ];
    final capped = combined.length > maxNotifications
        ? combined.sublist(0, maxNotifications)
        : combined;
    return applyReadFlags(capped, readIds);
  }

  /// Prepends [resolved] or replaces an existing item with the same ID, capped at [maxNotifications].
  static List<NotificationModel> upsertNotification({
    required List<NotificationModel> current,
    required NotificationModel resolved,
    required int maxNotifications,
  }) {
    final exists = current.any((item) => item.id == resolved.id);
    if (exists) {
      return List<NotificationModel>.unmodifiable([
        for (final item in current)
          if (item.id == resolved.id) resolved else item,
      ]);
    }
    final prepended = [resolved, ...current];
    final capped = prepended.length > maxNotifications
        ? prepended.sublist(0, maxNotifications)
        : prepended;
    return List<NotificationModel>.unmodifiable(capped);
  }
}
