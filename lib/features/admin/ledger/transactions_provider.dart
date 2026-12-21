import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_repository.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/financial_summary_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

/// Immutable Riverpod state holding admin financial transactions and ledger KPIs.
@immutable
class TransactionsState {
  const TransactionsState({
    this.transactions = const [],
    this.financialSummary,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.confirmingIds = const {},
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<TransactionModel> transactions;
  final FinancialSummaryModel? financialSummary;
  final bool isLoading;
  final bool isRefreshing;
  final bool isSubmitting;
  final Set<String> confirmingIds;
  final bool hasLoaded;
  final String? errorMessage;

  static bool isCardMethod(String method) {
    final m = method.trim();
    return m == PaymentMethod.creditCard || m == 'Thẻ POS' || m == 'POS';
  }

  /// Number of VietQR/pending transactions awaiting cashier confirmation.
  int get pendingConfirmationCount =>
      financialSummary?.pendingTransactionCount ??
      transactions
          .where((t) => t.status == TransactionStatus.pendingConfirmation)
          .length;

  /// Total approved transaction count across all DB records when summary is available.
  int get approvedTransactionCount =>
      financialSummary?.approvedTransactionCount ??
      confirmedTransactions.length;

  /// Confirmed transactions eligible for revenue calculation.
  List<TransactionModel> get confirmedTransactions => transactions
      .where((t) => t.isConfirmedTransaction)
      .toList(growable: false);

  /// Total cash & bank revenue already collected into the ledger.
  double get totalCollected =>
      financialSummary?.totalCollected ??
      confirmedTransactions.fold<double>(0.0, (sum, tx) => sum + tx.amount);

  /// Confirmed transactions paid via VietQR.
  List<TransactionModel> get confirmedVietQrTransactions =>
      confirmedTransactions
          .where((t) => t.method == PaymentMethod.vietQr)
          .toList(growable: false);

  int get vietQrApprovedCount =>
      financialSummary?.vietQrApprovedCount ??
      confirmedVietQrTransactions.length;

  /// Total confirmed amount collected via VietQR.
  double get totalVietQr =>
      financialSummary?.vietQrTotal ??
      confirmedVietQrTransactions.fold<double>(
        0.0,
        (sum, tx) => sum + tx.amount,
      );

  /// Confirmed transactions paid in cash at the front desk.
  List<TransactionModel> get confirmedCashTransactions => confirmedTransactions
      .where((t) => t.method == PaymentMethod.cash)
      .toList(growable: false);

  int get cashApprovedCount =>
      financialSummary?.cashApprovedCount ?? confirmedCashTransactions.length;

  /// Total confirmed amount collected in cash.
  double get totalCash =>
      financialSummary?.cashTotal ??
      confirmedCashTransactions.fold<double>(
        0.0,
        (sum, tx) => sum + tx.amount,
      );

  /// Confirmed transactions paid by credit card / POS terminal.
  List<TransactionModel> get confirmedCardTransactions => confirmedTransactions
      .where((t) => isCardMethod(t.method))
      .toList(growable: false);

  int get cardApprovedCount =>
      financialSummary?.cardApprovedCount ?? confirmedCardTransactions.length;

  /// Total confirmed amount collected via card / POS.
  double get totalCard =>
      financialSummary?.cardTotal ??
      confirmedCardTransactions.fold<double>(
        0.0,
        (sum, tx) => sum + tx.amount,
      );

  /// Whether [txId] currently has an in-flight confirmation request.
  bool isConfirming(String txId) => confirmingIds.contains(txId);

  TransactionsState copyWith({
    List<TransactionModel>? transactions,
    FinancialSummaryModel? financialSummary,
    bool clearSummary = false,
    bool? isLoading,
    bool? isRefreshing,
    bool? isSubmitting,
    Set<String>? confirmingIds,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionsState(
      transactions: transactions ?? this.transactions,
      financialSummary:
          clearSummary ? null : (financialSummary ?? this.financialSummary),
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      confirmingIds: confirmingIds ?? this.confirmingIds,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionsState &&
        listEquals(other.transactions, transactions) &&
        identical(other.financialSummary, financialSummary) &&
        other.isLoading == isLoading &&
        other.isRefreshing == isRefreshing &&
        other.isSubmitting == isSubmitting &&
        setEquals(other.confirmingIds, confirmingIds) &&
        other.hasLoaded == hasLoaded &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(transactions),
        financialSummary,
        isLoading,
        isRefreshing,
        isSubmitting,
        Object.hashAllUnordered(confirmingIds),
        hasLoaded,
        errorMessage,
      );
}

/// Riverpod notifier managing financial transactions, manual ledger entries, and VietQR approvals.
class TransactionsNotifier extends Notifier<TransactionsState> {
  Future<void>? _loadFuture;

  @override
  TransactionsState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const TransactionsState();
      }
    });
    return const TransactionsState();
  }

  /// Loads transactions via `GET /public/transactions`, deduplicating concurrent calls.
  Future<void> loadTransactions({bool force = false}) {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const TransactionsState();
      return Future.value();
    }

    if (!force) {
      if (state.hasLoaded) return Future.value();
      if (_loadFuture != null) return _loadFuture!;
    }

