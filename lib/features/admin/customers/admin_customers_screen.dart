import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/loyalty_utils.dart';
import 'package:hotel_mobile_app/core/widgets/loyalty_tier_badge.dart';
import 'package:hotel_mobile_app/features/admin/customers/customer_detail_sheet.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_provider.dart';
import 'package:hotel_mobile_app/models/customer_crm_model.dart';

/// Standalone Admin screen for **Khách Hàng & CSKH** (decoupled from Bookings/Timeline/Walk-in).
class AdminCustomersScreen extends ConsumerStatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  ConsumerState<AdminCustomersScreen> createState() =>
      _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends ConsumerState<AdminCustomersScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final state = ref.read(customersProvider);
      if (!state.hasLoaded && !state.isLoading) {
        unawaited(ref.read(customersProvider.notifier).loadCustomers());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      unawaited(ref.read(customersProvider.notifier).setSearchQuery(value));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersProvider);
    final notifier = ref.read(customersProvider.notifier);

    final isEn = context.isEn;
    final retentionRate = state.kpi.retentionRate;
    final retentionText = retentionRate % 1 == 0
        ? '${retentionRate.round()}'
        : retentionRate.toStringAsFixed(1);
    return RefreshIndicator(
      onRefresh: () => notifier.loadCustomers(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // KPI strip (clickable quick filters)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _KpiChip(
                  key: const Key('customers_kpi_total'),
                  label: context.tr('Tổng khách', 'Total guests'),
                  subLabel: context.tr('Online + Walk-in', 'Online + Walk-in'),
                  value: '${state.kpi.totalCustomers}',
                  color: AppColors.onSurface,
                  bg: AppColors.surface,
                  onTap: () {
                    _searchCtrl.clear();
                    unawaited(notifier.resetFilters());
                  },
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  key: const Key('customers_kpi_returning'),
                  label: context.tr('Khách quay lại', 'Returning'),
                  subLabel: context.tr(
                    'Tỷ lệ $retentionText%',
                    '$retentionText% retention',
                  ),
                  value: '${state.kpi.returningCustomers}',
                  color: AppColors.successDark,
                  bg: AppColors.successLight,
                  onTap: () => unawaited(
                    notifier.setSegmentFilter(
                      state.segmentFilter == 'RETURNING' ? 'ALL' : 'RETURNING',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  key: const Key('customers_kpi_vip_gold'),
                  label: context.tr('Vàng & Priority', 'Gold & Priority'),
                  subLabel: context.tr('Giảm 5% – 10%', '5% – 10% off'),
                  value: '${state.kpi.vipAndGoldCount}',
                  color: const Color(0xFF92400E),
                  bg: const Color(0xFFFFFBEB),
                  onTap: () => unawaited(
                    notifier.setTierFilter(
                      state.tierFilter == 'VIP' ? 'GOLD' : 'VIP',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  key: const Key('customers_kpi_birthdays'),
                  label: context.tr('Sắp sinh nhật', 'Upcoming birthdays'),
                  subLabel: context.tr('Trong 7 ngày tới', 'Next 7 days'),
                  value: '${state.kpi.upcomingBirthdaysCount}',
                  color: AppColors.purpleDark,
                  bg: AppColors.purpleLight,
                  onTap: () => unawaited(notifier.toggleUpcomingBirthday()),
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  key: const Key('customers_kpi_watchlist'),
                  label: context.tr('Cần lưu ý', 'Watchlist'),
                  subLabel: context.tr('Cờ cảnh báo', 'Attention flag'),
                  value: '${state.kpi.watchlistCount}',
                  color: AppColors.dangerDark,
                  bg: AppColors.dangerLight,
                  onTap: () => unawaited(
                    notifier.setFlagFilter(
                      state.flagFilter == 'WATCHLIST' ? 'ALL' : 'WATCHLIST',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Search box
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: context.tr(
                'Tìm theo tên, SĐT, email hoặc CCCD...',
                'Search by name, phone, email, or ID...',
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.clear_rounded),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.hairline),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tier filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: context.tr('Tất cả hạng', 'All tiers'),
                  selected: state.tierFilter == 'ALL',
                  onTap: () => notifier.setTierFilter('ALL'),
                ),
                for (final t in kLoyaltyTierOrder) ...[
                  const SizedBox(width: 6),
                  _FilterPill(
                    label: getLoyaltyTierMeta(t.code, isEn: isEn).label,
                    selected: state.tierFilter == t.code,
                    onTap: () => notifier.setTierFilter(t.code),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Secondary filters: segment & flag
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: context.tr('Khách quay lại', 'Returning'),
                  selected: state.segmentFilter == 'RETURNING',
                  onTap: () => notifier.setSegmentFilter(
                    state.segmentFilter == 'RETURNING' ? 'ALL' : 'RETURNING',
                  ),
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: context.tr('Chưa hoàn thành ở', 'No stays yet'),
                  selected: state.segmentFilter == 'NEW_GUEST',
                  onTap: () => notifier.setSegmentFilter(
                    state.segmentFilter == 'NEW_GUEST' ? 'ALL' : 'NEW_GUEST',
                  ),
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: context.tr('Đang lưu trú / Sắp tới', 'In-house / Upcoming'),
                  selected: state.segmentFilter == 'ACTIVE',
                  onTap: () => notifier.setSegmentFilter(
                    state.segmentFilter == 'ACTIVE' ? 'ALL' : 'ACTIVE',
                  ),
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: context.tr('Tài khoản Online', 'Online account'),
                  selected: state.segmentFilter == 'HAS_ACCOUNT',
                  onTap: () => notifier.setSegmentFilter(
                    state.segmentFilter == 'HAS_ACCOUNT' ? 'ALL' : 'HAS_ACCOUNT',
                  ),
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: context.tr('Khách Walk-in', 'Walk-in'),
                  selected: state.segmentFilter == 'WALK_IN',
                  onTap: () => notifier.setSegmentFilter(
                    state.segmentFilter == 'WALK_IN' ? 'ALL' : 'WALK_IN',
                  ),
                ),
                const SizedBox(width: 6),
                _FilterPill(
                  label: context.tr('Sắp sinh nhật', 'Upcoming birthdays'),
                  selected: state.upcomingBirthdayOnly,
                  onTap: notifier.toggleUpcomingBirthday,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Flag filter & sort row
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: context.tr('Ưu tiên đặc biệt', 'Priority Care'),
                        selected: state.flagFilter == 'VIP_ATTENTION',
                        onTap: () => notifier.setFlagFilter(
                          state.flagFilter == 'VIP_ATTENTION'
                              ? 'ALL'
                              : 'VIP_ATTENTION',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: context.tr('Cần lưu ý', 'Watchlist'),
                        selected: state.flagFilter == 'WATCHLIST',
                        onTap: () => notifier.setFlagFilter(
                          state.flagFilter == 'WATCHLIST' ? 'ALL' : 'WATCHLIST',
                        ),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: context.tr('Bình thường', 'Standard'),
                        selected: state.flagFilter == 'NORMAL',
                        onTap: () => notifier.setFlagFilter(
                          state.flagFilter == 'NORMAL' ? 'ALL' : 'NORMAL',
                        ),
                      ),
                      if (state.hasActiveFilters) ...[
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            unawaited(notifier.resetFilters());
                          },
                          child: Text(context.tr('Xóa lọc', 'Clear filters')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('customers_sort_dropdown'),
                    value: const [
                      'spent',
                      'stays',
                      'tier',
                      'recent',
                      'birthday',
                      'name',
                    ].contains(state.sortBy)
                        ? state.sortBy
                        : 'spent',
                    isDense: true,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'spent',
                        child: Text(context.tr('Chi tiêu cao', 'Highest spend')),
                      ),
                      DropdownMenuItem(
                        value: 'stays',
                        child: Text(context.tr('Nhiều lượt ở', 'Most stays')),
                      ),
                      DropdownMenuItem(
                        value: 'tier',
                        child: Text(context.tr('Hạng cao', 'Highest tier')),
                      ),
                      DropdownMenuItem(
                        value: 'recent',
                        child: Text(context.tr('Gần nhất', 'Most recent')),
                      ),
                      DropdownMenuItem(
                        value: 'birthday',
                        child: Text(context.tr('Sinh nhật gần', 'Nearest BD')),
                      ),
                      DropdownMenuItem(
                        value: 'name',
                        child: Text(context.tr('Tên A → Z', 'Name A → Z')),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        unawaited(notifier.setSortBy(value));
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (state.isLoading && !state.hasLoaded)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.errorMessage != null && state.items.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.dangerDark),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => notifier.loadCustomers(),
                    child: Text(context.tr('Thử lại', 'Retry')),
                  ),
                ],
              ),
            )
          else if (state.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  context.tr(
                    'Không tìm thấy khách hàng phù hợp.',
                    'No matching customers found.',
                  ),
                  style: const TextStyle(color: AppColors.onSurfaceMuted),
                ),
              ),
            )
          else
            for (final customer in state.items) ...[
              _CustomerCard(
                customer: customer,
                onOpenDetail: () => showCustomerDetailSheet(
                  context,
                  customerId: customer.id,
                  customerName: customer.fullName,
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _KpiChip extends StatelessWidget {
  const _KpiChip({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
    this.subLabel,
    this.onTap,
  });

  final String label;
  final String? subLabel;
  final String value;
  final Color color;
  final Color bg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              if (subLabel != null && subLabel!.isNotEmpty)
                Text(
                  subLabel!,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.onSurfaceSubtle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primarySoft,
      checkmarkColor: AppColors.primary,
      onSelected: (_) => onTap(),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({
    required this.customer,
    required this.onOpenDetail,
  });

  final CustomerSummaryModel customer;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            customer.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRecessed,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Text(
                            customer.hasAccount ? 'Online' : 'Walk-in',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (customer.phone != null &&
                            customer.phone!.isNotEmpty)
                          customer.phone!,
                        if (customer.email != null &&
                            customer.email!.isNotEmpty)
                          customer.email!,
                      ].join(' • '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              LoyaltyTierBadge(
                tier: customer.effectiveTier,
                short: true,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              CustomerFlagBadge(flagStatus: customer.flagStatus),
              if (customer.upcomingBirthday)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.purpleLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    customer.daysUntilBirthday == 0
                        ? context.tr('Sinh nhật hôm nay', 'Birthday today')
                        : customer.daysUntilBirthday != null
                            ? context.tr(
                                'SN còn ${customer.daysUntilBirthday} ngày',
                                'BD in ${customer.daysUntilBirthday}d',
                              )
                            : context.tr('Sắp sinh nhật', 'Birthday soon'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.purpleDark,
                    ),
                  ),
                ),
              if (customer.isReturningGuest)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr(
                      '${customer.completedStays} lượt · ${customer.totalNights} đêm',
                      '${customer.completedStays} stays · ${customer.totalNights}n',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successDark,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Text(
                  context.tr(
                    'Tin cậy ${customer.trustScore}/100',
                    'Trust ${customer.trustScore}/100',
                  ),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ),
              if (customer.notesCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRecessed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr(
                      '${customer.notesCount} ghi chú',
                      '${customer.notesCount} notes',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ),
              for (final pref in customer.preferences.take(3))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Text(
                    DomainL10n.preferenceTag(pref, isEn: context.isEn),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'Chi tiêu: ${CurrencyFormatter.formatVND(customer.totalSpent)}',
                    'Spent: ${CurrencyFormatter.formatVND(customer.totalSpent)}',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOpenDetail,
                icon: const Icon(Icons.contact_page_outlined, size: 16),
                label: Text(
                  context.tr('Thông tin khách hàng', 'Customer Details'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
