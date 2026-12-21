import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_repository.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/customer_crm_model.dart';

/// Immutable state for the standalone Admin Customer Information & CSKH screen.
@immutable
class CustomersState {
  const CustomersState({
    this.items = const [],
    this.kpi = const CustomerKpiModel(),
    this.isLoading = false,
    this.hasLoaded = false,
    this.errorMessage,
    this.searchQuery = '',
    this.tierFilter = 'ALL',
    this.flagFilter = 'ALL',
    this.segmentFilter = 'ALL',
    this.upcomingBirthdayOnly = false,
    this.sortBy = 'spent',
  });

  final List<CustomerSummaryModel> items;
  final CustomerKpiModel kpi;
  final bool isLoading;
  final bool hasLoaded;
  final String? errorMessage;
  final String searchQuery;
  final String tierFilter;
  final String flagFilter;
  final String segmentFilter;
  final bool upcomingBirthdayOnly;
  final String sortBy;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      tierFilter != 'ALL' ||
      flagFilter != 'ALL' ||
      segmentFilter != 'ALL' ||
      upcomingBirthdayOnly;

  CustomersState copyWith({
    List<CustomerSummaryModel>? items,
    CustomerKpiModel? kpi,
    bool? isLoading,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
    String? searchQuery,
    String? tierFilter,
    String? flagFilter,
    String? segmentFilter,
    bool? upcomingBirthdayOnly,
    String? sortBy,
  }) {
    return CustomersState(
      items: items ?? this.items,
      kpi: kpi ?? this.kpi,
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
      tierFilter: tierFilter ?? this.tierFilter,
      flagFilter: flagFilter ?? this.flagFilter,
      segmentFilter: segmentFilter ?? this.segmentFilter,
      upcomingBirthdayOnly: upcomingBirthdayOnly ?? this.upcomingBirthdayOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Riverpod notifier managing customer CRM list, KPI summary, and server-side filters.
class CustomersNotifier extends Notifier<CustomersState> {
  @override
  CustomersState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        state = const CustomersState();
      }
    });
    return const CustomersState();
  }

  Future<void> loadCustomers({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final repo = ref.read(customersRepositoryProvider);
      final res = await repo.getCustomers(
        search: state.searchQuery,
        tier: state.tierFilter,
        flagStatus: state.flagFilter,
        segment: state.segmentFilter,
        upcomingBirthday: state.upcomingBirthdayOnly,
        sortBy: state.sortBy,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        items: List<CustomerSummaryModel>.unmodifiable(res.items),
        kpi: res.kpi,
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
    } catch (err) {
      if (!ref.mounted) return;
      final msg = err is ApiException
          ? err.message
          : AppL10n.tr(
              'Không thể tải danh sách khách hàng.',
              'Unable to load customers.',
            );
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: msg,
      );
    }
  }

  Future<void> setSearchQuery(String query) async {
    state = state.copyWith(searchQuery: query);
    await loadCustomers();
  }

  Future<void> setTierFilter(String tier) async {
    state = state.copyWith(tierFilter: tier);
    await loadCustomers();
  }

  Future<void> setFlagFilter(String flag) async {
    state = state.copyWith(flagFilter: flag);
    await loadCustomers();
  }

  Future<void> setSegmentFilter(String segment) async {
    state = state.copyWith(segmentFilter: segment);
    await loadCustomers();
  }

  Future<void> toggleUpcomingBirthday() async {
    state = state.copyWith(upcomingBirthdayOnly: !state.upcomingBirthdayOnly);
    await loadCustomers();
  }

  Future<void> setSortBy(String sortBy) async {
    state = state.copyWith(sortBy: sortBy);
    await loadCustomers();
  }

  Future<void> resetFilters() async {
    state = state.copyWith(
      searchQuery: '',
      tierFilter: 'ALL',
      flagFilter: 'ALL',
      segmentFilter: 'ALL',
      upcomingBirthdayOnly: false,
      sortBy: 'spent',
    );
    await loadCustomers();
  }

  void upsertSummary(CustomerSummaryModel updated) {
    final exists = state.items.any((e) => e.id == updated.id);
    if (!exists) return;
    final nextItems = [
      for (final item in state.items)
        if (item.id == updated.id) updated else item,
    ];
    state = state.copyWith(
      items: List<CustomerSummaryModel>.unmodifiable(nextItems),
    );
  }
}

final customersProvider = NotifierProvider<CustomersNotifier, CustomersState>(
  CustomersNotifier.new,
);
