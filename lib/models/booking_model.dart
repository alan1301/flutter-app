import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Canonical booking status values.
abstract final class BookingStatus {
  static const String holding = 'Đang giữ chỗ';
  static const String pendingPaymentVerification = 'Chờ xác nhận thanh toán';
  static const String pendingCheckIn = 'Chờ check-in';
  static const String checkedIn = 'Đã check-in';
  static const String completed = 'Đã hoàn thành';
  static const String expiredHold = 'Hết hạn giữ chỗ';
  static const String cancelled = 'Đã hủy';
  static const String noShow = 'Không đến';

  static const List<String> all = [
    holding,
    pendingPaymentVerification,
    pendingCheckIn,
    checkedIn,
    completed,
    expiredHold,
    cancelled,
    noShow,
  ];
}

/// Booking entity storing guest, room, stay dates, pricing, and status details.
class BookingModel {
  const BookingModel({
    required this.id,
    this.userId,
    this.username,
    required this.customerName,
    this.phone,
    this.cccd,
    this.cccdDate,
    this.cccdPlace,
    this.dob,
    this.cccdFront,
    this.cccdBack,
    this.profileCccdFront,
    this.profileCccdBack,
    this.cccdFromProfile = false,
    required this.roomId,
    this.roomName,
    required this.checkIn,
    required this.checkOut,
    this.nights = 1,
    this.addons = const [],
    this.minibar = 0.0,
    this.totalAmount = 0.0,
    this.depositAmount = 0.0,
    this.depositMethod,
    this.paymentPlan,
    this.guaranteeType,
    this.paidAmount = 0.0,
    this.remainingAmount = 0.0,
    this.status = BookingStatus.pendingCheckIn,
    this.createdAt,
    this.createdAtInstant,
    this.sagaId,
    this.idempotencyKey,
    this.holdExpiresAt,
    this.cancelReason,
    this.cancelledAt,
    this.guestCount,
    this.appliedLoyaltyTier,
    this.loyaltyDiscountPercent = 0,
    this.loyaltyDiscountAmount = 0.0,
    this.cancellationPolicyCode,
    this.lateArrivalNote,
    this.rescheduleCount = 0,
    this.previousCheckIn,
    this.previousCheckOut,
    this.cancellationFee = 0.0,
    this.refundAmount = 0.0,
    this.refundStatus = 'NONE',
    this.creditBalance = 0.0,
    this.noShowAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: JsonHelpers.parseString(json['id']),
      userId: JsonHelpers.parseNullableString(json['userId']),
      username: JsonHelpers.parseNullableString(json['username']),
      customerName: JsonHelpers.parseString(json['customerName']),
      phone: JsonHelpers.parseNullableString(json['phone']),
      cccd: JsonHelpers.parseNullableString(json['cccd']),
      cccdDate: JsonHelpers.parseNullableString(json['cccdDate']),
      cccdPlace: JsonHelpers.parseNullableString(json['cccdPlace']),
      dob: JsonHelpers.parseNullableString(json['dob']),
      cccdFront: JsonHelpers.parseNullableString(json['cccdFront']),
      cccdBack: JsonHelpers.parseNullableString(json['cccdBack']),
      profileCccdFront: JsonHelpers.parseNullableString(json['profileCccdFront']),
      profileCccdBack: JsonHelpers.parseNullableString(json['profileCccdBack']),
      cccdFromProfile: JsonHelpers.parseBool(json['cccdFromProfile']),
      roomId: JsonHelpers.parseString(json['roomId']),
      roomName: JsonHelpers.parseNullableString(json['roomName']),
      checkIn: JsonHelpers.parseString(json['checkIn']),
      checkOut: JsonHelpers.parseString(json['checkOut']),
      nights: JsonHelpers.parseInt(json['nights'], fallback: 1),
      addons: JsonHelpers.parseStringList(json['addons']),
      minibar: JsonHelpers.parseDouble(json['minibar']),
      totalAmount: JsonHelpers.parseDouble(json['totalAmount']),
      depositAmount: JsonHelpers.parseDouble(json['depositAmount']),
      depositMethod: JsonHelpers.parseNullableString(json['depositMethod']),
      paymentPlan: JsonHelpers.parseNullableString(json['paymentPlan']),
      guaranteeType: JsonHelpers.parseNullableString(json['guaranteeType']),
      paidAmount: JsonHelpers.parseDouble(json['paidAmount']),
      remainingAmount: JsonHelpers.parseDouble(json['remainingAmount']),
      status: JsonHelpers.parseString(
        json['status'],
        fallback: BookingStatus.pendingCheckIn,
      ),
      createdAt: JsonHelpers.parseNullableString(json['createdAt']),
      createdAtInstant: JsonHelpers.parseDateTime(json['createdAtInstant']),
      sagaId: JsonHelpers.parseNullableString(json['sagaId']),
      idempotencyKey: JsonHelpers.parseNullableString(json['idempotencyKey']),
      holdExpiresAt: JsonHelpers.parseDateTime(json['holdExpiresAt']),
      cancelReason: JsonHelpers.parseNullableString(json['cancelReason']),
      cancelledAt: JsonHelpers.parseDateTime(json['cancelledAt']),
      guestCount: JsonHelpers.parseNullableInt(json['guestCount']),
      appliedLoyaltyTier: JsonHelpers.parseNullableString(
        json['appliedLoyaltyTier'],
      ),
      loyaltyDiscountPercent: JsonHelpers.parseInt(
        json['loyaltyDiscountPercent'],
        fallback: 0,
      ),
      loyaltyDiscountAmount: JsonHelpers.parseDouble(
        json['loyaltyDiscountAmount'],
      ),
      cancellationPolicyCode: JsonHelpers.parseNullableString(
        json['cancellationPolicyCode'],
      ),
      lateArrivalNote: JsonHelpers.parseNullableString(json['lateArrivalNote']),
      rescheduleCount: JsonHelpers.parseInt(
        json['rescheduleCount'],
        fallback: 0,
      ),
      previousCheckIn: JsonHelpers.parseNullableString(json['previousCheckIn']),
      previousCheckOut: JsonHelpers.parseNullableString(
        json['previousCheckOut'],
      ),
      cancellationFee: JsonHelpers.parseDouble(json['cancellationFee']),
      refundAmount: JsonHelpers.parseDouble(json['refundAmount']),
      refundStatus: JsonHelpers.parseString(
        json['refundStatus'],
        fallback: 'NONE',
      ),
      creditBalance: JsonHelpers.parseDouble(json['creditBalance']),
      noShowAt: JsonHelpers.parseDateTime(json['noShowAt']),
    );
  }

