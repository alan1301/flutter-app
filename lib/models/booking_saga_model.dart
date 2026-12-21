import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Vietnamese display names for distributed booking Saga execution steps.
const Map<String, String> kSagaStepLabelsVi = {
  'LOCK_INVENTORY': 'Khóa tồn kho đêm phòng',
  'CREATE_BOOKING': 'Lưu đơn đặt phòng',
  'INITIALIZE_PAYMENT': 'Khởi tạo thanh toán / giữ chỗ',
  'SYNC_ROOM_STATUS': 'Đồng bộ trạng thái phòng',
  'VALIDATE_HOLD': 'Kiểm tra giữ chỗ còn hiệu lực',
  'CONFIRM_PAYMENT_TX': 'Ghi nhận giao dịch VietQR',
  'CONFIRM_PAYMENT': 'Xác nhận thanh toán cọc',
  'CONFIRM_LOCKS': 'Chốt khóa đêm phòng',
  'UPDATE_BOOKING_STATUS': 'Cập nhật đơn → Chờ check-in',
  'COMPENSATE_PAYMENT': 'Hoàn tác: Hủy giao dịch chờ thanh toán',
  'CANCEL_BOOKING_RECORD': 'Hoàn tác: Cập nhật hủy / hết hạn đơn',
  'RELEASE_LOCKS': 'Hoàn tác: Giải phóng khóa đêm phòng',
  'ACQUIRE_ROOM_NIGHTS': 'Khóa lịch đêm phòng',
  'INIT_PAYMENT': 'Khởi tạo thanh toán VietQR',
  'SYNC_AND_NOTIFY': 'Đồng bộ trạng thái & Gửi thông báo',
  'COMPENSATE_BOOKING': 'Hoàn tác: Đánh dấu đơn thất bại / hủy',
  'COMPENSATE_ROOM_NIGHTS': 'Hoàn tác: Giải phóng đêm phòng đã khóa',
  'RELEASE_ROOM_NIGHTS': 'Giải phóng khóa đêm phòng',
};

/// English display names for distributed booking Saga execution steps.
const Map<String, String> kSagaStepLabelsEn = {
  'LOCK_INVENTORY': 'Lock room-night inventory',
  'CREATE_BOOKING': 'Create booking record',
  'INITIALIZE_PAYMENT': 'Initialize payment / room hold',
  'SYNC_ROOM_STATUS': 'Sync room status',
  'VALIDATE_HOLD': 'Validate active hold',
  'CONFIRM_PAYMENT_TX': 'Record VietQR transaction',
  'CONFIRM_PAYMENT': 'Confirm deposit payment',
  'CONFIRM_LOCKS': 'Finalize room-night locks',
  'UPDATE_BOOKING_STATUS': 'Update booking -> Pending check-in',
  'COMPENSATE_PAYMENT': 'Compensate: Cancel pending payment',
  'CANCEL_BOOKING_RECORD': 'Compensate: Cancel / expire booking',
  'RELEASE_LOCKS': 'Compensate: Release room-night locks',
  'ACQUIRE_ROOM_NIGHTS': 'Lock room-night schedule',
  'INIT_PAYMENT': 'Initialize VietQR payment',
  'SYNC_AND_NOTIFY': 'Sync status & notify',
  'COMPENSATE_BOOKING': 'Compensate: Mark booking failed / cancelled',
  'COMPENSATE_ROOM_NIGHTS': 'Compensate: Release locked nights',
  'RELEASE_ROOM_NIGHTS': 'Release room-night locks',
};

/// Vietnamese display names for Saga orchestration types.
const Map<String, String> kSagaTypeLabelsVi = {
  'CREATE_BOOKING': 'Tạo đơn đặt phòng',
  'ONLINE_VIETQR_BOOKING': 'Đặt phòng trực tuyến VietQR',
  'DIRECT_BOOKING': 'Đặt phòng trực tiếp',
  'CONFIRM_PAYMENT': 'Xác nhận thanh toán',
  'CANCEL_BOOKING': 'Hủy đơn đặt phòng',
  'EXPIRE_HOLD': 'Hết hạn giữ chỗ',
  'CHANGE_ROOM': 'Đổi phòng lưu trú',
};

/// English display names for Saga orchestration types.
const Map<String, String> kSagaTypeLabelsEn = {
  'CREATE_BOOKING': 'Create booking',
  'ONLINE_VIETQR_BOOKING': 'Online VietQR booking',
  'DIRECT_BOOKING': 'Direct booking',
  'CONFIRM_PAYMENT': 'Confirm payment',
  'CANCEL_BOOKING': 'Cancel booking',
  'EXPIRE_HOLD': 'Expire room hold',
  'CHANGE_ROOM': 'Change room',
};

