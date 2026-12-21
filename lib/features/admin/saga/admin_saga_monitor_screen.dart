import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_saga_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Admin screen for monitoring distributed booking Saga executions and compensations.
class AdminSagaMonitorScreen extends ConsumerStatefulWidget {
  const AdminSagaMonitorScreen({super.key});

  @override
  ConsumerState<AdminSagaMonitorScreen> createState() =>
      _AdminSagaMonitorScreenState();
}

class _AdminSagaMonitorScreenState
    extends ConsumerState<AdminSagaMonitorScreen> {
  static const List<({String value, String label})> _filterChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: 'COMPLETED', label: 'Hoàn tất'),
    (value: 'AWAITING_PAYMENT', label: 'Chờ thanh toán'),
    (value: 'COMPENSATED', label: 'Đã hoàn tác'),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedDemoRoomId;
  final Set<String> _expandedSagaIds = <String>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(sagasProvider.notifier).loadSagas();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runRollbackDemo(List<RoomModel> rooms) async {
    if (rooms.isEmpty) return;
    RoomModel? target;
    if (_selectedDemoRoomId != null) {
      for (final r in rooms) {
        if (r.id == _selectedDemoRoomId) {
          target = r;
          break;
        }
      }
    }
    if (target == null) {
      ToastHelper.warning(
        context,
        'Vui lòng chọn một phòng thử nghiệm trước khi chạy mô phỏng hoàn tác.',
        title: 'Chưa chọn phòng thử nghiệm',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận mô phỏng hoàn tác giao dịch'),
        content: Text(
          'Hệ thống sẽ tạo một giao dịch mô phỏng lỗi thanh toán và tự động hoàn tác trên Phòng ${target!.id} (${target.name}). Bạn có chắc chắn muốn tiếp tục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm_saga_rollback_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Chạy mô phỏng'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final res = await ref.read(sagasProvider.notifier).simulateRollback(target);
    if (!mounted) return;
    if (res.sagaId != null) {
      setState(() => _expandedSagaIds.add(res.sagaId!));
    }
    ToastHelper.warning(
      context,
      res.message,
      title: 'Đã kích hoạt hoàn tác giao dịch',
    );
  }

  @override
  Widget build(BuildContext context) {
    final sagasState = ref.watch(sagasProvider);
    final adminCtx = ref.watch(adminContextProvider);
    final rooms = ref.watch(roomsProvider.select((s) => s.rooms));
    final allSagas = sagasState.sagas;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? sagasState.filteredSagas
        : sagasState.filteredSagas
            .where(
              (s) =>
                  s.id.toLowerCase().contains(q) ||
                  s.bookingId.toLowerCase().contains(q) ||
                  s.roomId.toLowerCase().contains(q) ||
                  s.sagaType.toLowerCase().contains(q) ||
                  s.currentStep.toLowerCase().contains(q),
            )
            .toList(growable: false);

    final completedCount =
        allSagas.where((s) => s.status.toUpperCase() == 'COMPLETED').length;
    final awaitingCount = allSagas
        .where((s) => s.status.toUpperCase() == 'AWAITING_PAYMENT')
        .length;
    final compensatedCount = allSagas
        .where((s) =>
            s.status.toUpperCase() == 'COMPENSATED' ||
            s.status.toUpperCase() == 'FAILED')
        .length;

    return LuxuryRefreshIndicator(
      onRefresh: () => ref.read(sagasProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // 2x2 Architectural KPI Strip
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.0,
            children: [
              _SagaKpiCard(
                label: 'Tổng lượt Saga',
                value: '${allSagas.length}',
                accentTop: true,
                valueColor: AppColors.onSurface,
              ),
              _SagaKpiCard(
                label: 'Thành công',
                value: '$completedCount',
                valueColor: AppColors.statusAvailableText,
              ),
              _SagaKpiCard(
                label: 'Chờ thanh toán',
                value: '$awaitingCount',
                valueColor: AppColors.statusInfoText,
              ),
              _SagaKpiCard(
                label: 'Đã hoàn tác / Thất bại',
                value: '$compensatedCount',
                valueColor: AppColors.statusPendingText,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('saga_search_field'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Tìm theo mã giao dịch, mã đơn, số phòng...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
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
          // Status filter chips + refresh
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final chip in _filterChips)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key('saga_filter_${chip.value}'),
                            selected: sagasState.statusFilter == chip.value,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surface,
                            side: BorderSide(
                              color: sagasState.statusFilter == chip.value
                                  ? AppColors.primary
                                  : AppColors.hairline,
                            ),
                            showCheckmark: false,
                            label: Text(
                              chip.label,
                              style: TextStyle(
                                color: sagasState.statusFilter == chip.value
                                    ? Colors.white
                                    : AppColors.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onSelected: (_) => ref
                                .read(sagasProvider.notifier)
                                .setStatusFilter(chip.value),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                key: const Key('saga_refresh_btn'),
                tooltip: 'Làm mới',
                onPressed: sagasState.isLoading
                    ? null
                    : () => ref.read(sagasProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              ),
            ],
          ),
          if (adminCtx.isSysAdminUser && rooms.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSysAdminDemoCard(rooms, sagasState.isSimulating),
          ],
          const SizedBox(height: 14),
          if (sagasState.isLoading && !sagasState.hasLoaded)
            const LuxuryListShimmer(variant: LuxuryShimmerVariant.booking)
          else if (sagasState.errorMessage != null && allSagas.isEmpty)
            LuxuryErrorRetryCard(
              title: 'Không thể tải nhật ký Saga',
              message: sagasState.errorMessage!,
              onRetry: () => ref.read(sagasProvider.notifier).refresh(),
            )
          else if (filtered.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Chưa có bản ghi Saga nào phù hợp bộ lọc.',
                    style: TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            )
          else
            for (final saga in filtered) ...[
              _SagaAccordionCard(
                saga: saga,
                expanded: _expandedSagaIds.contains(saga.id),
                onToggle: () {
                  setState(() {
                    if (_expandedSagaIds.contains(saga.id)) {
                      _expandedSagaIds.remove(saga.id);
                    } else {
                      _expandedSagaIds.add(saga.id);
                    }
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildSysAdminDemoCard(List<RoomModel> rooms, bool isSimulating) {
    final activeId = (_selectedDemoRoomId != null &&
            rooms.any((r) => r.id == _selectedDemoRoomId))
        ? _selectedDemoRoomId
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kiểm thử hoàn tác giao dịch (Quản trị hệ thống)',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              key: const Key('saga_demo_room_selector'),
              initialValue: activeId,
              hint: const Text(
                'Chọn phòng thử nghiệm...',
                style: TextStyle(fontSize: 13),
              ),
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Phòng thử nghiệm',
                isDense: true,
              ),
              items: rooms
                  .map(
                    (r) => DropdownMenuItem<String>(
                      value: r.id,
                      child: Text(
                        'Phòng ${r.id} - ${r.name}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isSimulating
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedDemoRoomId = v);
                    },
            ),
            const SizedBox(height: 10),
            LuxuryButton(
              key: const Key('saga_demo_rollback_btn'),
              label: 'Mô phỏng hoàn tác giao dịch',
              icon: Icons.replay_rounded,
              variant: LuxuryButtonVariant.danger,
              isLoading: isSimulating,
              isSmall: true,
              fullWidth: true,
              onPressed: () => _runRollbackDemo(rooms),
            ),
          ],
        ),
      ),
    );
  }
}

class _SagaKpiCard extends StatelessWidget {
  const _SagaKpiCard({
    required this.label,
    required this.value,
    required this.valueColor,
    this.accentTop = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool accentTop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: AppColors.hairline),
      ),
      foregroundDecoration: accentTop
          ? const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.primary, width: 2.5),
              ),
              borderRadius: BorderRadius.all(Radius.circular(16)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.monoStyle(
              fontSize: 22,
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SagaAccordionCard extends StatelessWidget {
  const _SagaAccordionCard({
    required this.saga,
    required this.expanded,
    required this.onToggle,
  });

  final BookingSagaModel saga;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final durMs = saga.durationMs;
    final durLabel = durMs == null
        ? '---'
        : (durMs >= 1000
            ? '${(durMs / 1000).toStringAsFixed(2)}s'
            : '${durMs}ms');

    return Card(
      key: Key('saga_card_${saga.id}'),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppColors.radiusCard),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${DisplayFormatter.friendlyCode(saga.id, prefix: 'GD')} · ${saga.displaySagaType}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(
                            fontSize: 12,
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge.fromStatus(saga.status, compact: true),
                      const SizedBox(width: 4),
                      Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Đơn ${DisplayFormatter.friendlyCode(saga.bookingId, prefix: 'BK')} · Phòng ${saga.roomId} · ${DateFormatter.formatRange(saga.checkIn, saga.checkOut)}',
                    style: AppTheme.monoStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${saga.steps.length} bước · $durLabel${saga.createdAt != null ? ' · ${DateFormatter.formatDateTime(saga.createdAt)}' : ''}',
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (saga.failureReason != null &&
                      saga.failureReason!.trim().isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.statusOccupiedBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Nguyên nhân: ${saga.failureReason}',
                        style: const TextStyle(
                          color: AppColors.statusOccupiedText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    'Bước hiện tại: ${saga.displayCurrentStep}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < saga.steps.length; i++)
                    _SagaStepRow(index: i + 1, step: saga.steps[i]),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SagaStepRow extends StatelessWidget {
  const _SagaStepRow({required this.index, required this.step});

  final int index;
  final SagaStepLog step;

  @override
  Widget build(BuildContext context) {
    final actionBg = step.isCompensate
        ? AppColors.statusPendingBg
        : AppColors.statusInfoBg;
    final actionText = step.isCompensate
        ? AppColors.statusPendingText
        : AppColors.statusInfoText;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#$index',
                style: AppTheme.monoStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceSubtle,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: actionBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  step.displayAction,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: actionText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              StatusBadge.fromStatus(step.status, compact: true),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            step.displayLabel,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (step.detail.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              step.detail,
              style: const TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