  final String id;
  final String? userId;
  final String? username;
  final String customerName;
  final String? phone;
  final String? cccd;
  final String? cccdDate;
  final String? cccdPlace;
  final String? dob;
  final String? cccdFront;
  final String? cccdBack;
  final String? profileCccdFront;
  final String? profileCccdBack;
  final bool cccdFromProfile;
  final String roomId;
  final String? roomName;
  final String checkIn;
  final String checkOut;
  final int nights;
  final List<String> addons;
  final double minibar;
  final double totalAmount;
  final double depositAmount;
  final String? depositMethod;
  final String? paymentPlan;
  final String? guaranteeType;
  final double paidAmount;
  final double remainingAmount;
  final String status;
  final String? createdAt;
  final DateTime? createdAtInstant;
  final String? sagaId;
  final String? idempotencyKey;
  final DateTime? holdExpiresAt;
  final String? cancelReason;
  final DateTime? cancelledAt;
  final int? guestCount;
  final String? appliedLoyaltyTier;
  final int loyaltyDiscountPercent;
  final double loyaltyDiscountAmount;
  final String? cancellationPolicyCode;
  final String? lateArrivalNote;
  final int rescheduleCount;
  final String? previousCheckIn;
  final String? previousCheckOut;
  final double cancellationFee;
  final double refundAmount;
  final String refundStatus;
  final double creditBalance;
  final DateTime? noShowAt;

  bool get isHolding => status == BookingStatus.holding;
  bool get isPendingPaymentVerification =>
      status == BookingStatus.pendingPaymentVerification;
  bool get isPendingCheckIn => status == BookingStatus.pendingCheckIn;
  bool get isCheckedIn => status == BookingStatus.checkedIn;
  bool get isCompleted => status == BookingStatus.completed;
  bool get isExpiredHold => status == BookingStatus.expiredHold;
  bool get isCancelled => status == BookingStatus.cancelled;
  bool get isNoShow => status == BookingStatus.noShow;