/// Vietnamese display names for Saga step execution directions.
const Map<String, String> kSagaStepActionLabelsVi = {
  'FORWARD': 'Thực thi',
  'COMPENSATE': 'Hoàn tác',
};

/// English display names for Saga step execution directions.
const Map<String, String> kSagaStepActionLabelsEn = {
  'FORWARD': 'Execute',
  'COMPENSATE': 'Compensate',
};

/// Single step entry inside `BookingSaga.steps[]`.
class SagaStepLog {
  const SagaStepLog({
    required this.stepName,
    required this.action,
    required this.status,
    required this.detail,
    this.timestamp,
  });

  factory SagaStepLog.fromJson(Map<String, dynamic> json) {
    return SagaStepLog(
      stepName: JsonHelpers.parseString(json['stepName']),
      action: JsonHelpers.parseString(json['action'], fallback: 'FORWARD'),
      status: JsonHelpers.parseString(json['status']),
      detail: JsonHelpers.parseString(json['detail']),
      timestamp: JsonHelpers.parseDateTime(json['timestamp']),
    );
  }

  final String stepName;
  final String action;
  final String status;
  final String detail;
  final DateTime? timestamp;

  String get displayLabel => kSagaStepLabelsVi[stepName] ?? stepName;
  String localizedLabel({bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn ? kSagaStepLabelsEn[stepName] : kSagaStepLabelsVi[stepName]) ??
        stepName;
  }

  String get displayAction =>
      kSagaStepActionLabelsVi[action.toUpperCase()] ?? action;
  String localizedAction({bool? isEn}) {
    final key = action.toUpperCase();
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn ? kSagaStepActionLabelsEn[key] : kSagaStepActionLabelsVi[key]) ??
        action;
  }

  bool get isCompensate => action.toUpperCase() == 'COMPENSATE';
}

/// Distributed Saga execution record from `GET /api/public/sagas`.
class BookingSagaModel {
  const BookingSagaModel({
    required this.id,
    required this.sagaType,
    required this.bookingId,
    required this.roomId,
    required this.checkIn,
    required this.checkOut,
    this.idempotencyKey,
    required this.status,
    required this.currentStep,
    this.failureReason,
    this.steps = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory BookingSagaModel.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'];
    final parsedSteps = <SagaStepLog>[];
    if (rawSteps is List) {
      for (final item in rawSteps) {
        if (item is Map<String, dynamic>) {
          parsedSteps.add(SagaStepLog.fromJson(item));
        } else if (item is Map) {
          parsedSteps.add(SagaStepLog.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return BookingSagaModel(
      id: JsonHelpers.parseString(json['id']),
      sagaType: JsonHelpers.parseString(json['sagaType']),
      bookingId: JsonHelpers.parseString(json['bookingId']),
      roomId: JsonHelpers.parseString(json['roomId']),
      checkIn: JsonHelpers.parseString(json['checkIn']),
      checkOut: JsonHelpers.parseString(json['checkOut']),
      idempotencyKey: JsonHelpers.parseNullableString(json['idempotencyKey']),
      status: JsonHelpers.parseString(json['status']),
      currentStep: JsonHelpers.parseString(json['currentStep']),
      failureReason: JsonHelpers.parseNullableString(json['failureReason']),
      steps: List<SagaStepLog>.unmodifiable(parsedSteps),
      createdAt: JsonHelpers.parseDateTime(json['createdAt']),
      updatedAt: JsonHelpers.parseDateTime(json['updatedAt']),
    );
  }

  final String id;
  final String sagaType;
  final String bookingId;
  final String roomId;
  final String checkIn;
  final String checkOut;
  final String? idempotencyKey;
  final String status;
  final String currentStep;
  final String? failureReason;
  final List<SagaStepLog> steps;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get displaySagaType =>
      kSagaTypeLabelsVi[sagaType.toUpperCase()] ?? sagaType;
  String localizedSagaType({bool? isEn}) {
    final key = sagaType.toUpperCase();
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn ? kSagaTypeLabelsEn[key] : kSagaTypeLabelsVi[key]) ?? sagaType;
  }

  String get displayCurrentStep =>
      kSagaStepLabelsVi[currentStep] ?? currentStep;
  String localizedCurrentStep({bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    return (useEn
            ? kSagaStepLabelsEn[currentStep]
            : kSagaStepLabelsVi[currentStep]) ??
        currentStep;
  }

  int? get durationMs {
    if (createdAt == null || updatedAt == null) return null;
    final diff = updatedAt!.difference(createdAt!).inMilliseconds;
    return diff >= 0 ? diff : null;
  }
}
