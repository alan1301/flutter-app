import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Shift handover / customer care note attached to a guest CRM profile.
class CustomerNoteModel {
  const CustomerNoteModel({
    required this.id,
    this.category = 'CARE',
    required this.content,
    this.createdById,
    this.createdByName,
    this.createdByRole,
    this.createdAt,
  });

  factory CustomerNoteModel.fromJson(Map<String, dynamic> json) {
    final rawCategory =
        JsonHelpers.parseString(json['category'], fallback: 'CARE')
            .trim()
            .toUpperCase();
    return CustomerNoteModel(
      id: JsonHelpers.parseString(json['id']),
      category: rawCategory.isEmpty || rawCategory == 'GENERAL'
          ? 'CARE'
          : rawCategory,
      content: JsonHelpers.parseString(json['content']),
      createdById: JsonHelpers.parseNullableString(json['createdById']),
      createdByName: JsonHelpers.parseNullableString(json['createdByName']) ??
          JsonHelpers.parseNullableString(json['createdBy']),
      createdByRole: JsonHelpers.parseNullableString(json['createdByRole']),
      createdAt: JsonHelpers.parseNullableString(json['createdAt']),
    );
  }

  final String id;
  final String category;
  final String content;
  final String? createdById;
  final String? createdByName;
  final String? createdByRole;
  final String? createdAt;

  /// Compatibility alias for older callers expecting `createdBy`.
  String? get createdBy => createdByName;
}

/// Summary record returned by `GET /api/public/customers` and `/lookup`.
class CustomerSummaryModel {
  const CustomerSummaryModel({
    required this.id,
    this.userId,
    this.username,
    required this.fullName,
    this.phone,
    this.normalizedPhone,
    this.email,
    this.dob,
    this.gender,
    this.nationality,
    this.address,
    this.cccd,
    this.cccdDate,
    this.cccdPlace,
    this.hasAccount = false,
    this.hasCccdImages = false,
    this.preferredChannel = 'ZALO',
    this.companyName,
    this.taxCode,
    this.preferences = const [],
    this.flagStatus = 'NORMAL',
    this.flagReason,
    this.returningGuest = false,
    this.totalBookings = 0,
    this.completedStays = 0,
    this.activeBookings = 0,
    this.cancelledCount = 0,
    this.expiredHoldCount = 0,
    this.totalNights = 0,
    this.totalSpent = 0.0,
    this.averageSpend = 0.0,
    this.lastStayDate,
    this.lastRoomId,
    this.favoriteRoomType,
    this.favoriteAddon,
    this.trustScore = 100,
    this.computedTier = 'NEW',
    this.tierOverride,
    this.tierOverrideReason,
    this.tierOverrideBy,
    this.tierOverrideAt,
    this.effectiveTier = 'NEW',
    this.effectiveTierLabel = 'Khách mới',
    this.discountPercent = 0,
    this.upcomingBirthday = false,
    this.daysUntilBirthday,
    this.notesCount = 0,
  });

  factory CustomerSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawFlag =
        JsonHelpers.parseString(json['flagStatus'], fallback: 'NORMAL')
            .trim()
            .toUpperCase();
    final normalizedFlag =
        rawFlag.isEmpty || rawFlag == 'NONE' ? 'NORMAL' : rawFlag;

    final rawChannel =
        JsonHelpers.parseString(json['preferredChannel'], fallback: 'ZALO')
            .trim()
            .toUpperCase();
    final normalizedChannel = rawChannel.isEmpty ? 'ZALO' : rawChannel;

