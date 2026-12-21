import 'package:hotel_mobile_app/models/json_helpers.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Per-channel revenue summary matching `FinancialSummaryDto.ChannelBreakdown`.
class ChannelBreakdownModel {
  const ChannelBreakdownModel({
    required this.method,
    this.totalAmount = 0.0,
    this.approvedCount = 0,
    this.pendingCount = 0,
    this.pendingAmount = 0.0,
  });

  factory ChannelBreakdownModel.fromJson(Map<String, dynamic> json) {
    return ChannelBreakdownModel(
      method: JsonHelpers.parseString(json['method']),
      totalAmount: JsonHelpers.parseDouble(json['totalAmount']),
      approvedCount: JsonHelpers.parseInt(json['approvedCount']),
      pendingCount: JsonHelpers.parseInt(json['pendingCount']),
      pendingAmount: JsonHelpers.parseDouble(json['pendingAmount']),
    );
  }

  final String method;
  final double totalAmount;
  final int approvedCount;
  final int pendingCount;
  final double pendingAmount;
}

/// Yearly revenue summary matching `FinancialSummaryDto.YearlyRevenue`.
class YearlyRevenueSummaryModel {
  const YearlyRevenueSummaryModel({
    required this.year,
    this.roomRevenue = 0.0,
    this.serviceRevenue = 0.0,
    this.depositCollected = 0.0,
    this.total = 0.0,
    this.txCount = 0,
    this.bookings = 0,
    this.nights = 0,
  });

  factory YearlyRevenueSummaryModel.fromJson(Map<String, dynamic> json) {
    return YearlyRevenueSummaryModel(
      year: JsonHelpers.parseInt(json['year']),
      roomRevenue: JsonHelpers.parseDouble(json['roomRevenue']),
      serviceRevenue: JsonHelpers.parseDouble(json['serviceRevenue']),
      depositCollected: JsonHelpers.parseDouble(json['depositCollected']),
      total: JsonHelpers.parseDouble(json['total']),
      txCount: JsonHelpers.parseInt(json['txCount']),
      bookings: JsonHelpers.parseInt(json['bookings']),
      nights: JsonHelpers.parseInt(json['nights']),
    );
  }

  final int year;
  final double roomRevenue;
  final double serviceRevenue;
  final double depositCollected;
  final double total;
  final int txCount;
  final int bookings;
  final int nights;
}

/// Monthly revenue summary matching `FinancialSummaryDto.MonthlyRevenue`.
class MonthlyRevenueSummaryModel {
  const MonthlyRevenueSummaryModel({
    required this.year,
    required this.month,
    this.roomRevenue = 0.0,
    this.serviceRevenue = 0.0,
    this.depositCollected = 0.0,
    this.total = 0.0,
    this.txCount = 0,
    this.bookings = 0,
    this.nights = 0,
    this.occ = 0,
    this.adr = 0,
  });

  factory MonthlyRevenueSummaryModel.fromJson(Map<String, dynamic> json) {
    return MonthlyRevenueSummaryModel(
      year: JsonHelpers.parseInt(json['year']),
      month: JsonHelpers.parseInt(json['month']),
      roomRevenue: JsonHelpers.parseDouble(json['roomRevenue']),
      serviceRevenue: JsonHelpers.parseDouble(json['serviceRevenue']),
      depositCollected: JsonHelpers.parseDouble(json['depositCollected']),
      total: JsonHelpers.parseDouble(json['total']),
      txCount: JsonHelpers.parseInt(json['txCount']),
      bookings: JsonHelpers.parseInt(json['bookings']),
      nights: JsonHelpers.parseInt(json['nights']),
      occ: JsonHelpers.parseInt(json['occ']),
      adr: JsonHelpers.parseInt(json['adr']),
    );
  }

  final int year;
  final int month;
  final double roomRevenue;
  final double serviceRevenue;
  final double depositCollected;
  final double total;
  final int txCount;
  final int bookings;
  final int nights;
  final int occ;
  final int adr;
}

/// Server-aggregated financial summary matching `GET /public/transactions/summary`.
class FinancialSummaryModel {
  const FinancialSummaryModel({
    this.totalCollected = 0.0,
    this.totalGrossCollected = 0.0,
    this.totalRefunded = 0.0,
    this.pendingRefundAmount = 0.0,
    this.pendingRefundCount = 0,
    this.totalPenaltyRevenue = 0.0,
    this.totalRoomRevenue = 0.0,
    this.totalServiceRevenue = 0.0,
    this.totalDepositCollected = 0.0,
    this.totalDepositHolding = 0.0,
    this.totalTransactionCount = 0,
    this.approvedTransactionCount = 0,
    this.pendingTransactionCount = 0,
    this.cancelledTransactionCount = 0,
    this.pendingDepositConfirmationCount = 0,
    this.pendingDepositTransactionCount = 0,
    this.pendingVietQrCount = 0,
    this.vietQrTotal = 0.0,
    this.cashTotal = 0.0,
    this.cardTotal = 0.0,
    this.otherChannelTotal = 0.0,
    this.channels = const {},
    this.yearly = const [],
    this.monthly = const [],
  });

