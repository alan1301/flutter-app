import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/audit_logs_provider.dart';
import 'package:hotel_mobile_app/models/audit_log_model.dart';

/// SysAdmin-only System Activity Audit Logs screen matching Web `AuditLogsView.jsx`.
class AdminAuditLogsScreen extends ConsumerStatefulWidget {
  const AdminAuditLogsScreen({super.key});

  @override
  ConsumerState<AdminAuditLogsScreen> createState() =>
      _AdminAuditLogsScreenState();
}

class _AdminAuditLogsScreenState extends ConsumerState<AdminAuditLogsScreen> {
  static const List<({String value, String labelVi, String labelEn})>
      _entityOptions = [
    (value: 'ALL', labelVi: 'Tất cả phân hệ', labelEn: 'All modules'),
    (value: 'ROOM', labelVi: 'Phòng', labelEn: 'Rooms'),
    (value: 'BOOKING', labelVi: 'Đặt phòng', labelEn: 'Bookings'),
    (
      value: 'TRANSACTION',
      labelVi: 'Sổ quỹ / Giao dịch',
      labelEn: 'Ledger / Transactions',
    ),
    (value: 'CUSTOMER', labelVi: 'Khách hàng', labelEn: 'Customers'),
    (value: 'STAFF', labelVi: 'Nhân sự', labelEn: 'Staff'),
    (value: 'ROLE', labelVi: 'Phân quyền', labelEn: 'Roles'),
  ];