    return CustomerSummaryModel(
      id: JsonHelpers.parseString(json['id']),
      userId: JsonHelpers.parseNullableString(json['userId']),
      username: JsonHelpers.parseNullableString(json['username']),
      fullName: JsonHelpers.parseString(json['fullName']),
      phone: JsonHelpers.parseNullableString(json['phone']),
      normalizedPhone: JsonHelpers.parseNullableString(json['normalizedPhone']),
      email: JsonHelpers.parseNullableString(json['email']),
      dob: JsonHelpers.parseNullableString(json['dob']),
      gender: JsonHelpers.parseNullableString(json['gender']),
      nationality: JsonHelpers.parseNullableString(json['nationality']),
      address: JsonHelpers.parseNullableString(json['address']),
      cccd: JsonHelpers.parseNullableString(json['cccd']),
      cccdDate: JsonHelpers.parseNullableString(json['cccdDate']),
      cccdPlace: JsonHelpers.parseNullableString(json['cccdPlace']),
      hasAccount: JsonHelpers.parseBool(json['hasAccount']),
      hasCccdImages: JsonHelpers.parseBool(json['hasCccdImages']),
      preferredChannel: normalizedChannel,
      companyName: JsonHelpers.parseNullableString(json['companyName']),
      taxCode: JsonHelpers.parseNullableString(json['taxCode']),
      preferences: JsonHelpers.parseStringList(json['preferences']),
      flagStatus: normalizedFlag,
      flagReason: JsonHelpers.parseNullableString(json['flagReason']),
      returningGuest: JsonHelpers.parseBool(json['returningGuest']),
      totalBookings: JsonHelpers.parseInt(json['totalBookings']),
      completedStays: JsonHelpers.parseInt(json['completedStays']),
      activeBookings: JsonHelpers.parseInt(
        json['activeBookings'] ?? json['activeStays'],
      ),
      cancelledCount: JsonHelpers.parseInt(json['cancelledCount']),
      expiredHoldCount: JsonHelpers.parseInt(json['expiredHoldCount']),
      totalNights: JsonHelpers.parseInt(json['totalNights']),
      totalSpent: JsonHelpers.parseDouble(json['totalSpent']),
      averageSpend: JsonHelpers.parseDouble(json['averageSpend']),
      lastStayDate: JsonHelpers.parseNullableString(json['lastStayDate']),
      lastRoomId: JsonHelpers.parseNullableString(json['lastRoomId']),
      favoriteRoomType:
          JsonHelpers.parseNullableString(json['favoriteRoomType']),
      favoriteAddon: JsonHelpers.parseNullableString(json['favoriteAddon']),
      trustScore: JsonHelpers.parseInt(json['trustScore'], fallback: 100),
      computedTier: JsonHelpers.parseString(
        json['computedTier'] ?? json['autoTier'],
        fallback: 'NEW',
      ),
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
      daysUntilBirthday:
          JsonHelpers.parseNullableInt(json['daysUntilBirthday']),
      notesCount: JsonHelpers.parseInt(
        json['notesCount'] ?? json['careNoteCount'],
      ),
    );
  }

  final String id;
  final String? userId;
  final String? username;
  final String fullName;
  final String? phone;
  final String? normalizedPhone;
  final String? email;
  final String? dob;
  final String? gender;
  final String? nationality;
  final String? address;
  final String? cccd;
  final String? cccdDate;
  final String? cccdPlace;
  final bool hasAccount;
  final bool hasCccdImages;
  final String preferredChannel;
  final String? companyName;
  final String? taxCode;
  final List<String> preferences;
  final String flagStatus;
  final String? flagReason;
  final bool returningGuest;
  final int totalBookings;
  final int completedStays;
  final int activeBookings;
  final int cancelledCount;
  final int expiredHoldCount;
  final int totalNights;
  final double totalSpent;
  final double averageSpend;
  final String? lastStayDate;
  final String? lastRoomId;
  final String? favoriteRoomType;
  final String? favoriteAddon;
  final int trustScore;
  final String computedTier;
  final String? tierOverride;
  final String? tierOverrideReason;
  final String? tierOverrideBy;
  final String? tierOverrideAt;
  final String effectiveTier;
  final String effectiveTierLabel;
  final int discountPercent;
  final bool upcomingBirthday;
  final int? daysUntilBirthday;
  final int notesCount;

  /// Compatibility aliases for older callers.
  String get autoTier => computedTier;
  int get activeStays => activeBookings;
  int get careNoteCount => notesCount;

  bool get isReturningGuest => returningGuest || completedStays > 0;
  bool get hasManualTierOverride =>
      tierOverride != null && tierOverride!.trim().isNotEmpty;
}

/// KPI aggregate metrics returned alongside the customer list.
class CustomerKpiModel {
  const CustomerKpiModel({
    this.totalCustomers = 0,
    this.returningCustomers = 0,
    this.retentionRate = 0.0,
    this.vipAndGoldCount = 0,
    this.upcomingBirthdaysCount = 0,
    this.watchlistCount = 0,
    this.activeStaysCount = 0,
  });

  factory CustomerKpiModel.fromJson(Map<String, dynamic> json) {
    return CustomerKpiModel(
      totalCustomers: JsonHelpers.parseInt(json['totalCustomers']),
      returningCustomers: JsonHelpers.parseInt(json['returningCustomers']),
      retentionRate: JsonHelpers.parseDouble(json['retentionRate']),
      vipAndGoldCount: JsonHelpers.parseInt(
        json['vipAndGoldCount'] ?? json['goldOrVipCount'],
      ),
      upcomingBirthdaysCount: JsonHelpers.parseInt(
        json['upcomingBirthdaysCount'] ?? json['upcomingBirthdays'],
      ),
      watchlistCount: JsonHelpers.parseInt(json['watchlistCount']),
      activeStaysCount: JsonHelpers.parseInt(json['activeStaysCount']),
    );
  }

  final int totalCustomers;
  final int returningCustomers;
  final double retentionRate;
  final int vipAndGoldCount;
  final int upcomingBirthdaysCount;
  final int watchlistCount;
  final int activeStaysCount;

  /// Compatibility aliases for older callers.
  int get goldOrVipCount => vipAndGoldCount;
  int get upcomingBirthdays => upcomingBirthdaysCount;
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
