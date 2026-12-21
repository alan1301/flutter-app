import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Shift handover / customer care note attached to a guest CRM profile.
class CustomerNoteModel {
  const CustomerNoteModel({
    required this.id,
    this.category = 'GENERAL',
    required this.content,
    this.createdBy,
    this.createdByRole,
    this.createdAt,
  });

  factory CustomerNoteModel.fromJson(Map<String, dynamic> json) {
    return CustomerNoteModel(
      id: JsonHelpers.parseString(json['id']),
      category: JsonHelpers.parseString(json['category'], fallback: 'GENERAL'),
      content: JsonHelpers.parseString(json['content']),
      createdBy: JsonHelpers.parseNullableString(json['createdBy']),
      createdByRole: JsonHelpers.parseNullableString(json['createdByRole']),
      createdAt: JsonHelpers.parseNullableString(json['createdAt']),
    );
  }

  final String id;
  final String category;
  final String content;
  final String? createdBy;
  final String? createdByRole;
  final String? createdAt;
}

/// Summary record returned by `GET /api/public/customers` and `/lookup`.
class CustomerSummaryModel {
  const CustomerSummaryModel({
    required this.id,
    this.userId,
    this.username,
    required this.fullName,
    this.phone,
    this.email,
    this.dob,
    this.gender,
    this.nationality,
    this.address,
    this.cccd,
    this.cccdDate,
    this.cccdPlace,
    this.hasCccdImages = false,
    this.preferredChannel = 'PHONE',
    this.companyName,
    this.taxCode,
    this.preferences = const [],
    this.flagStatus = 'NONE',
    this.flagReason,
    this.totalBookings = 0,
    this.completedStays = 0,
    this.activeStays = 0,
    this.cancelledCount = 0,
    this.totalSpent = 0.0,
    this.lastStayDate,
    this.lastRoomId,
    this.autoTier = 'NEW',
    this.tierOverride,
    this.tierOverrideReason,
    this.tierOverrideBy,
    this.tierOverrideAt,
    this.effectiveTier = 'NEW',
    this.effectiveTierLabel = 'Khách mới',
    this.discountPercent = 0,
    this.upcomingBirthday = false,
    this.careNoteCount = 0,
  });

  factory CustomerSummaryModel.fromJson(Map<String, dynamic> json) {
    return CustomerSummaryModel(
      id: JsonHelpers.parseString(json['id']),
      userId: JsonHelpers.parseNullableString(json['userId']),
      username: JsonHelpers.parseNullableString(json['username']),
      fullName: JsonHelpers.parseString(json['fullName']),
      phone: JsonHelpers.parseNullableString(json['phone']),
      email: JsonHelpers.parseNullableString(json['email']),
      dob: JsonHelpers.parseNullableString(json['dob']),
      gender: JsonHelpers.parseNullableString(json['gender']),
      nationality: JsonHelpers.parseNullableString(json['nationality']),
      address: JsonHelpers.parseNullableString(json['address']),
      cccd: JsonHelpers.parseNullableString(json['cccd']),
      cccdDate: JsonHelpers.parseNullableString(json['cccdDate']),
      cccdPlace: JsonHelpers.parseNullableString(json['cccdPlace']),
      hasCccdImages: JsonHelpers.parseBool(json['hasCccdImages']),
      preferredChannel: JsonHelpers.parseString(
        json['preferredChannel'],
        fallback: 'PHONE',
      ),
      companyName: JsonHelpers.parseNullableString(json['companyName']),
      taxCode: JsonHelpers.parseNullableString(json['taxCode']),
      preferences: JsonHelpers.parseStringList(json['preferences']),
      flagStatus: JsonHelpers.parseString(json['flagStatus'], fallback: 'NONE'),
      flagReason: JsonHelpers.parseNullableString(json['flagReason']),
      totalBookings: JsonHelpers.parseInt(json['totalBookings']),
      completedStays: JsonHelpers.parseInt(json['completedStays']),
      activeStays: JsonHelpers.parseInt(json['activeStays']),
      cancelledCount: JsonHelpers.parseInt(json['cancelledCount']),
      totalSpent: JsonHelpers.parseDouble(json['totalSpent']),
      lastStayDate: JsonHelpers.parseNullableString(json['lastStayDate']),
      lastRoomId: JsonHelpers.parseNullableString(json['lastRoomId']),
      autoTier: JsonHelpers.parseString(json['autoTier'], fallback: 'NEW'),
      tierOverride: JsonHelpers.parseNullableString(json['tierOverride']),
      tierOverrideReason: JsonHelpers.parseNullableString(
        json['tierOverrideReason'],
      ),
      tierOverrideBy: JsonHelpers.parseNullableString(json['tierOverrideBy']),
      tierOverrideAt: JsonHelpers.parseNullableString(json['tierOverrideAt']),
      effectiveTier: JsonHelpers.parseString(
        json['effectiveTier'],
        fallback: 'NEW',
      ),
      effectiveTierLabel: JsonHelpers.parseString(
        json['effectiveTierLabel'],
        fallback: 'Khách mới',
      ),
      discountPercent: JsonHelpers.parseInt(json['discountPercent']),
      upcomingBirthday: JsonHelpers.parseBool(json['upcomingBirthday']),
      careNoteCount: JsonHelpers.parseInt(json['careNoteCount']),
    );
  }

