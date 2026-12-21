import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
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
    return RefreshIndicator(
      onRefresh: () => notifier.loadCustomers(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // KPI strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _KpiChip(
                  label: context.tr('Tổng khách', 'Total guests'),
                  value: '${state.kpi.totalCustomers}',
                  color: AppColors.onSurface,
                  bg: AppColors.surface,
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  label: context.tr('Khách quay lại', 'Returning'),
                  value: '${state.kpi.returningCustomers}',
                  color: AppColors.successDark,
                  bg: AppColors.successLight,
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  label: context.tr('Vàng & Priority', 'Gold & Priority'),
                  value: '${state.kpi.goldOrVipCount}',
                  color: const Color(0xFF92400E),
                  bg: const Color(0xFFFFFBEB),
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  label: context.tr('Sắp sinh nhật', 'Upcoming birthdays'),
                  value: '${state.kpi.upcomingBirthdays}',
                  color: AppColors.purpleDark,
                  bg: AppColors.purpleLight,
                ),
                const SizedBox(width: 8),
                _KpiChip(
                  label: context.tr('Cần lưu ý', 'Watchlist'),
                  value: '${state.kpi.watchlistCount}',
                  color: AppColors.dangerDark,
                  bg: AppColors.dangerLight,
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

          // Secondary filters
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
                  label: context.tr('Ưu tiên CSKH', 'Priority Care'),
                  selected: state.flagFilter == 'VIP_ATTENTION',
                  onTap: () => notifier.setFlagFilter(
                    state.flagFilter == 'VIP_ATTENTION' ? 'ALL' : 'VIP_ATTENTION',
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
                  label: context.tr('Sắp sinh nhật', 'Upcoming birthdays'),
                  selected: state.upcomingBirthdayOnly,
                  onTap: notifier.toggleUpcomingBirthday,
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
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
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
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ],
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
                    Text(
                      customer.fullName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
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
                    context.tr('Sắp sinh nhật', 'Birthday soon'),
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
                      'Đã ở ${customer.completedStays} lượt',
                      '${customer.completedStays} stays',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successDark,
                    ),
                  ),
                ),
              if (customer.careNoteCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRecessed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr(
                      '${customer.careNoteCount} ghi chú',
                      '${customer.careNoteCount} notes',
                    ),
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
