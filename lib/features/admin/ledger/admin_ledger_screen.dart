import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/ledger/manual_tx_sheet.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

const Color _kVietQrBlue = Color(0xFF0284C7);
const Color _kVietQrBlueLight = Color(0xFFE0F2FE);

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

      final matchesMethod =
          _methodFilter == 'ALL' || tx.method == _methodFilter;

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
        ? ' (Đơn ${DisplayFormatter.friendlyCode(tx.bookingId, prefix: 'BK')})'
        : '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận đã thu tiền'),
        content: Text(
          'Xác nhận đã nhận đủ ${CurrencyFormatter.formatVND(tx.amount)} của khách hàng ${tx.customerName}$refLabel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm_tx_dialog_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emeraldAction,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xác Nhận Đã Thu'),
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
        'Giao dịch VietQR đã được duyệt và trừ vào số tiền còn lại của đơn đặt phòng.',
        title: 'Đã xác nhận nhận tiền cọc',
      );
    } else {
      final err = ref.read(transactionsProvider).errorMessage ??
          'Không thể xác nhận giao dịch.';
      ToastHelper.error(context, err, title: 'Xác nhận thất bại');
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
              label: const Text(
                'Thu Tiền Trực Tiếp',
                style: TextStyle(fontWeight: FontWeight.w700),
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
            _LedgerKpiGrid(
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
                title: 'Không thể tải sổ quỹ giao dịch',
                message: txState.errorMessage!,
                onRetry: () => ref
                    .read(transactionsProvider.notifier)
                    .loadTransactions(force: true),
              )
            else if (filtered.isEmpty)
              _EmptyLedgerCard(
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
                _TransactionCard(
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
              hintText: 'Tìm mã giao dịch, mã đơn, tên khách...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa từ khóa',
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
          const Text(
            'Phương thức thanh toán',
            style: TextStyle(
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
                        chip.label,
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
          const Text(
            'Trạng thái duyệt',
            style: TextStyle(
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
                            ? '${chip.label} ($pendingCount)'
                            : chip.label,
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

class _LedgerKpiGrid extends StatelessWidget {
  const _LedgerKpiGrid({
    required this.totalCollected,
    required this.approvedCount,
    required this.vietQrTotal,
    required this.vietQrConfirmedCount,
    required this.pendingCount,
    required this.cashTotal,
    required this.cashCount,
    required this.cardTotal,
    required this.cardCount,
    required this.depositHolding,
  });

  final double totalCollected;
  final int approvedCount;
  final double vietQrTotal;
  final int vietQrConfirmedCount;
  final int pendingCount;
  final double cashTotal;
  final int cashCount;
  final double cardTotal;
  final int cardCount;
  final double depositHolding;

  @override
  Widget build(BuildContext context) {
    final vietQrSub = pendingCount > 0
        ? '$vietQrConfirmedCount đã duyệt • $pendingCount chờ duyệt'
        : '$vietQrConfirmedCount đã duyệt';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_total'),
                title: 'Tổng Thực Thu',
                value: CurrencyFormatter.formatVND(totalCollected),
                subtitle: 'Bao gồm cọc & quyết toán ($approvedCount GD)',
                icon: Icons.account_balance_rounded,
                accentColor: AppColors.success,
                badgeBackground: AppColors.successLight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_vietqr'),
                title: 'VietQR',
                value: CurrencyFormatter.formatVND(vietQrTotal),
                subtitle: vietQrSub,
                icon: Icons.qr_code_2_rounded,
                accentColor: _kVietQrBlue,
                badgeBackground: _kVietQrBlueLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_cash'),
                title: 'Tiền Mặt',
                value: CurrencyFormatter.formatVND(cashTotal),
                subtitle: '$cashCount lần thu tiền mặt',
                icon: Icons.payments_rounded,
                accentColor: AppColors.goldDark,
                badgeBackground: AppColors.warningLight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_card_pos'),
                title: 'Thẻ POS / Tín dụng',
                value: CurrencyFormatter.formatVND(cardTotal),
                subtitle: '$cardCount lần quẹt thẻ POS',
                icon: Icons.credit_card_rounded,
                accentColor: AppColors.primary,
                badgeBackground: AppColors.primarySoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          key: const Key('ledger_kpi_deposit'),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.purpleLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.savings_rounded,
                  color: AppColors.purple,
                  size: 15,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Tiền Cọc Đang Giữ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatVND(depositHolding),
                style: const TextStyle(
                  color: AppColors.purple,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LedgerKpiCard extends StatelessWidget {
  const _LedgerKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.badgeBackground,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color badgeBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accentColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: accentColor,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.tx,
    required this.canConfirmPayment,
    required this.isConfirming,
    required this.onConfirm,
  });

  final TransactionModel tx;
  final bool canConfirmPayment;
  final bool isConfirming;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final isPending = tx.status == TransactionStatus.pendingConfirmation;
    final isCancelled = tx.status == TransactionStatus.cancelled;

    final amountColor = isPending
        ? AppColors.warningDark
        : (isCancelled ? AppColors.textMuted : AppColors.success);

    final methodStyle = switch (tx.method) {
      PaymentMethod.cash => (
          label: 'Tiền mặt',
          bg: AppColors.warningLight,
          fg: AppColors.goldDark,
          icon: Icons.payments_outlined,
        ),
      PaymentMethod.creditCard => (
          label: 'Thẻ tín dụng',
          bg: AppColors.purpleLight,
          fg: AppColors.purpleDark,
          icon: Icons.credit_card_rounded,
        ),
      _ => (
          label: 'VietQR',
          bg: _kVietQrBlueLight,
          fg: _kVietQrBlue,
          icon: Icons.qr_code_2_rounded,
        ),
    };

    final displayStatus = isPending
        ? TransactionStatus.pendingConfirmation
        : (isCancelled ? TransactionStatus.cancelled : TransactionStatus.completed);

    return Container(
      key: Key('ledger_tx_card_${tx.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending
              ? AppColors.warning.withValues(alpha: 0.6)
              : AppColors.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        DisplayFormatter.friendlyCode(
                          tx.id,
                          prefix: 'GD',
                          fallback: 'GD',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    if ((tx.bookingId ?? '').isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderColor),
                          ),
                          child: Text(
                            tx.bookingId!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              StatusBadge.fromStatus(displayStatus, compact: true),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.customerName.isNotEmpty ? tx.customerName : 'Khách hàng',
                      style: const TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tx.type,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${isCancelled ? '' : '+ '}${CurrencyFormatter.formatVND(tx.amount)}',
                style: TextStyle(
                  color: amountColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: methodStyle.bg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(methodStyle.icon, size: 13, color: methodStyle.fg),
                    const SizedBox(width: 4),
                    Text(
                      methodStyle.label,
                      style: TextStyle(
                        color: methodStyle.fg,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if ((tx.date ?? '').isNotEmpty)
                Text(
                  DateFormatter.formatDateTimeString(tx.date),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              if ((tx.staff ?? '').isNotEmpty)
                Text(
                  '• ${tx.staff!}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (isPending && canConfirmPayment) ...[
            const SizedBox(height: 12),
            LuxuryButton(
              key: Key('confirm_tx_btn_${tx.id}'),
              label: 'Xác Nhận Đã Thu',
              icon: Icons.done_all_rounded,
              variant: LuxuryButtonVariant.emerald,
              isSmall: true,
              fullWidth: true,
              isLoading: isConfirming,
              onPressed: isConfirming ? null : onConfirm,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyLedgerCard extends StatelessWidget {
  const _EmptyLedgerCard({
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasFilters
                ? 'Không có giao dịch khớp bộ lọc'
                : 'Chưa có giao dịch thu chi nào',
            style: const TextStyle(
              color: AppColors.navyDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? 'Thử thay đổi từ khóa tìm kiếm, phương thức hoặc trạng thái duyệt.'
                : 'Các giao dịch VietQR, tiền mặt và thẻ POS sẽ xuất hiện tại đây.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
              label: const Text('Xóa bộ lọc'),
            ),
          ],
        ],
      ),
    );
  }
}