  final String id;
  final String? userId;
  final String? username;
  final String fullName;
  final String? phone;
  final String? email;
  final String? dob;
  final String? gender;
  final String? nationality;
  final String? address;
  final String? cccd;
  final String? cccdDate;
  final String? cccdPlace;
  final bool hasCccdImages;
  final String preferredChannel;
  final String? companyName;
  final String? taxCode;
  final List<String> preferences;
  final String flagStatus;
  final String? flagReason;
  final int totalBookings;
  final int completedStays;
  final int activeStays;
  final int cancelledCount;
  final double totalSpent;
  final String? lastStayDate;
  final String? lastRoomId;
  final String autoTier;
  final String? tierOverride;
  final String? tierOverrideReason;
  final String? tierOverrideBy;
  final String? tierOverrideAt;
  final String effectiveTier;
  final String effectiveTierLabel;
  final int discountPercent;
  final bool upcomingBirthday;
  final int careNoteCount;

  bool get isReturningGuest => completedStays > 0;
  bool get hasManualTierOverride =>
      tierOverride != null && tierOverride!.trim().isNotEmpty;
}

/// KPI aggregate metrics returned alongside the customer list.
class CustomerKpiModel {
  const CustomerKpiModel({
    this.totalCustomers = 0,
    this.returningCustomers = 0,
    this.goldOrVipCount = 0,
    this.upcomingBirthdays = 0,
    this.watchlistCount = 0,
  });

  factory CustomerKpiModel.fromJson(Map<String, dynamic> json) {
    return CustomerKpiModel(
      totalCustomers: JsonHelpers.parseInt(json['totalCustomers']),
      returningCustomers: JsonHelpers.parseInt(json['returningCustomers']),
      goldOrVipCount: JsonHelpers.parseInt(json['goldOrVipCount']),
      upcomingBirthdays: JsonHelpers.parseInt(json['upcomingBirthdays']),
      watchlistCount: JsonHelpers.parseInt(json['watchlistCount']),
    );
  }

  final int totalCustomers;
  final int returningCustomers;
  final int goldOrVipCount;
  final int upcomingBirthdays;
  final int watchlistCount;
}

/// Response wrapper for `GET /api/public/customers`.
class CustomerListResponse {
  const CustomerListResponse({
    this.items = const [],
    this.kpi = const CustomerKpiModel(),
  });

  factory CustomerListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <CustomerSummaryModel>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          items.add(CustomerSummaryModel.fromJson(raw));
        } else if (raw is Map) {
          items.add(
            CustomerSummaryModel.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      }
    }
    final rawKpi = json['kpi'];
    final kpi = rawKpi is Map<String, dynamic>
        ? CustomerKpiModel.fromJson(rawKpi)
        : rawKpi is Map
            ? CustomerKpiModel.fromJson(Map<String, dynamic>.from(rawKpi))
            : const CustomerKpiModel();

    return CustomerListResponse(items: items, kpi: kpi);
  }

  final List<CustomerSummaryModel> items;
  final CustomerKpiModel kpi;
}

/// Full customer detail returned by `GET /api/public/customers/{id}`.
class CustomerDetailModel {
  const CustomerDetailModel({
    required this.profile,
    this.cccdFront,
    this.cccdBack,
    this.careNotes = const [],
    this.bookings = const [],
  });

  factory CustomerDetailModel.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profile'];
    final profileMap = rawProfile is Map<String, dynamic>
        ? rawProfile
        : rawProfile is Map
            ? Map<String, dynamic>.from(rawProfile)
            : <String, dynamic>{};

    final rawNotes = json['careNotes'];
    final careNotes = <CustomerNoteModel>[];
    if (rawNotes is List) {
      for (final item in rawNotes) {
        if (item is Map<String, dynamic>) {
          careNotes.add(CustomerNoteModel.fromJson(item));
        } else if (item is Map) {
          careNotes.add(
            CustomerNoteModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawBookings = json['bookings'];
    final bookings = <BookingModel>[];
    if (rawBookings is List) {
      for (final item in rawBookings) {
        if (item is Map<String, dynamic>) {
          bookings.add(BookingModel.fromJson(item));
        } else if (item is Map) {
          bookings.add(BookingModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return CustomerDetailModel(
      profile: CustomerSummaryModel.fromJson(profileMap),
      cccdFront: JsonHelpers.parseNullableString(json['cccdFront']),
      cccdBack: JsonHelpers.parseNullableString(json['cccdBack']),
      careNotes: careNotes,
      bookings: bookings,
    );
  }

  final CustomerSummaryModel profile;
  final String? cccdFront;
  final String? cccdBack;
  final List<CustomerNoteModel> careNotes;
  final List<BookingModel> bookings;
}