  bool get hasCccdImages =>
      (cccdFront != null && cccdFront!.trim().isNotEmpty) ||
      (cccdBack != null && cccdBack!.trim().isNotEmpty);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'customerName': customerName,
      'phone': phone,
      'cccd': cccd,
      'cccdDate': cccdDate,
      'cccdPlace': cccdPlace,
      'dob': dob,
      'cccdFront': cccdFront,
      'cccdBack': cccdBack,
      'roomId': roomId,
      'roomName': roomName,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'nights': nights,
      'addons': List<String>.from(addons),
      'minibar': minibar,
      'totalAmount': totalAmount,
      'depositAmount': depositAmount,
      'depositMethod': depositMethod,
      if (paymentPlan != null) 'paymentPlan': paymentPlan,
      if (guaranteeType != null) 'guaranteeType': guaranteeType,
      'paidAmount': paidAmount,
      'remainingAmount': remainingAmount,
      'status': status,
      'createdAt': createdAt,
      'createdAtInstant': createdAtInstant?.toUtc().toIso8601String(),
      if (guestCount != null) 'guestCount': guestCount,
      if (appliedLoyaltyTier != null) 'appliedLoyaltyTier': appliedLoyaltyTier,
      if (loyaltyDiscountPercent > 0)
        'loyaltyDiscountPercent': loyaltyDiscountPercent,
      if (loyaltyDiscountAmount > 0)
        'loyaltyDiscountAmount': loyaltyDiscountAmount,
      if (cancellationPolicyCode != null)
        'cancellationPolicyCode': cancellationPolicyCode,
      if (lateArrivalNote != null) 'lateArrivalNote': lateArrivalNote,
      if (rescheduleCount > 0) 'rescheduleCount': rescheduleCount,
      if (previousCheckIn != null) 'previousCheckIn': previousCheckIn,
      if (previousCheckOut != null) 'previousCheckOut': previousCheckOut,
      if (cancellationFee > 0) 'cancellationFee': cancellationFee,
      if (refundAmount > 0) 'refundAmount': refundAmount,
      if (refundStatus != 'NONE') 'refundStatus': refundStatus,
      if (creditBalance > 0) 'creditBalance': creditBalance,
      if (noShowAt != null) 'noShowAt': noShowAt!.toUtc().toIso8601String(),
    };
  }

  BookingModel copyWith({
    String? id,
    String? userId,
    String? username,
    String? customerName,
    String? phone,
    String? cccd,
    String? cccdDate,
    String? cccdPlace,
    String? dob,
    String? cccdFront,
    String? cccdBack,
    String? profileCccdFront,
    String? profileCccdBack,
    bool? cccdFromProfile,
    String? roomId,
    String? roomName,
    String? checkIn,
    String? checkOut,
    int? nights,
    List<String>? addons,
    double? minibar,
    double? totalAmount,
    double? depositAmount,
    String? depositMethod,
    String? paymentPlan,
    String? guaranteeType,
    double? paidAmount,
    double? remainingAmount,
    String? status,
    String? createdAt,
    DateTime? createdAtInstant,
    String? sagaId,
    String? idempotencyKey,
    DateTime? holdExpiresAt,
    String? cancelReason,
    DateTime? cancelledAt,
    int? guestCount,
    String? appliedLoyaltyTier,
    int? loyaltyDiscountPercent,
    double? loyaltyDiscountAmount,
    String? cancellationPolicyCode,
    String? lateArrivalNote,
    int? rescheduleCount,
    String? previousCheckIn,
    String? previousCheckOut,
    double? cancellationFee,
    double? refundAmount,
    String? refundStatus,
    double? creditBalance,
    DateTime? noShowAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      cccd: cccd ?? this.cccd,
      cccdDate: cccdDate ?? this.cccdDate,
      cccdPlace: cccdPlace ?? this.cccdPlace,
      dob: dob ?? this.dob,
      cccdFront: cccdFront ?? this.cccdFront,
      cccdBack: cccdBack ?? this.cccdBack,
      profileCccdFront: profileCccdFront ?? this.profileCccdFront,
      profileCccdBack: profileCccdBack ?? this.profileCccdBack,
      cccdFromProfile: cccdFromProfile ?? this.cccdFromProfile,
      roomId: roomId ?? this.roomId,
      roomName: roomName ?? this.roomName,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      nights: nights ?? this.nights,
      addons: addons != null ? List<String>.unmodifiable(addons) : this.addons,
      minibar: minibar ?? this.minibar,
      totalAmount: totalAmount ?? this.totalAmount,
      depositAmount: depositAmount ?? this.depositAmount,
      depositMethod: depositMethod ?? this.depositMethod,
      paymentPlan: paymentPlan ?? this.paymentPlan,
      guaranteeType: guaranteeType ?? this.guaranteeType,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      createdAtInstant: createdAtInstant ?? this.createdAtInstant,
      sagaId: sagaId ?? this.sagaId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      holdExpiresAt: holdExpiresAt ?? this.holdExpiresAt,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      guestCount: guestCount ?? this.guestCount,
      appliedLoyaltyTier: appliedLoyaltyTier ?? this.appliedLoyaltyTier,
      loyaltyDiscountPercent:
          loyaltyDiscountPercent ?? this.loyaltyDiscountPercent,
      loyaltyDiscountAmount:
          loyaltyDiscountAmount ?? this.loyaltyDiscountAmount,
      cancellationPolicyCode:
          cancellationPolicyCode ?? this.cancellationPolicyCode,
      lateArrivalNote: lateArrivalNote ?? this.lateArrivalNote,
      rescheduleCount: rescheduleCount ?? this.rescheduleCount,
      previousCheckIn: previousCheckIn ?? this.previousCheckIn,
      previousCheckOut: previousCheckOut ?? this.previousCheckOut,
      cancellationFee: cancellationFee ?? this.cancellationFee,
      refundAmount: refundAmount ?? this.refundAmount,
      refundStatus: refundStatus ?? this.refundStatus,
      creditBalance: creditBalance ?? this.creditBalance,
      noShowAt: noShowAt ?? this.noShowAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookingModel &&
        other.id == id &&
        other.userId == userId &&
        other.username == username &&
        other.customerName == customerName &&
        other.phone == phone &&
        other.cccd == cccd &&
        other.cccdDate == cccdDate &&
        other.cccdPlace == cccdPlace &&
        other.dob == dob &&
        other.cccdFront == cccdFront &&
        other.cccdBack == cccdBack &&
        other.profileCccdFront == profileCccdFront &&
        other.profileCccdBack == profileCccdBack &&
        other.cccdFromProfile == cccdFromProfile &&
        other.roomId == roomId &&
        other.roomName == roomName &&
        other.checkIn == checkIn &&
        other.checkOut == checkOut &&
        other.nights == nights &&
        listEquals(other.addons, addons) &&
        other.minibar == minibar &&
        other.totalAmount == totalAmount &&
        other.depositAmount == depositAmount &&
        other.depositMethod == depositMethod &&
        other.paymentPlan == paymentPlan &&
        other.guaranteeType == guaranteeType &&
        other.paidAmount == paidAmount &&
        other.remainingAmount == remainingAmount &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.createdAtInstant == createdAtInstant &&
        other.sagaId == sagaId &&
        other.idempotencyKey == idempotencyKey &&
        other.holdExpiresAt == holdExpiresAt &&
        other.cancelReason == cancelReason &&
        other.cancelledAt == cancelledAt &&
        other.guestCount == guestCount &&
        other.appliedLoyaltyTier == appliedLoyaltyTier &&
        other.loyaltyDiscountPercent == loyaltyDiscountPercent &&
        other.loyaltyDiscountAmount == loyaltyDiscountAmount &&
        other.cancellationPolicyCode == cancellationPolicyCode &&
        other.lateArrivalNote == lateArrivalNote &&
        other.rescheduleCount == rescheduleCount &&
        other.previousCheckIn == previousCheckIn &&
        other.previousCheckOut == previousCheckOut &&
        other.cancellationFee == cancellationFee &&
        other.refundAmount == refundAmount &&
        other.refundStatus == refundStatus &&
        other.creditBalance == creditBalance &&
        other.noShowAt == noShowAt;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        userId,
        username,
        customerName,
        phone,
        cccd,
        cccdDate,
        cccdPlace,
        dob,
        cccdFront,
        cccdBack,
        profileCccdFront,
        profileCccdBack,
        cccdFromProfile,
        roomId,
        roomName,
        checkIn,
        checkOut,
        nights,
        Object.hashAll(addons),
        minibar,
        totalAmount,
        depositAmount,
        depositMethod,
        paymentPlan,
        guaranteeType,
        paidAmount,
        remainingAmount,
        status,
        createdAt,
        createdAtInstant,
        sagaId,
        idempotencyKey,
        holdExpiresAt,
        cancelReason,
        cancelledAt,
        guestCount,
        appliedLoyaltyTier,
        loyaltyDiscountPercent,
        loyaltyDiscountAmount,
        cancellationPolicyCode,
        lateArrivalNote,
        rescheduleCount,
        previousCheckIn,
        previousCheckOut,
        cancellationFee,
        refundAmount,
        refundStatus,
        creditBalance,
        noShowAt,
      ]);

  @override
  String toString() =>
      'BookingModel(id: $id, roomId: $roomId, customerName: $customerName, status: $status)';
}
