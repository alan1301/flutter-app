import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Realtime SSE event types for booking, transaction, and room updates.
abstract final class NotificationEventType {
  static const String connected = 'CONNECTED';
  static const String bookingCreated = 'BOOKING_CREATED';
  static const String bookingHeld = 'BOOKING_HELD';
  static const String bookingExpired = 'BOOKING_EXPIRED';
  static const String bookingUpdated = 'BOOKING_UPDATED';
  static const String transactionCreated = 'TRANSACTION_CREATED';
  static const String transactionConfirmed = 'TRANSACTION_CONFIRMED';
  static const String roomUpdated = 'ROOM_UPDATED';
  static const String roomDeleted = 'ROOM_DELETED';
  static const String bookingDeleted = 'BOOKING_DELETED';
  static const String rolesUpdated = 'ROLES_UPDATED';
  static const String staffUpdated = 'STAFF_UPDATED';
  static const String staffDeleted = 'STAFF_DELETED';
  static const String sagaCompensated = 'SAGA_COMPENSATED';
  static const String customerUpdated = 'CUSTOMER_UPDATED';
}

/// Notification model used by the SSE stream and admin notification bell.
class NotificationModel {
  const NotificationModel({
    required this.id,
    this.eventId,
    required this.type,
    required this.title,
    required this.message,
    this.category = 'system',
    this.targetTab,
    this.icon,
    required this.timestamp,
    this.data = const {},
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: JsonHelpers.parseString(json['id']),
      eventId: JsonHelpers.parseNullableString(json['eventId']),
      type: JsonHelpers.parseString(json['type']),
      title: JsonHelpers.parseString(json['title']),
      message: JsonHelpers.parseString(json['message']),
      category: JsonHelpers.parseString(json['category'], fallback: 'system'),
      targetTab: JsonHelpers.parseNullableString(json['targetTab']),
      icon: JsonHelpers.parseNullableString(json['icon']),
      timestamp:
          JsonHelpers.parseDateTime(json['timestamp']) ?? DateTime.now().toUtc(),
      data: JsonHelpers.parseDynamicMap(json['data']),
      isRead: JsonHelpers.parseBool(json['isRead']),
    );
  }

