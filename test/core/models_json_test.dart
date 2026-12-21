import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/models/audit_log_model.dart';
import 'package:hotel_mobile_app/models/booking_conflict_model.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/booking_saga_model.dart';
import 'package:hotel_mobile_app/models/customer_crm_model.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('parses AuthResponse JSON, serializes roundtrip, and checks access helpers', () {
      final json = {
        'token': 'jwt.token.value',
        'type': 'Bearer',
        'id': 'U-001',
        'username': 'sysadmin',
        'fullName': 'Hệ Thống Quản Trị',
        'name': 'SysAdmin',
        'email': 'sysadmin@grandhotel.vn',
        'phone': '0900000000',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'Quản Trị Viên Hệ Thống (SysAdmin)',
        'status': 'active',
        'avatar': 'S',
        'roles': ['ROLE_SYSADMIN', 'ROLE_ADMIN'],
        'effectivePermissions': {'manage_roles': true, 'view_kpi': true},
      };

      final user = UserModel.fromJson(json);
      expect(user.id, 'U-001');
      expect(user.token, 'jwt.token.value');
      expect(user.isSysAdmin, isTrue);
      expect(user.hasAdminAccess, isTrue);
      expect(user.isLocked, isFalse);
      expect(user.displayName, 'SysAdmin');

      final roundtrip = UserModel.fromJson(user.toJson());
      expect(roundtrip, user);

      final locked = user.copyWith(active: false, status: 'locked');
      expect(locked.isLocked, isTrue);

      const customer = UserModel(
        id: 'C-1',
        username: 'guest01',
        roleId: 'ROLE_USER',
        roles: ['ROLE_USER'],
      );
      expect(customer.isSysAdmin, isFalse);
      expect(customer.hasAdminAccess, isFalse);
      expect(customer.loginCount, 0);
      expect(customer.isReturningLogin, isFalse);
    });

    test('parses loginCount and returningLogin with greeting helpers and roundtrip', () {
      final firstTime = UserModel.fromJson({
        'id': 'C-10',
        'username': 'first',
        'fullName': 'Nguyễn Mới',
        'roleId': 'ROLE_USER',
        'roles': ['ROLE_USER'],
        'loginCount': 1,
        'returningLogin': false,
      });
      expect(firstTime.loginCount, 1);
      expect(firstTime.isReturningLogin, isFalse);
      expect(firstTime.customerGreeting, 'Xin chào, Nguyễn Mới');
      expect(UserModel.fromJson(firstTime.toJson()), firstTime);

      final returning = UserModel.fromJson({
        'id': 'C-11',
        'username': 'returning',
        'fullName': 'Trần Quen',
        'roleId': 'ROLE_USER',
        'roles': ['ROLE_USER'],
        'loginCount': 2,
        'returningLogin': true,
      });
      expect(returning.loginCount, 2);
      expect(returning.isReturningLogin, isTrue);
      expect(returning.customerGreeting, 'Chào mừng trở lại, Trần Quen');
      expect(UserModel.fromJson(returning.toJson()), returning);

      final inferredReturning = UserModel.fromJson({
        'id': 'C-12',
        'username': 'inferred',
        'fullName': 'Lê Trở Lại',
        'roleId': 'ROLE_USER',
        'roles': ['ROLE_USER'],
        'loginCount': 3,
      });
      expect(inferredReturning.isReturningLogin, isTrue);
      expect(inferredReturning.customerGreeting, 'Chào mừng trở lại, Lê Trở Lại');
    });
  });

  group('RoomModel', () {
    test('parses Room JSON, supports all 4 statuses, and roundtrips cleanly', () {
      final json = {
        'id': '501',
        'name': 'Presidential Suite',
        'type': 'Suite',
        'price': 8500000,
        'status': RoomStatus.occupied,
        'image': 'data:image/jpeg;base64,/9j/4AAQ',
        'beds': '1 King Bed',
        'view': 'Ocean View',
        'size': '120 m²',
        'maxGuests': 4,
        'currentGuest': 'Nguyễn Văn A',
        'createdAt': '2026-10-01T08:00:00Z',
        'updatedAt': '2026-10-02T09:30:00Z',
      };

      final room = RoomModel.fromJson(json);
      expect(room.id, '501');
      expect(room.price, 8500000.0);
      expect(room.isOccupied, isTrue);
      expect(room.isAvailable, isFalse);
      expect(room.maxGuests, 4);

      final roundtrip = RoomModel.fromJson(room.toJson());
      expect(roundtrip, room);

      final cleaning = room.copyWith(status: RoomStatus.cleaning);
      expect(cleaning.isCleaning, isTrue);

      final availRoom = RoomModel.fromJson({
        'id': '102',
        'name': 'Deluxe Availability DTO',
        'type': 'Standard',
        'price': 2000000,
        'status': RoomStatus.available,
        'availableForRange': false,
        'availabilityState': RoomAvailabilityState.held,
        'nights': 3,
        'estimatedTotal': 6000000,
        'nextAvailableDate': '2026-12-20',
        'holdExpiresAt': '2026-12-10T12:00:00Z',
        'conflictRanges': [
          {
            'checkIn': '2026-12-11',
            'checkOut': '2026-12-14',
            'status': 'HELD',
            'bookingId': 'BK-HOLD-1',
            'holdExpiresAt': '2026-12-10T12:00:00Z',
          },
        ],
      });
      expect(availRoom.availableForRange, isFalse);
      expect(availRoom.availabilityState, RoomAvailabilityState.held);
      expect(availRoom.nights, 3);
      expect(availRoom.estimatedTotal, 6000000.0);
      expect(availRoom.nextAvailableDate, '2026-12-20');
      expect(availRoom.holdExpiresAt, DateTime.utc(2026, 12, 10, 12, 0));
      expect(availRoom.conflictRanges, hasLength(1));
      expect(availRoom.conflictRanges.first.bookingId, 'BK-HOLD-1');

      final calendar = RoomCalendarModel.fromJson({
        'roomId': '102',
        'roomName': 'Deluxe Availability DTO',
        'from': '2026-12-01',
        'to': '2027-01-01',
        'bookedDates': ['2026-12-05'],
        'heldDates': ['2026-12-11', '2026-12-12'],
        'ranges': [
          {
            'checkIn': '2026-12-11',
            'checkOut': '2026-12-13',
            'status': 'HELD',
            'bookingId': 'BK-HOLD-1',
          },
        ],
      });
      expect(calendar.roomId, '102');
      expect(calendar.bookedDates, ['2026-12-05']);
      expect(calendar.heldDates, ['2026-12-11', '2026-12-12']);
      expect(calendar.ranges.single.status, 'HELD');
    });
  });

  group('BookingModel', () {
    test('parses Booking JSON with addons and CCCD fields', () {
      final json = {
        'id': 'BK-1082',
        'userId': 'U-10',
        'username': 'khach01',
        'customerName': 'Trần Thị B',
        'phone': '0912345678',
        'cccd': '079099001234',
        'cccdDate': '2022-05-10',
        'cccdPlace': 'Cục CS QLHC',
        'dob': '1995-03-20',
        'cccdFront': 'data:image/jpeg;base64,front',
        'cccdBack': 'data:image/jpeg;base64,back',
        'roomId': '101',
        'roomName': 'Deluxe Ocean',
        'checkIn': '2026-10-10',
        'checkOut': '2026-10-12',
        'nights': 2,
        'addons': ['Buffet Sáng Michelin', 'Đưa Đón Sân Bay'],
        'minibar': 120000,
        'totalAmount': 5970000,
        'depositAmount': 2985000,
        'depositMethod': 'VietQR',
        'paidAmount': 2985000,
        'remainingAmount': 2985000,
        'status': BookingStatus.pendingCheckIn,
        'createdAt': '09/10/2026 14:30',
        'createdAtInstant': '2026-10-09T07:30:00Z',
      };

      final booking = BookingModel.fromJson(json);
      expect(booking.id, 'BK-1082');
      expect(booking.nights, 2);
      expect(booking.addons.length, 2);
      expect(booking.isPendingCheckIn, isTrue);
      expect(booking.hasCccdImages, isTrue);

      final roundtrip = BookingModel.fromJson(booking.toJson());
      expect(roundtrip, booking);

      final checkedIn = booking.copyWith(status: BookingStatus.checkedIn);
      expect(checkedIn.isCheckedIn, isTrue);

      final heldBooking = BookingModel.fromJson({
        'id': 'BK-HOLD-99',
        'customerName': 'Phạm Minh C',
        'roomId': '202',
        'checkIn': '2026-12-15',
        'checkOut': '2026-12-17',
        'guestCount': 3,
        'status': BookingStatus.holding,
        'sagaId': 'SAGA-99',
        'idempotencyKey': 'idem-key-99',
        'holdExpiresAt': '2026-12-10T10:10:00Z',
        'cancelReason': 'Hết thời gian giữ chỗ',
        'cancelledAt': '2026-12-10T10:11:00Z',
      });
      expect(heldBooking.sagaId, 'SAGA-99');
      expect(heldBooking.idempotencyKey, 'idem-key-99');
      expect(heldBooking.guestCount, 3);
      expect(heldBooking.holdExpiresAt, DateTime.utc(2026, 12, 10, 10, 10));
      expect(heldBooking.cancelReason, 'Hết thời gian giữ chỗ');
      expect(heldBooking.cancelledAt, DateTime.utc(2026, 12, 10, 10, 11));
      expect(heldBooking.isHolding, isTrue);
      expect(heldBooking.toJson()['guestCount'], 3);
      expect(heldBooking.toJson().containsKey('holdExpiresAt'), isFalse);

      final expired = heldBooking.copyWith(status: BookingStatus.expiredHold);
      expect(expired.isExpiredHold, isTrue);

      final noShow = BookingModel.fromJson({
        'id': 'BK-NS-1',
        'customerName': 'Lê D',
        'roomId': '303',
        'checkIn': '2026-12-20',
        'checkOut': '2026-12-23',
        'status': BookingStatus.noShow,
        'cancellationPolicyCode': 'FLEXIBLE_72H',
        'lateArrivalNote': 'Đến sau 23:00',
        'rescheduleCount': 1,
        'previousCheckIn': '2026-12-18',
        'previousCheckOut': '2026-12-21',
        'cancellationFee': 2000000,
        'refundAmount': 4000000,
        'refundStatus': 'PENDING_APPROVAL',
        'creditBalance': 500000,
        'noShowAt': '2026-12-21T00:00:00Z',
      });
      expect(noShow.isNoShow, isTrue);
      expect(noShow.cancellationPolicyCode, 'FLEXIBLE_72H');
      expect(noShow.rescheduleCount, 1);
      expect(noShow.cancellationFee, 2000000);
      expect(noShow.refundAmount, 4000000);
      expect(noShow.refundStatus, 'PENDING_APPROVAL');
      expect(noShow.creditBalance, 500000);
      expect(BookingModel.fromJson(noShow.toJson()), noShow);
    });
  });

  group('BookingConflictPayload & BookingSagaModel', () {
    test('parses 409 conflict payload and Saga execution steps', () {
      final conflict = BookingConflictPayload.fromJson({
        'roomId': '101',
        'requestedCheckIn': '2026-12-11',
        'requestedCheckOut': '2026-12-13',
        'conflictingDates': ['2026-12-11', '2026-12-12'],
        'nextAvailableDate': '2026-12-14',
        'alternativeRooms': [
          {
            'id': '102',
            'name': 'Deluxe Garden',
            'type': 'Standard',
            'price': 2400000,
            'status': RoomStatus.available,
          },
        ],
      });
      expect(conflict.roomId, '101');
      expect(conflict.conflictingDates, ['2026-12-11', '2026-12-12']);
      expect(conflict.nextAvailableDate, '2026-12-14');
      expect(conflict.alternativeRooms.single.id, '102');

      final saga = BookingSagaModel.fromJson({
        'id': 'SAGA-500',
        'sagaType': 'ONLINE_VIETQR_BOOKING',
        'bookingId': 'BK-500',
        'roomId': '101',
        'checkIn': '2026-12-11',
        'checkOut': '2026-12-13',
        'idempotencyKey': 'idem-500',
        'status': 'COMPENSATED',
        'currentStep': 'RELEASE_LOCKS',
        'failureReason': 'Giả lập lỗi thanh toán',
        'createdAt': '2026-12-10T09:00:00.000Z',
        'updatedAt': '2026-12-10T09:00:01.250Z',
        'steps': [
          {
            'stepName': 'LOCK_INVENTORY',
            'action': 'FORWARD',
            'status': 'COMPLETED',
            'detail': 'Đã khóa 2 đêm',
            'timestamp': '2026-12-10T09:00:00.100Z',
          },
          {
            'stepName': 'RELEASE_LOCKS',
            'action': 'COMPENSATE',
            'status': 'COMPLETED',
            'detail': 'Đã giải phóng khóa',
            'timestamp': '2026-12-10T09:00:01.200Z',
          },
        ],
      });
      expect(saga.id, 'SAGA-500');
      expect(saga.status, 'COMPENSATED');
      expect(saga.durationMs, 1250);
      expect(saga.steps, hasLength(2));
      expect(saga.steps[0].displayLabel, kSagaStepLabelsVi['LOCK_INVENTORY']);
      expect(saga.steps[1].isCompensate, isTrue);
    });
  });

  group('TransactionModel', () {
    test('parses Transaction JSON and evaluates isConfirmedTransaction', () {
      final completed = TransactionModel.fromJson({
        'id': 'TX-701',
        'bookingId': 'BK-1082',
        'customerName': 'Trần Thị B',
        'type': 'Đặt cọc giữ phòng 50%',
        'method': PaymentMethod.vietQr,
        'amount': 2985000,
        'date': '09/10/2026 14:30',
        'year': 2026,
        'month': 10,
        'staff': 'VietQR (Duyệt: Khoa)',
        'status': TransactionStatus.completed,
        'category': TransactionCategory.room,
        'createdAtInstant': '2026-10-09T07:30:00Z',
      });

      expect(completed.isConfirmedTransaction, isTrue);
      expect(completed.category, TransactionCategory.room);
      expect(completed.toJson()['category'], TransactionCategory.room);
      expect(TransactionModel.fromJson(completed.toJson()), completed);

      final pending = completed.copyWith(
        status: TransactionStatus.pendingConfirmation,
      );
      expect(pending.isConfirmedTransaction, isFalse);

      final cancelled = completed.copyWith(status: TransactionStatus.cancelled);
      expect(cancelled.isConfirmedTransaction, isFalse);

      final success = completed.copyWith(status: TransactionStatus.success);
      expect(success.isConfirmedTransaction, isTrue);

      final refundTx = TransactionModel.fromJson({
        'id': 'TX-RF-1',
        'bookingId': 'BK-NS-1',
        'customerName': 'Lê D',
        'type': 'Hoàn tiền đơn BK-NS-1',
        'method': PaymentMethod.vietQr,
        'amount': 4000000,
        'category': TransactionCategory.refund,
        'direction': 'OUT',
        'refundRequestId': 'RF-100',
        'referenceCode': 'UNC-123',
        'status': TransactionStatus.completed,
      });
      expect(refundTx.isOutflow, isTrue);
      expect(refundTx.refundRequestId, 'RF-100');
      expect(refundTx.referenceCode, 'UNC-123');
      expect(TransactionModel.fromJson(refundTx.toJson()), refundTx);
    });
  });

  group('RoleModel', () {
    test('parses Role JSON and performs roundtrip', () {
      final role = RoleModel.fromJson({
        'id': 'ROLE_MANAGER',
        'name': 'Quản Lý Lễ Tân',
        'description': 'Quản lý hoạt động sảnh',
        'badgeColor': '#d97706',
        'permissions': {'view_kpi': true, 'manage_staff': false},
      });

      expect(role.hasPermissionKey('view_kpi'), isTrue);
      expect(role.hasPermissionKey('manage_staff'), isFalse);
      expect(RoleModel.fromJson(role.toJson()), role);
    });
  });

  group('NotificationModel', () {
    test('parses SSE events for booking, transaction, and room updates', () {
      final bkCreated = NotificationModel.fromSseEvent({
        'eventId': 'evt-1',
        'type': NotificationEventType.bookingCreated,
        'timestamp': '2026-10-09T07:30:00Z',
        'data': {
          'id': 'BK-1082',
          'roomId': '101',
          'customerName': 'Nguyễn An',
          'totalAmount': 3500000,
        },
      });

      expect(bkCreated.id, 'bk-pending-BK-1082');
      expect(bkCreated.title, 'Đơn đặt phòng mới');
      expect(bkCreated.message, contains('3.500.000 ₫'));
      expect(bkCreated.targetTab, AdminTabIds.bookingsManagement);

      final txPending = NotificationModel.fromSseEvent({
        'eventId': 'evt-2',
        'type': NotificationEventType.transactionCreated,
        'timestamp': '2026-10-09T07:35:00Z',
        'data': {
          'id': 'TX-702',
          'customerName': 'Nguyễn An',
          'amount': 1750000,
          'method': 'VietQR',
          'status': TransactionStatus.pendingConfirmation,
        },
      });

      expect(txPending.id, 'tx-pending-TX-702');
      expect(txPending.title, 'Chuyển khoản VietQR chờ duyệt');
      expect(txPending.targetTab, AdminTabIds.financialLedger);

      final roomUpd = NotificationModel.fromSseEvent({
        'eventId': 'evt-3',
        'type': NotificationEventType.roomUpdated,
        'timestamp': '2026-10-09T08:00:00Z',
        'data': {
          'id': '101',
          'name': 'Deluxe Ocean',
          'status': RoomStatus.occupied,
        },
      });

      expect(roomUpd.category, 'room');
      expect(roomUpd.targetTab, AdminTabIds.roomsManagement);
      expect(NotificationModel.fromJson(roomUpd.toJson()), roomUpd);

      final bkHeld = NotificationModel.fromSseEvent({
        'eventId': 'evt-4',
        'type': NotificationEventType.bookingHeld,
        'timestamp': '2026-12-10T09:10:00Z',
        'data': {
          'id': 'BK-200',
          'roomId': '202',
          'customerName': 'Lê D',
          'totalAmount': 2500000,
        },
      });
      expect(bkHeld.id, 'bk-held-BK-200');
      expect(bkHeld.title, 'Đang giữ chỗ VietQR');
      expect(bkHeld.targetTab, AdminTabIds.bookingsManagement);

      final bkExpired = NotificationModel.fromSseEvent({
        'eventId': 'evt-5',
        'type': NotificationEventType.bookingExpired,
        'timestamp': '2026-12-10T09:20:00Z',
        'data': {
          'id': 'BK-200',
          'roomId': '202',
          'customerName': 'Lê D',
        },
      });
      expect(bkExpired.id, 'bk-exp-BK-200');
      expect(bkExpired.title, 'Hết hạn giữ chỗ VietQR');

      final sagaComp = NotificationModel.fromSseEvent({
        'eventId': 'evt-6',
        'type': NotificationEventType.sagaCompensated,
        'timestamp': '2026-12-10T09:25:00Z',
        'data': {
          'id': 'SAGA-200',
          'bookingId': 'BK-200',
          'roomId': '202',
          'failureReason': 'Hết hạn giữ chỗ',
        },
      });
      expect(sagaComp.id, 'saga-comp-SAGA-200');
      expect(sagaComp.title, 'Đã tự động hoàn tác giữ chỗ');
      expect(sagaComp.targetTab, AdminTabIds.bookingsManagement);

      final roleUpd = NotificationModel.fromSseEvent({
        'eventId': 'evt-7',
        'type': NotificationEventType.rolesUpdated,
        'timestamp': '2026-12-10T09:30:00Z',
        'data': {
          'id': 'ROLE_ADMIN',
          'name': 'Giám Đốc',
        },
      });
      expect(roleUpd.targetTab, AdminTabIds.permissionsConfig);
      expect(roleUpd.message, contains('Giám Đốc'));

      final staffUpd = NotificationModel.fromSseEvent({
        'eventId': 'evt-8',
        'type': NotificationEventType.staffUpdated,
        'timestamp': '2026-12-10T09:31:00Z',
        'data': {
          'id': 'NV-10',
          'name': 'Nguyễn Lê Tân',
        },
      });
      expect(staffUpd.targetTab, AdminTabIds.usersManagement);

      final roomDel = NotificationModel.fromSseEvent({
        'eventId': 'evt-9',
        'type': NotificationEventType.roomDeleted,
        'timestamp': '2026-12-10T09:32:00Z',
        'data': {'id': '502'},
      });
      expect(roomDel.id, 'room-del-502');
      expect(roomDel.targetTab, AdminTabIds.roomsManagement);

      final bkDel = NotificationModel.fromSseEvent({
        'eventId': 'evt-10',
        'type': NotificationEventType.bookingDeleted,
        'timestamp': '2026-12-10T09:33:00Z',
        'data': {'id': 'BK-999'},
      });
      expect(bkDel.id, 'bk-del-BK-999');
      expect(bkDel.targetTab, AdminTabIds.bookingsManagement);
    });
  });

  group('AuditLogModel & Customer CRM models', () {
    test('parses AuditLogModel fields cleanly', () {
      final log = AuditLogModel.fromJson({
        'id': 'AL-01',
        'actorUsername': 'sysadmin',
        'actorName': 'Tổng Giám Đốc',
        'actorRole': 'ROLE_SYSADMIN',
        'action': 'ROOM_UPDATED',
        'entityType': 'ROOM',
        'entityId': '301',
        'summary': 'Cập nhật giá phòng 301',
        'ipAddress': '127.0.0.1',
        'createdAt': '2026-12-20T08:00:00Z',
      });
      expect(log.id, 'AL-01');
      expect(log.action, 'ROOM_UPDATED');
      expect(log.entityType, 'ROOM');
      expect(log.entityId, '301');
      expect(log.actorName, 'Tổng Giám Đốc');
      expect(log.createdAt, DateTime.utc(2026, 12, 20, 8, 0));
    });

    test('parses CustomerSummaryModel, CustomerKpiModel, and normalizes CustomerNoteModel', () {
      final summary = CustomerSummaryModel.fromJson({
        'id': 'CUST-1',
        'fullName': 'Nguyễn Lan Anh',
        'phone': '0901234567',
        'computedTier': 'GOLD',
        'activeBookings': 2,
        'notesCount': 3,
        'flagStatus': 'NONE',
        'hasAccount': true,
        'returningGuest': true,
        'totalNights': 8,
        'trustScore': 95,
        'daysUntilBirthday': 5,
        'averageSpend': 2500000,
      });
      expect(summary.computedTier, 'GOLD');
      expect(summary.autoTier, 'GOLD');
      expect(summary.activeBookings, 2);
      expect(summary.activeStays, 2);
      expect(summary.notesCount, 3);
      expect(summary.careNoteCount, 3);
      expect(summary.flagStatus, 'NORMAL');
      expect(summary.hasAccount, isTrue);
      expect(summary.isReturningGuest, isTrue);
      expect(summary.totalNights, 8);
      expect(summary.trustScore, 95);
      expect(summary.daysUntilBirthday, 5);

      final kpi = CustomerKpiModel.fromJson({
        'totalCustomers': 50,
        'vipAndGoldCount': 12,
        'upcomingBirthdaysCount': 4,
        'retentionRate': 62,
        'activeStaysCount': 7,
      });
      expect(kpi.vipAndGoldCount, 12);
      expect(kpi.goldOrVipCount, 12);
      expect(kpi.upcomingBirthdaysCount, 4);
      expect(kpi.upcomingBirthdays, 4);
      expect(kpi.retentionRate, 62);
      expect(kpi.activeStaysCount, 7);

      final note = CustomerNoteModel.fromJson({
        'id': 'NOTE-1',
        'category': 'GENERAL',
        'content': 'Khách thích phòng yên tĩnh',
        'createdById': 'NV-1',
        'createdByName': 'Lễ Tân Lan',
        'createdByRole': 'ROLE_RECEPTIONIST',
      });
      expect(note.category, 'CARE');
      expect(note.createdByName, 'Lễ Tân Lan');
      expect(note.createdBy, 'Lễ Tân Lan');
    });
  });
}