    final future = _fetchTransactions(isRefresh: false);
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  /// Refreshes transactions from backend without discarding existing rows on transient errors.
  Future<void> refresh({bool suppressError = false}) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const TransactionsState();
      return;
    }
    await _fetchTransactions(isRefresh: true, suppressError: suppressError);
  }

  /// Records a manual direct cash/VietQR/card transaction linked to [bookingId] (defaults to `'THU-LE'`).
  Future<TransactionModel?> createManualTransaction({
    required String customerName,
    required double amount,
    required String method,
    required String reason,
    String category = TransactionCategory.service,
    String bookingId = 'THU-LE',
    String? staffName,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);

    final now = DateTime.now();
    final resolvedStaff = (staffName != null && staffName.trim().isNotEmpty)
        ? staffName.trim()
        : _resolveCurrentStaffName();
    final normalizedBookingId =
        bookingId.trim().isNotEmpty ? bookingId.trim() : 'THU-LE';
    final normalizedCategory = category.trim().toUpperCase() ==
            TransactionCategory.room
        ? TransactionCategory.room
        : TransactionCategory.service;

    final payload = TransactionModel(
      id: '',
      bookingId: normalizedBookingId,
      customerName: customerName.trim().toUpperCase(),
      type: reason.trim(),
      method: method,
      amount: amount,
      date: DateFormat('HH:mm:ss dd/MM/yyyy').format(now),
      year: now.year,
      month: now.month,
      staff: resolvedStaff,
      status: TransactionStatus.completed,
      category: normalizedCategory,
      createdAtInstant: now.toUtc(),
    );

    try {
      final saved =
          await ref.read(transactionsRepositoryProvider).createTransaction(payload);
      if (!ref.mounted) return null;

      final updated = <TransactionModel>[
        saved,
        for (final tx in state.transactions)
          if (tx.id != saved.id) tx,
      ];
      state = state.copyWith(
        transactions: List<TransactionModel>.unmodifiable(updated),
        isSubmitting: false,
        hasLoaded: true,
        clearError: true,
      );
      ref.read(transactionsRepositoryProvider).getFinancialSummary().then((s) {
        if (s != null && ref.mounted) {
          state = state.copyWith(financialSummary: s);
        }
      }).catchError((_) {});
      return saved;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: AppL10n.tr(
          'Không thể ghi nhận giao dịch lúc này.',
          'Unable to record transaction right now.',
        ),
      );
      return null;
    }
  }

  /// Confirms a pending VietQR transaction via `PUT /public/transactions/{id}/confirm`
  /// and synchronizes both transactions and bookings.
  Future<TransactionModel?> confirmTransaction(String txId) async {
    if (state.confirmingIds.contains(txId)) return null;

    state = state.copyWith(
      confirmingIds: Set<String>.unmodifiable({...state.confirmingIds, txId}),
      clearError: true,
    );

    try {
      final confirmed =
          await ref.read(transactionsRepositoryProvider).confirmTransaction(txId);
      if (!ref.mounted) return null;

      final hasExisting = state.transactions.any((t) => t.id == confirmed.id);
      final updatedList = hasExisting
          ? [
              for (final t in state.transactions)
                if (t.id == confirmed.id) confirmed else t,
            ]
          : [confirmed, ...state.transactions];

      state = state.copyWith(
        transactions: List<TransactionModel>.unmodifiable(updatedList),
        hasLoaded: true,
        clearError: true,
      );

      await Future.wait([
        refresh(suppressError: true).catchError((_) {}),
        ref.read(bookingsProvider.notifier).refresh().catchError((_) {}),
      ]);

      return confirmed;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(errorMessage: e.message);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể xác nhận giao dịch lúc này.',
          'Unable to confirm transaction right now.',
        ),
      );
      return null;
    } finally {
      if (ref.mounted) {
        final nextIds = Set<String>.from(state.confirmingIds)..remove(txId);
        state = state.copyWith(
          confirmingIds: Set<String>.unmodifiable(nextIds),
        );
      }
    }
  }

  String _resolveCurrentStaffName() {
    final effective = ref.read(adminContextProvider).effectiveStaff;
    if (effective != null && effective.displayName.trim().isNotEmpty) {
      return effective.displayName.trim();
    }
    final authUser = ref.read(authProvider).user;
    if (authUser != null && authUser.displayName.trim().isNotEmpty) {
      return authUser.displayName.trim();
    }
    return 'Thủ quỹ';
  }

  Future<void> _fetchTransactions({
    required bool isRefresh,
    bool suppressError = false,
  }) async {
    state = state.copyWith(
      isLoading: !isRefresh,
      isRefreshing: isRefresh,
      clearError: true,
    );
    try {
      final repo = ref.read(transactionsRepositoryProvider);
      final results = await Future.wait([
        repo.getTransactions(),
        repo.getFinancialSummary().catchError((_) => null),
      ]);
      final fetched = results[0] as List<TransactionModel>;
      final summary = results[1] as FinancialSummaryModel?;
      if (!ref.mounted) return;
      state = state.copyWith(
        transactions: List<TransactionModel>.unmodifiable(fetched),
        financialSummary: summary ?? state.financialSummary,
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        clearError: true,
      );
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: suppressError ? state.errorMessage : e.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: suppressError
            ? state.errorMessage
            : AppL10n.tr(
                'Không thể tải danh sách giao dịch lúc này.',
                'Unable to load transactions right now.',
              ),
      );
    }
  }
}

/// Primary admin financial transactions state provider.
final transactionsProvider =
    NotifierProvider<TransactionsNotifier, TransactionsState>(
  TransactionsNotifier.new,
);