  /// Parses raw SSE event payload `{eventId, type, timestamp, data}` from backend.
  factory NotificationModel.fromSseEvent(Map<String, dynamic> eventJson) {
    final eventId = JsonHelpers.parseNullableString(eventJson['eventId']);
    final type = JsonHelpers.parseString(eventJson['type']);
    final timestamp =
        JsonHelpers.parseDateTime(eventJson['timestamp']) ?? DateTime.now().toUtc();
    final data = JsonHelpers.parseDynamicMap(eventJson['data']);

    final entityId = JsonHelpers.parseString(data['id']);
    final fallbackId = eventId ?? '${type}_${timestamp.millisecondsSinceEpoch}';

    switch (type) {
      case NotificationEventType.bookingCreated:
        final customerName = JsonHelpers.parseString(
          data['customerName'],
          fallback: 'Khách',
        );
        final roomId = JsonHelpers.parseString(data['roomId']);
        final totalAmount = JsonHelpers.parseDouble(data['totalAmount']);
        return NotificationModel(
          id: entityId.isNotEmpty ? 'bk-pending-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đơn đặt phòng mới',
          message:
              'Khách $customerName đặt Phòng $roomId ($entityId) • ${CurrencyFormatter.formatVND(totalAmount)}',
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'calendar_check',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.bookingHeld:
        final customerName = JsonHelpers.parseString(
          data['customerName'],
          fallback: 'Khách',
        );
        final roomId = JsonHelpers.parseString(data['roomId']);
        final totalAmount = JsonHelpers.parseDouble(data['totalAmount']);
        return NotificationModel(
          id: entityId.isNotEmpty ? 'bk-held-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đang giữ chỗ VietQR',
          message:
              'Khách $customerName đang giữ Phòng $roomId ($entityId) • ${CurrencyFormatter.formatVND(totalAmount)}',
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'qrcode',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.bookingExpired:
        final customerName = JsonHelpers.parseString(
          data['customerName'],
          fallback: 'Khách',
        );
        final roomId = JsonHelpers.parseString(data['roomId']);
        return NotificationModel(
          id: entityId.isNotEmpty ? 'bk-exp-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Hết hạn giữ chỗ VietQR',
          message:
              'Đơn $entityId (Phòng $roomId - $customerName) đã tự động hủy & mở lại phòng.',
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'timer_off',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.sagaCompensated:
        final bookingId = JsonHelpers.parseString(data['bookingId']);
        final roomId = JsonHelpers.parseString(data['roomId']);
        final friendlyMessage = bookingId.isNotEmpty
            ? 'Đơn $bookingId (Phòng $roomId) đã được tự động hoàn tác và mở lại phòng.'
            : 'Phòng $roomId đã được tự động giải phóng sau khi hủy giữ chỗ.';
        return NotificationModel(
          id: entityId.isNotEmpty ? 'saga-comp-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đã tự động hoàn tác giữ chỗ',
          message: friendlyMessage,
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'sync_problem',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.transactionCreated:
        final status = JsonHelpers.parseString(data['status']);
        final isPending = status == TransactionStatus.pendingConfirmation;
        final customerName = JsonHelpers.parseString(
          data['customerName'],
          fallback: 'Khách',
        );
        final amount = JsonHelpers.parseDouble(data['amount']);
        final method = JsonHelpers.parseString(
          data['method'],
          fallback: PaymentMethod.vietQr,
        );
        final idPrefix = isPending ? 'tx-pending-' : 'tx-new-';
        return NotificationModel(
          id: entityId.isNotEmpty ? '$idPrefix$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: isPending
              ? 'Chuyển khoản VietQR chờ duyệt'
              : 'Giao dịch thu tiền mới',
          message:
              '$customerName • ${CurrencyFormatter.formatVND(amount)} ($method)',
          category: 'payment',
          targetTab: AdminTabIds.financialLedger,
          icon: isPending ? 'qrcode' : 'payments',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.bookingUpdated:
        final roomId = JsonHelpers.parseString(data['roomId']);
        final customerName = JsonHelpers.parseString(data['customerName']);
        final status = JsonHelpers.parseString(data['status']);
        final suffix = eventId ?? timestamp.millisecondsSinceEpoch.toString();
        return NotificationModel(
          id: entityId.isNotEmpty
              ? 'bk-upd-$entityId-$status-$suffix'
              : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Cập nhật trạng thái đơn',
          message:
              'Đơn $entityId (Phòng $roomId - $customerName) → $status',
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'bell',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.transactionConfirmed:
        final customerName = JsonHelpers.parseString(data['customerName']);
        final amount = JsonHelpers.parseDouble(data['amount']);
        return NotificationModel(
          id: entityId.isNotEmpty ? 'tx-conf-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đã xác nhận nhận tiền cọc',
          message:
              'Giao dịch $entityId ($customerName • ${CurrencyFormatter.formatVND(amount)}) đã hoàn tất.',
          category: 'payment',
          targetTab: AdminTabIds.financialLedger,
          icon: 'check_circle',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.roomUpdated:
        final roomName = JsonHelpers.parseString(data['name']);
        final status = JsonHelpers.parseString(data['status']);
        final suffix = eventId ?? timestamp.millisecondsSinceEpoch.toString();
        final roomLabel =
            roomName.isNotEmpty ? 'Phòng $entityId ($roomName)' : 'Phòng $entityId';
        return NotificationModel(
          id: entityId.isNotEmpty ? 'room-upd-$entityId-$suffix' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Cập nhật trạng thái phòng',
          message: '$roomLabel → $status',
          category: 'room',
          targetTab: AdminTabIds.roomsManagement,
          icon: 'meeting_room',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.roomDeleted:
        return NotificationModel(
          id: entityId.isNotEmpty ? 'room-del-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đã xóa phòng',
          message: 'Phòng $entityId đã được xóa khỏi hệ thống.',
          category: 'room',
          targetTab: AdminTabIds.roomsManagement,
          icon: 'meeting_room',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.bookingDeleted:
        return NotificationModel(
          id: entityId.isNotEmpty ? 'bk-del-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đã xóa đơn đặt phòng',
          message: 'Đơn đặt phòng $entityId đã được xóa.',
          category: 'booking',
          targetTab: AdminTabIds.bookingsManagement,
          icon: 'bell',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.rolesUpdated:
        final roleName = JsonHelpers.parseString(
          data['name'],
          fallback: entityId,
        );
        final suffix = eventId ?? timestamp.millisecondsSinceEpoch.toString();
        return NotificationModel(
          id: 'role-upd-${entityId.isNotEmpty ? entityId : suffix}-$suffix',
          eventId: eventId,
          type: type,
          title: 'Cập nhật ma trận phân quyền',
          message: 'Vai trò $roleName vừa được cập nhật quyền hạn.',
          category: 'system',
          targetTab: AdminTabIds.permissionsConfig,
          icon: 'sync_problem',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.staffUpdated:
        final staffName = JsonHelpers.parseString(
          data['name'],
          fallback: entityId,
        );
        final suffix = eventId ?? timestamp.millisecondsSinceEpoch.toString();
        return NotificationModel(
          id: 'staff-upd-${entityId.isNotEmpty ? entityId : suffix}-$suffix',
          eventId: eventId,
          type: type,
          title: 'Cập nhật danh sách nhân sự',
          message: 'Thông tin nhân sự $staffName vừa được cập nhật.',
          category: 'system',
          targetTab: AdminTabIds.usersManagement,
          icon: 'bell',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.staffDeleted:
        return NotificationModel(
          id: entityId.isNotEmpty ? 'staff-del-$entityId' : fallbackId,
          eventId: eventId,
          type: type,
          title: 'Đã xóa nhân sự',
          message: 'Tài khoản nhân sự $entityId đã được xóa.',
          category: 'system',
          targetTab: AdminTabIds.usersManagement,
          icon: 'bell',
          timestamp: timestamp,
          data: data,
        );

      case NotificationEventType.customerUpdated:
        final customerName = JsonHelpers.parseString(
          data['fullName'],
          fallback: JsonHelpers.parseString(data['customerName'], fallback: 'Khách hàng'),
        );
        final suffix = eventId ?? timestamp.millisecondsSinceEpoch.toString();
        return NotificationModel(
          id: 'cust-upd-${entityId.isNotEmpty ? entityId : suffix}-$suffix',
          eventId: eventId,
          type: type,
          title: 'Cập nhật thông tin khách hàng',
          message: 'Hồ sơ CSKH của $customerName vừa được cập nhật.',
          category: 'customer',
          targetTab: AdminTabIds.customersManagement,
          icon: 'contacts',
          timestamp: timestamp,
          data: data,
        );

      default:
        return NotificationModel(
          id: fallbackId,
          eventId: eventId,
          type: type,
          title: type.isNotEmpty ? type : 'Thông báo hệ thống',
          message: JsonHelpers.parseString(data['message']),
          category: 'system',
          timestamp: timestamp,
          data: data,
        );
    }
  }

  final String id;
  final String? eventId;
  final String type;
  final String title;
  final String message;
  final String category;
  final String? targetTab;
  final String? icon;
  final DateTime timestamp;
  final Map<String, dynamic> data;
  final bool isRead;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventId': eventId,
      'type': type,
      'title': title,
      'message': message,
      'category': category,
      'targetTab': targetTab,
      'icon': icon,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'data': Map<String, dynamic>.from(data),
      'isRead': isRead,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? eventId,
    String? type,
    String? title,
    String? message,
    String? category,
    String? targetTab,
    String? icon,
    DateTime? timestamp,
    Map<String, dynamic>? data,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      targetTab: targetTab ?? this.targetTab,
      icon: icon ?? this.icon,
      timestamp: timestamp ?? this.timestamp,
      data: data != null ? Map<String, dynamic>.unmodifiable(data) : this.data,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotificationModel &&
        other.id == id &&
        other.eventId == eventId &&
        other.type == type &&
        other.title == title &&
        other.message == message &&
        other.category == category &&
        other.targetTab == targetTab &&
        other.icon == icon &&
        other.timestamp == timestamp &&
        mapEquals(other.data, data) &&
        other.isRead == isRead;
  }

  @override
  int get hashCode => Object.hash(
        id,
        eventId,
        type,
        title,
        message,
        category,
        targetTab,
        icon,
        timestamp,
        Object.hashAllUnordered(
          data.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        isRead,
      );

  @override
  String toString() =>
      'NotificationModel(id: $id, type: $type, title: $title, isRead: $isRead)';
}