  final _searchController = TextEditingController();
  String _searchText = '';
  String _entityFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final state = ref.read(auditLogsProvider);
      if (!state.hasLoaded && !state.isLoading) {
        ref.read(auditLogsProvider.notifier).loadAuditLogs();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AuditLogModel> _applyFilters(List<AuditLogModel> logs, bool isEn) {
    final q = _searchText.trim().toLowerCase();
    return logs.where((item) {
      if (_entityFilter != 'ALL' &&
          item.entityType.trim().toUpperCase() != _entityFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final actionLabel =
          DomainL10n.auditActionLabel(item.action, isEn: isEn).toLowerCase();
      final cleanedSummary =
          DomainL10n.sanitizeTechnicalCopy(item.summary, isEn: isEn)
              .toLowerCase();
      final safeEntityId =
          DomainL10n.sanitizeEntityIdForDisplay(item.entityId).toLowerCase();
      return (item.actorUsername?.toLowerCase().contains(q) ?? false) ||
          (item.actorName?.toLowerCase().contains(q) ?? false) ||
          actionLabel.contains(q) ||
          item.action.toLowerCase().contains(q) ||
          safeEntityId.contains(q) ||
          cleanedSummary.contains(q);
    }).toList(growable: false);
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchText = '';
      _entityFilter = 'ALL';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(auditLogsProvider);
    final isEn = context.isEn;
    final filteredLogs = _applyFilters(state.logs, isEn);
    final hasActiveFilter =
        _searchText.trim().isNotEmpty || _entityFilter != 'ALL';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _buildToolbar(filteredLogs.length, state.isLoading || state.isRefreshing),
          Expanded(
            child: LuxuryRefreshIndicator(
              onRefresh: () => ref.read(auditLogsProvider.notifier).refresh(),
              child: state.isLoading && !state.hasLoaded && state.logs.isEmpty
                  ? const LuxuryListShimmer(
                      key: Key('admin_audit_logs_shimmer'),
                      variant: LuxuryShimmerVariant.transaction,
                    )
                  : state.errorMessage != null && state.logs.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            LuxuryErrorRetryCard(
                              key: const Key('admin_audit_logs_error'),
                              buttonKey: const Key('admin_audit_logs_retry_btn'),
                              title: context.tr(
                                'Không thể tải nhật ký hoạt động',
                                'Unable to load audit logs',
                              ),
                              message: state.errorMessage!,
                              onRetry: () => ref
                                  .read(auditLogsProvider.notifier)
                                  .loadAuditLogs(force: true),
                            ),
                          ],
                        )
                      : filteredLogs.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              children: [
                                LuxuryEmptyState(
                                  key: const Key('admin_audit_logs_empty'),
                                  icon: Icons.history_rounded,
                                  title: context.tr(
                                    'Chưa có nhật ký hoạt động phù hợp',
                                    'No matching audit entries',
                                  ),
                                  description: context.tr(
                                    'Mọi thao tác quản lý phòng, đặt phòng, giao dịch, nhân sự và phân quyền sẽ được ghi lại tại đây.',
                                    'Changes to rooms, bookings, transactions, staff, and roles are recorded here.',
                                  ),
                                  actionLabel: hasActiveFilter
                                      ? context.tr(
                                          'Đặt lại bộ lọc',
                                          'Reset filters',
                                        )
                                      : null,
                                  onAction: hasActiveFilter ? _resetFilters : null,
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                              itemCount: filteredLogs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) => _AuditLogCard(
                                log: filteredLogs[index],
                                isEn: isEn,
                              ),
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(int count, bool isBusy) {
    final isEn = context.isEn;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('audit_logs_search_field'),
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchText = val),
                  decoration: InputDecoration(
                    hintText: context.tr(
                      'Tìm người thao tác, mã đối tượng, nội dung...',
                      'Search actor, entity ID, summary...',
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _searchText.isNotEmpty
                        ? IconButton(
                            tooltip: context.tr('Xóa từ khóa', 'Clear search'),
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchText = '');
                            },
                          )
                        : null,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: const Key('audit_logs_refresh_btn'),
                tooltip: context.tr('Làm mới', 'Refresh'),
                onPressed: isBusy
                    ? null
                    : () => ref.read(auditLogsProvider.notifier).refresh(),
                icon: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final opt in _entityOptions)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('audit_logs_filter_${opt.value}'),
                      selected: _entityFilter == opt.value,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      showCheckmark: false,
                      label: Text(
                        isEn ? opt.labelEn : opt.labelVi,
                        style: TextStyle(
                          color: _entityFilter == opt.value
                              ? Colors.white
                              : AppColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _entityFilter = opt.value),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('$count bản ghi', '$count entries'),
            style: AppTheme.monoStyle(
              fontSize: 11.5,
              color: AppColors.onSurfaceSubtle,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditLogCard extends StatelessWidget {
  const _AuditLogCard({
    required this.log,
    required this.isEn,
  });

  final AuditLogModel log;
  final bool isEn;

  ({String label, Color bg, Color fg}) _entityMeta() {
    switch (log.entityType.trim().toUpperCase()) {
      case 'ROOM':
        return (
          label: isEn ? 'Room' : 'Phòng',
          bg: AppColors.infoLight,
          fg: AppColors.infoDark,
        );
      case 'BOOKING':
        return (
          label: isEn ? 'Booking' : 'Đặt phòng',
          bg: AppColors.successLight,
          fg: AppColors.successDark,
        );
      case 'TRANSACTION':
        return (
          label: isEn ? 'Ledger' : 'Sổ quỹ',
          bg: AppColors.warningLight,
          fg: AppColors.warningDark,
        );
      case 'CUSTOMER':
        return (
          label: isEn ? 'Customer' : 'Khách hàng',
          bg: AppColors.purpleLight,
          fg: AppColors.purpleDark,
        );
      case 'STAFF':
        return (
          label: isEn ? 'Staff' : 'Nhân sự',
          bg: AppColors.surfaceRecessed,
          fg: AppColors.onSurfaceMuted,
        );
      case 'ROLE':
        return (
          label: isEn ? 'Role' : 'Phân quyền',
          bg: AppColors.dangerLight,
          fg: AppColors.dangerDark,
        );
      default:
        return (
          label: isEn ? 'Other' : 'Khác',
          bg: AppColors.surfaceRecessed,
          fg: AppColors.onSurfaceMuted,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final entity = _entityMeta();
    final actionLabel = DomainL10n.auditActionLabel(log.action, isEn: isEn);
    final summary = DomainL10n.sanitizeTechnicalCopy(log.summary, isEn: isEn);
    final safeEntityId = DomainL10n.sanitizeEntityIdForDisplay(log.entityId);
    final roleLabel = (log.actorRole != null && log.actorRole!.trim().isNotEmpty)
        ? DomainL10n.roleName(log.actorRole, isEn: isEn)
        : '';
    final actorName = (log.actorName?.trim().isNotEmpty == true)
        ? log.actorName!.trim()
        : ((log.actorUsername?.trim().isNotEmpty == true)
            ? log.actorUsername!.trim()
            : context.tr('Hệ thống', 'System'));
    final metaParts = <String>[
      if (safeEntityId.isNotEmpty)
        '${context.tr('Mã', 'ID')}: $safeEntityId',
      if (log.ipAddress != null && log.ipAddress!.trim().isNotEmpty)
        'IP: ${log.ipAddress!.trim()}',
    ];

    return Card(
      key: Key('audit_log_card_${log.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: entity.bg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entity.label,
                    style: TextStyle(
                      color: entity.fg,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  log.createdAt != null
                      ? DateFormatter.formatDateTime(log.createdAt)
                      : '---',
                  style: AppTheme.monoStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceSubtle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceRecessed,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              summary.isNotEmpty ? summary : '---',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurface,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: 8),
            Text(
              [
                actorName,
                if (log.actorUsername?.trim().isNotEmpty == true)
                  '@${log.actorUsername!.trim()}',
                if (roleLabel.isNotEmpty) roleLabel,
              ].join(' · '),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (metaParts.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                metaParts.join(' · '),
                style: AppTheme.monoStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceSubtle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
