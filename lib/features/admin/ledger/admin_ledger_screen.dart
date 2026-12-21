import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/ledger/manual_tx_sheet.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/ledger/widgets/ledger_kpi_grid.dart';
import 'package:hotel_mobile_app/features/admin/ledger/widgets/ledger_transaction_card.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Admin Financial Ledger and VietQR deposit confirmation screen.
class AdminLedgerScreen extends ConsumerStatefulWidget {
  const AdminLedgerScreen({super.key});

  @override
  ConsumerState<AdminLedgerScreen> createState() => _AdminLedgerScreenState();
}

class _AdminLedgerScreenState extends ConsumerState<AdminLedgerScreen> {
  static const List<({String value, String label})> _methodChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: PaymentMethod.vietQr, label: 'VietQR'),
    (value: PaymentMethod.cash, label: 'Tiền mặt'),
    (value: PaymentMethod.creditCard, label: 'Thẻ tín dụng'),
  ];

  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: TransactionStatus.pendingConfirmation, label: 'Chờ xác nhận'),
    (value: TransactionStatus.completed, label: 'Đã hoàn tất'),
    (value: TransactionStatus.cancelled, label: 'Đã hủy'),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _methodFilter = 'ALL';
  String _statusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final txState = ref.read(transactionsProvider);
      if (!txState.hasLoaded && !txState.isLoading) {
        ref.read(transactionsProvider.notifier).loadTransactions();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionModel> _applyFilters(List<TransactionModel> transactions) {
    final q = _searchQuery.trim().toLowerCase();
    return transactions.where((tx) {
      final matchesSearch = q.isEmpty ||
          tx.id.toLowerCase().contains(q) ||
          (tx.bookingId?.toLowerCase().contains(q) ?? false) ||
          tx.customerName.toLowerCase().contains(q) ||
          tx.type.toLowerCase().contains(q);

      final matchesMethod = switch (_methodFilter) {
        'ALL' => true,
        PaymentMethod.creditCard => TransactionsState.isCardMethod(tx.method),
        _ => tx.method == _methodFilter,
      };

      final matchesStatus = switch (_statusFilter) {
        'ALL' => true,
        TransactionStatus.completed => tx.isConfirmedTransaction,
        _ => tx.status == _statusFilter,
      };

      return matchesSearch && matchesMethod && matchesStatus;
    }).toList(growable: false);
  }

  Future<void> _confirmAndApprove(TransactionModel tx) async {
    final refLabel = (tx.bookingId ?? '').trim().isNotEmpty
        ? context.tr(
            ' (Đơn ${DisplayFormatter.friendlyCode(tx.bookingId, prefix: 'BK')})',
            ' (Booking ${DisplayFormatter.friendlyCode(tx.bookingId, prefix: 'BK')})',
          )
        : '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          context.tr('Xác nhận đã thu tiền', 'Confirm Payment Received'),
        ),
        content: Text(
          context.tr(
            'Xác nhận đã nhận đủ ${CurrencyFormatter.formatVND(tx.amount)} của khách hàng ${tx.customerName}$refLabel?',
            'Confirm receipt of ${CurrencyFormatter.formatVND(tx.amount)} from ${tx.customerName}$refLabel?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            key: const Key('confirm_tx_dialog_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emeraldAction,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(context.tr('Xác Nhận Đã Thu', 'Confirm Received')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final result = await ref
        .read(transactionsProvider.notifier)
        .confirmTransaction(tx.id);
    if (!mounted) return;

    if (result != null) {
      ToastHelper.success(
        context,
        context.tr(
          'Giao dịch VietQR đã được duyệt và trừ vào số tiền còn lại của đơn đặt phòng.',
          'VietQR transfer approved and deducted from the booking balance.',
        ),
        title: context.tr(
          'Đã xác nhận nhận tiền cọc',
          'Deposit payment confirmed',
        ),
      );
    } else {
      final err = ref.read(transactionsProvider).errorMessage ??
          context.tr(
            'Không thể xác nhận giao dịch.',
            'Unable to confirm transaction.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Xác nhận thất bại', 'Confirmation failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final txState = ref.watch(transactionsProvider);
    final bookings = ref.watch(bookingsProvider.select((s) => s.bookings));

    final canConfirmPayment =
        adminCtx.checkPermission(PermissionKeys.manageFinances) ||
            adminCtx.checkPermission(PermissionKeys.roomCheckinCheckout);

    final pendingCount = txState.pendingConfirmationCount;
    final totalDepositHolding = txState.financialSummary?.totalDepositHolding ??
        bookings
            .where(
              (b) =>
                  b.status == BookingStatus.pendingCheckIn ||
                  b.status == BookingStatus.pendingPaymentVerification ||
                  b.status == BookingStatus.checkedIn,
            )
            .fold<double>(
              0.0,
              (sum, b) => sum + (b.paidAmount > 0 ? b.paidAmount : 0.0),
            );

    final filtered = _applyFilters(txState.transactions);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canConfirmPayment
          ? FloatingActionButton.extended(
              key: const Key('ledger_add_manual_tx_fab'),
              backgroundColor: AppColors.goldPrimary,
              foregroundColor: AppColors.textOnGold,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                context.tr('Thu Tiền Trực Tiếp', 'Record Payment'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () => showManualTxSheet(context),
            )
          : null,
      body: LuxuryRefreshIndicator(
        onRefresh: () =>
            ref.read(adminNotificationsProvider.notifier).manualSync(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
          children: [
            LedgerKpiGrid(
              totalCollected: txState.totalCollected,
              approvedCount: txState.approvedTransactionCount,
              vietQrTotal: txState.totalVietQr,
              vietQrConfirmedCount: txState.vietQrApprovedCount,
              pendingCount: pendingCount,
              cashTotal: txState.totalCash,
              cashCount: txState.cashApprovedCount,
              cardTotal: txState.totalCard,
              cardCount: txState.cardApprovedCount,
              depositHolding: totalDepositHolding,
              onTapPending: pendingCount > 0
                  ? () => setState(
                        () => _statusFilter =
                            TransactionStatus.pendingConfirmation,
                      )
                  : null,
            ),
            const SizedBox(height: 14),
            _buildSearchAndFilters(pendingCount),
            const SizedBox(height: 14),
            if (txState.isLoading &&
                !txState.hasLoaded &&
                txState.transactions.isEmpty)
              const LuxuryListShimmer(
                key: Key('admin_ledger_shimmer'),
                shrinkWrap: true,
                variant: LuxuryShimmerVariant.transaction,
              )
            else if (txState.errorMessage != null &&
                txState.transactions.isEmpty)
              LuxuryErrorRetryCard(
                key: const Key('admin_ledger_error'),
                buttonKey: const Key('admin_ledger_retry_btn'),
                title: context.tr(
                  'Không thể tải sổ quỹ giao dịch',
                  'Unable to load financial ledger',
                ),
                message: txState.errorMessage!,
                onRetry: () => ref
                    .read(transactionsProvider.notifier)
                    .loadTransactions(force: true),
              )
            else if (filtered.isEmpty)
              EmptyLedgerCard(
                hasFilters: _searchQuery.trim().isNotEmpty ||
                    _methodFilter != 'ALL' ||
                    _statusFilter != 'ALL',
                onClearFilters: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _methodFilter = 'ALL';
                    _statusFilter = 'ALL';
                  });
                },
              )
            else
              for (var i = 0; i < filtered.length; i++) ...[
                LedgerTransactionCard(
                  tx: filtered[i],
                  canConfirmPayment: canConfirmPayment,
                  isConfirming: txState.isConfirming(filtered[i].id),
                  onConfirm: () => _confirmAndApprove(filtered[i]),
                ),
                if (i < filtered.length - 1) const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(int pendingCount) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('ledger_search_field'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: context.tr(
                'Tìm mã giao dịch, mã đơn, tên khách...',
                'Search transaction ID, booking ID, guest...',
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: context.tr('Xóa từ khóa', 'Clear search'),
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('Phương thức thanh toán', 'Payment method'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _methodChips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('ledger_method_${chip.value}'),
                      selected: _methodFilter == chip.value,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: _methodFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                      ),
                      label: Text(
                        context.isEn
                            ? DomainL10n.status(chip.label, isEn: true)
                            : chip.label,
                        style: TextStyle(
                          color: _methodFilter == chip.value
                              ? AppColors.goldLight
                              : AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _methodFilter = chip.value),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('Trạng thái duyệt', 'Approval status'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _statusChips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('ledger_status_${chip.value}'),
                      selected: _statusFilter == chip.value,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: _statusFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                      ),
                      label: Text(
                        chip.value == TransactionStatus.pendingConfirmation
                            ? '${context.isEn ? DomainL10n.status(chip.label, isEn: true) : chip.label} ($pendingCount)'
                            : (context.isEn
                                ? DomainL10n.status(chip.label, isEn: true)
                                : chip.label),
                        style: TextStyle(
                          color: _statusFilter == chip.value
                              ? AppColors.goldLight
                              : AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _statusFilter = chip.value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