  factory FinancialSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawChannels = json['channels'];
    final channels = <String, ChannelBreakdownModel>{};
    if (rawChannels is Map) {
      rawChannels.forEach((key, value) {
        if (value is Map) {
          channels[key.toString()] = ChannelBreakdownModel.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    final rawYearly = json['yearly'];
    final yearly = <YearlyRevenueSummaryModel>[];
    if (rawYearly is List) {
      for (final item in rawYearly) {
        if (item is Map) {
          yearly.add(
            YearlyRevenueSummaryModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    final rawMonthly = json['monthly'];
    final monthly = <MonthlyRevenueSummaryModel>[];
    if (rawMonthly is List) {
      for (final item in rawMonthly) {
        if (item is Map) {
          monthly.add(
            MonthlyRevenueSummaryModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    return FinancialSummaryModel(
      totalCollected: JsonHelpers.parseDouble(json['totalCollected']),
      totalGrossCollected: JsonHelpers.parseDouble(json['totalGrossCollected']),
      totalRefunded: JsonHelpers.parseDouble(json['totalRefunded']),
      pendingRefundAmount: JsonHelpers.parseDouble(json['pendingRefundAmount']),
      pendingRefundCount: JsonHelpers.parseInt(json['pendingRefundCount']),
      totalPenaltyRevenue: JsonHelpers.parseDouble(json['totalPenaltyRevenue']),
      totalRoomRevenue: JsonHelpers.parseDouble(json['totalRoomRevenue']),
      totalServiceRevenue: JsonHelpers.parseDouble(json['totalServiceRevenue']),
      totalDepositCollected:
          JsonHelpers.parseDouble(json['totalDepositCollected']),
      totalDepositHolding: JsonHelpers.parseDouble(json['totalDepositHolding']),
      totalTransactionCount:
          JsonHelpers.parseInt(json['totalTransactionCount']),
      approvedTransactionCount:
          JsonHelpers.parseInt(json['approvedTransactionCount']),
      pendingTransactionCount:
          JsonHelpers.parseInt(json['pendingTransactionCount']),
      cancelledTransactionCount:
          JsonHelpers.parseInt(json['cancelledTransactionCount']),
      pendingDepositConfirmationCount:
          JsonHelpers.parseInt(json['pendingDepositConfirmationCount']),
      pendingDepositTransactionCount:
          JsonHelpers.parseInt(json['pendingDepositTransactionCount']),
      pendingVietQrCount: JsonHelpers.parseInt(json['pendingVietQrCount']),
      vietQrTotal: JsonHelpers.parseDouble(json['vietQrTotal']),
      cashTotal: JsonHelpers.parseDouble(json['cashTotal']),
      cardTotal: JsonHelpers.parseDouble(json['cardTotal']),
      otherChannelTotal: JsonHelpers.parseDouble(json['otherChannelTotal']),
      channels: Map<String, ChannelBreakdownModel>.unmodifiable(channels),
      yearly: List<YearlyRevenueSummaryModel>.unmodifiable(yearly),
      monthly: List<MonthlyRevenueSummaryModel>.unmodifiable(monthly),
    );
  }

  final double totalCollected;
  final double totalGrossCollected;
  final double totalRefunded;
  final double pendingRefundAmount;
  final int pendingRefundCount;
  final double totalPenaltyRevenue;
  final double totalRoomRevenue;
  final double totalServiceRevenue;
  final double totalDepositCollected;
  final double totalDepositHolding;
  final int totalTransactionCount;
  final int approvedTransactionCount;
  final int pendingTransactionCount;
  final int cancelledTransactionCount;
  final int pendingDepositConfirmationCount;
  final int pendingDepositTransactionCount;
  final int pendingVietQrCount;
  final double vietQrTotal;
  final double cashTotal;
  final double cardTotal;
  final double otherChannelTotal;
  final Map<String, ChannelBreakdownModel> channels;
  final List<YearlyRevenueSummaryModel> yearly;
  final List<MonthlyRevenueSummaryModel> monthly;

  int get vietQrApprovedCount => channels['VietQR']?.approvedCount ?? 0;
  int get cashApprovedCount => channels['Tiền mặt']?.approvedCount ?? 0;
  int get cardApprovedCount => channels['Thẻ tín dụng']?.approvedCount ?? 0;
}

/// Paginated transactions envelope matching `PagedResponseDto<Transaction>`.
class PagedTransactionsResponse {
  const PagedTransactionsResponse({
    this.items = const [],
    this.totalElements = 0,
    this.totalPages = 0,
    this.page = 0,
    this.size = 20,
    this.hasNext = false,
    this.hasPrevious = false,
  });

  factory PagedTransactionsResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <TransactionModel>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(
            TransactionModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return PagedTransactionsResponse(
      items: List<TransactionModel>.unmodifiable(items),
      totalElements: JsonHelpers.parseInt(json['totalElements']),
      totalPages: JsonHelpers.parseInt(json['totalPages']),
      page: JsonHelpers.parseInt(json['page']),
      size: JsonHelpers.parseInt(json['size'], fallback: 20),
      hasNext: JsonHelpers.parseBool(json['hasNext']),
      hasPrevious: JsonHelpers.parseBool(json['hasPrevious']),
    );
  }

  final List<TransactionModel> items;
  final int totalElements;
  final int totalPages;
  final int page;
  final int size;
  final bool hasNext;
  final bool hasPrevious;
}
