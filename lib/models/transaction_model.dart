import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Canonical transaction status values matching `Transaction.java` & `TransactionModel.js`.
abstract final class TransactionStatus {
  static const String completed = 'Đã hoàn tất';
  static const String pendingConfirmation = 'Chờ xác nhận';
  static const String success = 'Thành công';
  static const String cancelled = 'Đã hủy';
}

/// Payment methods matching `Transaction.java`.
abstract final class PaymentMethod {
  static const String vietQr = 'VietQR';
  static const String cash = 'Tiền mặt';
  static const String creditCard = 'Thẻ tín dụng';
  static const String payAtHotel = 'Thanh toán tại khách sạn';

  static const List<String> all = [vietQr, cash, creditCard, payAtHotel];
}

/// Financial transaction entity matching `Transaction.java`.
class TransactionModel {
  const TransactionModel({
    required this.id,
    this.bookingId,
    required this.customerName,
    required this.type,
    required this.method,
    required this.amount,
    this.date,
    this.year,
    this.month,
    this.staff,
    this.status = TransactionStatus.completed,
    this.createdAtInstant,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: JsonHelpers.parseString(json['id']),
      bookingId: JsonHelpers.parseNullableString(json['bookingId']),
      customerName: JsonHelpers.parseString(json['customerName']),
      type: JsonHelpers.parseString(json['type']),
      method: JsonHelpers.parseString(json['method']),
      amount: JsonHelpers.parseDouble(json['amount']),
      date: JsonHelpers.parseNullableString(json['date']),
      year: JsonHelpers.parseNullableInt(json['year']),
      month: JsonHelpers.parseNullableInt(json['month']),
      staff: JsonHelpers.parseNullableString(json['staff']),
      status: JsonHelpers.parseString(
        json['status'],
        fallback: TransactionStatus.completed,
      ),
      createdAtInstant: JsonHelpers.parseDateTime(json['createdAtInstant']),
    );
  }

  final String id;
  final String? bookingId;
  final String customerName;
  final String type;
  final String method;
  final double amount;
  final String? date;
  final int? year;
  final int? month;
  final String? staff;
  final String status;
  final DateTime? createdAtInstant;

  /// Matches `isConfirmedTransaction` in `TransactionModel.js`.
  bool get isConfirmedTransaction =>
      status != TransactionStatus.pendingConfirmation &&
      status != TransactionStatus.cancelled;

  static bool isConfirmed(TransactionModel? tx) =>
      tx != null && tx.isConfirmedTransaction;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingId': bookingId,
      'customerName': customerName,
      'type': type,
      'method': method,
      'amount': amount,
      'date': date,
      'year': year,
      'month': month,
      'staff': staff,
      'status': status,
      'createdAtInstant': createdAtInstant?.toUtc().toIso8601String(),
    };
  }

  TransactionModel copyWith({
    String? id,
    String? bookingId,
    String? customerName,
    String? type,
    String? method,
    double? amount,
    String? date,
    int? year,
    int? month,
    String? staff,
    String? status,
    DateTime? createdAtInstant,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      customerName: customerName ?? this.customerName,
      type: type ?? this.type,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      year: year ?? this.year,
      month: month ?? this.month,
      staff: staff ?? this.staff,
      status: status ?? this.status,
      createdAtInstant: createdAtInstant ?? this.createdAtInstant,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionModel &&
        other.id == id &&
        other.bookingId == bookingId &&
        other.customerName == customerName &&
        other.type == type &&
        other.method == method &&
        other.amount == amount &&
        other.date == date &&
        other.year == year &&
        other.month == month &&
        other.staff == staff &&
        other.status == status &&
        other.createdAtInstant == createdAtInstant;
  }

  @override
  int get hashCode => Object.hash(
        id,
        bookingId,
        customerName,
        type,
        method,
        amount,
        date,
        year,
        month,
        staff,
        status,
        createdAtInstant,
      );

  @override
  String toString() =>
      'TransactionModel(id: $id, bookingId: $bookingId, amount: $amount, status: $status)';
}
