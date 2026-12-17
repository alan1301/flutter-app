import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Vietnamese display names for backend Saga steps matching `SagaMonitorView.jsx`.
const Map<String, String> kSagaStepLabelsVi = {
  'LOCK_INVENTORY': 'Khóa tồn kho đêm phòng',
  'CREATE_BOOKING': 'Lưu đơn đặt phòng',
  'INITIALIZE_PAYMENT': 'Khởi tạo thanh toán / giữ chỗ',
  'SYNC_ROOM_STATUS': 'Đồng bộ trạng thái phòng',
  'VALIDATE_HOLD': 'Kiểm tra giữ chỗ còn hiệu lực',
  'CONFIRM_PAYMENT_TX': 'Ghi nhận giao dịch VietQR',
  'CONFIRM_LOCKS': 'Chuyển khóa sang xác nhận (CONFIRMED)',
  'UPDATE_BOOKING_STATUS': 'Cập nhật đơn → Chờ check-in',
  'COMPENSATE_PAYMENT': 'Bù trừ hủy giao dịch chờ thanh toán',
  'CANCEL_BOOKING_RECORD': 'Cập nhật trạng thái hủy / hết hạn đơn',
  'RELEASE_LOCKS': 'Giải phóng khóa đêm phòng',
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

  int? get durationMs {
    if (createdAt == null || updatedAt == null) return null;
    final diff = updatedAt!.difference(createdAt!).inMilliseconds;
    return diff >= 0 ? diff : null;
  }
}
