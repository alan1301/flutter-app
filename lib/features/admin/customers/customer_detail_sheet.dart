import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/utils/loyalty_utils.dart';
import 'package:hotel_mobile_app/core/widgets/loyalty_tier_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_provider.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_repository.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/customer_crm_model.dart';

/// Opens the standalone **Thông tin khách hàng** modal sheet.
Future<void> showCustomerDetailSheet(
  BuildContext context, {
  required String customerId,
  String? customerName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.92,
      child: CustomerDetailSheet(
        customerId: customerId,
        initialName: customerName,
      ),
    ),
  );
}

class CustomerDetailSheet extends ConsumerStatefulWidget {
  const CustomerDetailSheet({
    super.key,
    required this.customerId,
    this.initialName,
  });

  final String customerId;
  final String? initialName;

  @override
  ConsumerState<CustomerDetailSheet> createState() =>
      _CustomerDetailSheetState();
}

class _CustomerDetailSheetState extends ConsumerState<CustomerDetailSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  CustomerDetailModel? _detail;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  // CRM edit state
  final _crmFormKey = GlobalKey<FormState>();
  final _tierFormKey = GlobalKey<FormState>();
  String _preferredChannel = 'ZALO';
  final _companyCtrl = TextEditingController();
  final _taxCodeCtrl = TextEditingController();
  final _customPrefCtrl = TextEditingController();
  Set<String> _preferences = {};
  String _flagStatus = 'NORMAL';
  final _flagReasonCtrl = TextEditingController();

  // Tier override state (strictly Admin / Director)
  String _tierOverride = '';
  final _tierReasonCtrl = TextEditingController();

  // Shift note state
  String _noteCategory = 'CARE';
  final _noteContentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDetail();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _companyCtrl.dispose();
    _taxCodeCtrl.dispose();
    _customPrefCtrl.dispose();
    _flagReasonCtrl.dispose();
    _tierReasonCtrl.dispose();
    _noteContentCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(CustomerSummaryModel profile) {
    final rawChannel = profile.preferredChannel.trim().toUpperCase();
    _preferredChannel =
        kPreferredChannelLabels.containsKey(rawChannel) ? rawChannel : 'ZALO';
    _companyCtrl.text = profile.companyName ?? '';
    _taxCodeCtrl.text = profile.taxCode ?? '';
    _preferences = Set<String>.from(profile.preferences);
    final rawFlag = profile.flagStatus.trim().toUpperCase();
    _flagStatus = (rawFlag.isEmpty || rawFlag == 'NONE') ? 'NORMAL' : rawFlag;
    _flagReasonCtrl.text = profile.flagReason ?? '';
    _tierOverride = profile.tierOverride ?? '';
    _tierReasonCtrl.text = profile.tierOverrideReason ?? '';
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final detail = await ref
          .read(customersRepositoryProvider)
          .getCustomerDetail(widget.customerId);
      if (!mounted) return;
      _syncControllers(detail.profile);
      setState(() {
        _detail = detail;
        _isLoading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err is ApiException
            ? err.message
            : context.tr(
                'Không thể tải thông tin khách hàng.',
                'Unable to load customer details.',
              );
        _isLoading = false;
      });
    }
  }

  Future<void> _saveCrm({bool clearTierOverride = false}) async {
    if (_isSaving || _detail == null) return;
    FocusScope.of(context).unfocus();
    final adminCtx = ref.read(adminContextProvider);
    final hasAdminRole = adminCtx.isSysAdminUser ||
        adminCtx.effectiveStaff?.normalizedRoleId == 'ROLE_ADMIN';
    final canManageTier = hasAdminRole ||
        adminCtx.checkPermission(PermissionKeys.manageCustomerTier);
    final canManageCustomers = canManageTier ||
        adminCtx.checkPermission(PermissionKeys.manageCustomers);
    final canManageNotes = canManageCustomers ||
        adminCtx.checkPermission(PermissionKeys.manageCustomerNotes);

    if (!clearTierOverride) {
      if ((canManageNotes || canManageCustomers) &&
          _crmFormKey.currentState != null &&
          !_crmFormKey.currentState!.validate()) {
        return;
      }
      if (canManageTier && _tierOverride.isNotEmpty) {
        final tierValid = _tierFormKey.currentState?.validate() ?? true;
        final reason = _tierReasonCtrl.text.trim();
        if (!tierValid || reason.length < 3 || reason.length > 500) {
          ToastHelper.warning(
            context,
            context.tr(
              'Vui lòng nhập lý do điều chỉnh hạng (3–500 ký tự).',
              'Please enter an override reason (3–500 characters).',
            ),
          );
          return;
        }
      }
    }

    final payload = <String, dynamic>{};
    if (canManageNotes) {
      payload['preferredChannel'] = _preferredChannel;
      payload['companyName'] = _companyCtrl.text.trim();
      payload['taxCode'] = _taxCodeCtrl.text.trim();
      payload['preferences'] = _preferences.toList(growable: false);
    }
    if (canManageCustomers) {
      final safeFlag =
          (_flagStatus.isEmpty || _flagStatus == 'NONE') ? 'NORMAL' : _flagStatus;
      payload['flagStatus'] = safeFlag;
      payload['flagReason'] =
          safeFlag == 'NORMAL' ? '' : _flagReasonCtrl.text.trim();
    }
    if (canManageTier) {
      if (clearTierOverride) {
        payload['clearTierOverride'] = true;
        payload['tierOverrideReason'] = _tierReasonCtrl.text.trim();
      } else if (_tierOverride.isNotEmpty) {
        payload['tierOverride'] = _tierOverride;
        payload['tierOverrideReason'] = _tierReasonCtrl.text.trim();
      }
    }

    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(customersRepositoryProvider)
          .updateCustomerCrm(widget.customerId, payload);
      if (!mounted) return;
      _syncControllers(updated.profile);
      setState(() {
        _detail = updated;
        _isSaving = false;
      });
      ref.read(customersProvider.notifier).upsertSummary(updated.profile);
      ToastHelper.success(
        context,
        clearTierOverride
            ? context.tr(
                'Đã đưa hạng khách về tính tự động theo lịch sử.',
                'Membership tier reset to automatic calculation.',
              )
            : context.tr(
                'Đã lưu thông tin khách hàng & CSKH.',
                'Customer CRM profile saved.',
              ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ToastHelper.error(
        context,
        err is ApiException
            ? err.message
            : context.tr('Cập nhật thất bại.', 'Update failed.'),
      );
    }
  }

  Future<void> _addNote() async {
    if (_isSaving) return;
    final content = _noteContentCtrl.text.trim();
    if (content.isEmpty) {
      ToastHelper.warning(
        context,
        context.tr(
          'Vui lòng nhập nội dung ghi chú CSKH.',
          'Please enter a care note.',
        ),
      );
      return;
    }
    if (content.length > 1000) {
      ToastHelper.warning(
        context,
        context.tr(
          'Ghi chú CSKH tối đa 1000 ký tự.',
          'Care note must not exceed 1000 characters.',
        ),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(customersRepositoryProvider)
          .addCustomerNote(
            widget.customerId,
            category: _noteCategory,
            content: content,
          );
      if (!mounted) return;
      _noteContentCtrl.clear();
      setState(() {
        _detail = updated;
        _isSaving = false;
      });
      ref.read(customersProvider.notifier).upsertSummary(updated.profile);
      ToastHelper.success(
        context,
        context.tr('Đã thêm ghi chú CSKH theo ca.', 'Shift care note added.'),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ToastHelper.error(
        context,
        err is ApiException
            ? err.message
            : context.tr('Không thể thêm ghi chú.', 'Unable to add note.'),
      );
    }
  }

  Future<void> _deleteNote(String noteId) async {
    if (_isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Xóa ghi chú CSKH', 'Delete care note')),
        content: Text(
          context.tr(
            'Bạn có chắc chắn muốn xóa ghi chú này không?',
            'Are you sure you want to delete this care note?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('Xóa', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(customersRepositoryProvider)
          .deleteCustomerNote(widget.customerId, noteId);
      if (!mounted) return;
      setState(() {
        _detail = updated;
        _isSaving = false;
      });
      ref.read(customersProvider.notifier).upsertSummary(updated.profile);
      ToastHelper.info(context, context.tr('Đã xóa ghi chú.', 'Note deleted.'));
    } catch (err) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ToastHelper.error(
        context,
        err is ApiException
            ? err.message
            : context.tr('Không thể xóa ghi chú.', 'Unable to delete note.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final hasAdminRole = adminCtx.isSysAdminUser ||
        adminCtx.effectiveStaff?.normalizedRoleId == 'ROLE_ADMIN';
    final canManageTier = hasAdminRole ||
        adminCtx.checkPermission(PermissionKeys.manageCustomerTier);
    final canManageCustomers = canManageTier ||
        adminCtx.checkPermission(PermissionKeys.manageCustomers);
    final canManageNotes = canManageCustomers ||
        adminCtx.checkPermission(PermissionKeys.manageCustomerNotes);

    final displayName = _detail?.profile.fullName ?? widget.initialName ?? '';
    final headerTitle = displayName.isNotEmpty
        ? context.tr(
            'Thông tin khách hàng — $displayName',
            'Customer Details — $displayName',
          )
        : context.tr('Thông tin khách hàng', 'Customer Details');

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    if (_detail != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          LoyaltyTierBadge(
                            tier: _detail!.profile.effectiveTier,
                            showDiscount: true,
                            compact: true,
                          ),
                          CustomerFlagBadge(
                            flagStatus: _detail!.profile.flagStatus,
                          ),
                          if (_detail!.profile.hasManualTierOverride)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.purpleLight,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                context.tr(
                                  'Điều chỉnh thủ công',
                                  'Manual override',
                                ),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.purpleDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (_isLoading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 44,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.onSurfaceMuted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _loadDetail,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(context.tr('Thử lại', 'Retry')),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceMuted,
            indicatorColor: AppColors.primary,
            labelStyle:
                const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: context.tr('Tổng quan & CSKH', 'Overview & CRM')),
              Tab(
                text: context.tr(
                  'Lịch sử (${_detail!.bookings.length})',
                  'History (${_detail!.bookings.length})',
                ),
              ),
              Tab(
                text: context.tr(
                  'Ghi chú (${_detail!.careNotes.length})',
                  'Notes (${_detail!.careNotes.length})',
                ),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(
                  detail: _detail!,
                  canManageNotes: canManageNotes,
                  canManageCustomers: canManageCustomers,
                  canManageTier: canManageTier,
                ),
                _buildHistoryTab(_detail!.bookings),
                _buildNotesTab(
                  detail: _detail!,
                  canManageNotes: canManageNotes,
                  canManageCustomers: canManageCustomers,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOverviewTab({
    required CustomerDetailModel detail,
    required bool canManageNotes,
    required bool canManageCustomers,
    required bool canManageTier,
  }) {
    final isEn = context.isEn;
    final p = detail.profile;
    final tierMeta = getLoyaltyTierMeta(p.effectiveTier, isEn: isEn);
    final progress = getNextTierProgress(
      tierCode: p.effectiveTier,
      completedStays: p.completedStays,
      totalSpent: p.totalSpent,
      isEn: isEn,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Loyalty banner & progress
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tierMeta.backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tierMeta.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tierMeta.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: tierMeta.foregroundColor,
                      ),
                    ),
                  ),
                  Text(
                    p.discountPercent > 0
                        ? context.tr(
                            'Chiết khấu -${p.discountPercent}% tiền phòng',
                            '-${p.discountPercent}% room discount',
                          )
                        : context.tr('Chưa có chiết khấu', 'No discount yet'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tierMeta.foregroundColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    context.tr(
                      'Hoàn thành: ${p.completedStays} lượt',
                      'Completed: ${p.completedStays} stays',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: tierMeta.foregroundColor,
                    ),
                  ),
                  Text(
                    context.tr(
                      'Tổng chi tiêu: ${CurrencyFormatter.formatVND(p.totalSpent)}',
                      'Total spent: ${CurrencyFormatter.formatVND(p.totalSpent)}',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: tierMeta.foregroundColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!progress.isMaxTier && progress.nextTier != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress.overallProgress,
                    minHeight: 6,
                    backgroundColor:
                        tierMeta.foregroundColor.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      tierMeta.foregroundColor,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Còn ${progress.remainingStays} lượt hoặc ${CurrencyFormatter.formatVND(progress.remainingSpent)} để đạt ${progress.nextTier!.label}',
                    '${progress.remainingStays} more stays or ${CurrencyFormatter.formatVND(progress.remainingSpent)} to reach ${progress.nextTier!.label}',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: tierMeta.foregroundColor.withValues(alpha: 0.9),
                  ),
                ),
              ] else
                Text(
                  context.tr(
                    'Khách đã đạt hạng cao nhất của khách sạn.',
                    'This guest has reached the highest tier.',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: tierMeta.foregroundColor.withValues(alpha: 0.9),
                  ),
                ),
              if (tierMeta.perks.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final perk in tierMeta.perks)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 14,
                          color: tierMeta.foregroundColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            perk,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: tierMeta.foregroundColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Contact & Identity card
        _SectionCard(
          title: context.tr(
            'Thông tin cá nhân & Liên hệ',
            'Personal & Contact Information',
          ),
          children: [
            _InfoRow(
              context.tr('Loại hồ sơ', 'Account type'),
              p.hasAccount
                  ? context.tr('Tài khoản Online', 'Online Account')
                  : context.tr('Khách Walk-in', 'Walk-in Guest'),
            ),
            _InfoRow(
              context.tr('Điểm tin cậy', 'Trust score'),
              '${p.trustScore}/100',
            ),
            _InfoRow(context.tr('Số điện thoại', 'Phone'), p.phone ?? '—'),
            _InfoRow('Email', p.email ?? '—'),
            _InfoRow(
              context.tr('CCCD / Hộ chiếu', 'ID / Passport'),
              p.cccd ?? '—',
            ),
            _InfoRow(context.tr('Ngày sinh', 'Date of birth'), p.dob ?? '—'),
            _InfoRow(context.tr('Địa chỉ', 'Address'), p.address ?? '—'),
            _InfoRow(
              context.tr(
                'Tổng đơn / Đang ở / Đã hủy',
                'Total / Active / Cancelled',
              ),
              '${p.totalBookings} / ${p.activeBookings} / ${p.cancelledCount}',
            ),
            if (p.lastRoomId != null)
              _InfoRow(
                context.tr('Phòng gần nhất', 'Last room'),
                '${p.lastRoomId} (${p.lastStayDate ?? '—'})',
              ),
          ],
        ),
        const SizedBox(height: 12),

        // CCCD 2 sides
        if ((detail.cccdFront?.isNotEmpty ?? false) ||
            (detail.cccdBack?.isNotEmpty ?? false)) ...[
          _SectionCard(
            title: context.tr(
              'Ảnh CCCD / Giấy tờ tùy thân',
              'ID / Passport Photos',
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CccdImagePreview(
                      label: context.tr('Mặt trước', 'Front'),
                      source: detail.cccdFront,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CccdImagePreview(
                      label: context.tr('Mặt sau', 'Back'),
                      source: detail.cccdBack,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Admin / Director-only manual tier override
        _SectionCard(
          title: context.tr(
            'Điều chỉnh hạng thành viên',
            'Membership Tier Override',
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.purpleLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              context.tr('Admin / Giám đốc', 'Admin / Director'),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.purpleDark,
              ),
            ),
          ),
          children: [
            Text(
              context.tr(
                'Hạng tự động hiện tại: ${getLoyaltyTierMeta(p.computedTier, isEn: isEn).label}',
                'Current automatic tier: ${getLoyaltyTierMeta(p.computedTier, isEn: isEn).label}',
              ),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.onSurfaceMuted,
              ),
            ),
            if (p.hasManualTierOverride) ...[
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'Đang ghi đè: ${getLoyaltyTierMeta(p.tierOverride, isEn: isEn).label}${p.tierOverrideBy != null && p.tierOverrideBy!.isNotEmpty ? ' bởi ${p.tierOverrideBy}' : ''} (${p.tierOverrideReason ?? 'Không có lý do'})',
                  'Override active: ${getLoyaltyTierMeta(p.tierOverride, isEn: isEn).label}${p.tierOverrideBy != null && p.tierOverrideBy!.isNotEmpty ? ' by ${p.tierOverrideBy}' : ''} (${p.tierOverrideReason ?? 'No reason provided'})',
                ),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.purpleDark,
                ),
              ),
            ],
            if (canManageTier) ...[
              const SizedBox(height: 10),
              Form(
                key: _tierFormKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue:
                          _tierOverride.isEmpty ? null : _tierOverride,
                      decoration: InputDecoration(
                        labelText: context.tr(
                          'Chọn hạng áp dụng thủ công',
                          'Select manual tier',
                        ),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final t in kLoyaltyTierOrder)
                          DropdownMenuItem(
                            value: t.code,
                            child: Text(
                              '${getLoyaltyTierMeta(t.code, isEn: isEn).label}${t.discountPercent > 0 ? ' (-${t.discountPercent}%)' : ''}',
                            ),
                          ),
                      ],
                      onChanged: (val) =>
                          setState(() => _tierOverride = val ?? ''),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _tierReasonCtrl,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: context.tr(
                          'Lý do điều chỉnh hạng',
                          'Override reason',
                        ),
                        counterText: '',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) {
                        if (_tierOverride.isEmpty) return null;
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.length < 3 || trimmed.length > 500) {
                          return context.tr(
                            'Nhập lý do từ 3–500 ký tự.',
                            'Enter a reason (3–500 characters).',
                          );
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving || !p.hasManualTierOverride
                          ? null
                          : () => _saveCrm(clearTierOverride: true),
                      child: Text(
                        context.tr('Đặt lại tự động', 'Reset to auto'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving || _tierOverride.isEmpty
                          ? null
                          : () => _saveCrm(),
                      child: Text(context.tr('Áp dụng hạng', 'Apply tier')),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'Bạn không có quyền chỉnh sửa hạng thành viên thủ công.',
                  'You do not have permission to override membership tiers.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.onSurfaceSubtle,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        // CSKH preferences / channel / VAT / flag
        Form(
          key: _crmFormKey,
          child: _SectionCard(
            title: context.tr(
              'Sở thích, Kênh liên hệ & Xuất VAT',
              'Preferences, Contact & VAT',
            ),
            children: [
              DropdownButtonFormField<String>(
                initialValue:
                    kPreferredChannelLabels.containsKey(_preferredChannel)
                        ? _preferredChannel
                        : 'ZALO',
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Kênh liên hệ ưu tiên',
                    'Preferred contact channel',
                  ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                items: kPreferredChannelLabels.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          DomainL10n.preferredChannel(e.key, isEn: isEn),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (canManageNotes || canManageCustomers)
                    ? (v) => setState(() => _preferredChannel = v ?? 'ZALO')
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _companyCtrl,
                enabled: canManageNotes || canManageCustomers,
                maxLength: 150,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Tên công ty (xuất hóa đơn VAT)',
                    'Company name (VAT invoice)',
                  ),
                  counterText: '',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length > 150) {
                    return context.tr(
                      'Tên công ty tối đa 150 ký tự.',
                      'Company name max 150 characters.',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _taxCodeCtrl,
                enabled: canManageNotes || canManageCustomers,
                maxLength: 30,
                decoration: InputDecoration(
                  labelText: context.tr('Mã số thuế', 'Tax ID'),
                  counterText: '',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                validator: (value) => FormValidators.validateTaxCode(
                  value,
                  required: false,
                  isEn: isEn,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.tr('Sở thích lưu trú', 'Stay preferences'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in kCustomerPreferencePresets)
                    FilterChip(
                      label: Text(
                        DomainL10n.preferenceTag(preset, isEn: isEn),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: _preferences.contains(preset),
                      onSelected: (canManageNotes || canManageCustomers)
                          ? (selected) {
                              setState(() {
                                if (selected) {
                                  if (_preferences.length >= 30) {
                                    ToastHelper.warning(
                                      context,
                                      context.tr(
                                        'Tối đa 30 sở thích lưu trú.',
                                        'Maximum 30 stay preferences.',
                                      ),
                                    );
                                    return;
                                  }
                                  _preferences.add(preset);
                                } else {
                                  _preferences.remove(preset);
                                }
                              });
                            }
                          : null,
                    ),
                  for (final custom in _preferences
                      .where((p) => !kCustomerPreferencePresets.contains(p)))
                    InputChip(
                      label: Text(
                        custom,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onDeleted: (canManageNotes || canManageCustomers)
                          ? () => setState(() => _preferences.remove(custom))
                          : null,
                    ),
                ],
              ),
              if (canManageNotes || canManageCustomers) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customPrefCtrl,
                        maxLength: 60,
                        decoration: InputDecoration(
                          hintText: context.tr(
                            'Thêm sở thích khác...',
                            'Add custom preference...',
                          ),
                          counterText: '',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: () {
                        final text = _customPrefCtrl.text.trim();
                        if (text.isEmpty) return;
                        if (text.length > 60) {
                          ToastHelper.warning(
                            context,
                            context.tr(
                              'Mỗi sở thích tối đa 60 ký tự.',
                              'Each preference max 60 characters.',
                            ),
                          );
                          return;
                        }
                        if (_preferences.length >= 30) {
                          ToastHelper.warning(
                            context,
                            context.tr(
                              'Tối đa 30 sở thích lưu trú.',
                              'Maximum 30 stay preferences.',
                            ),
                          );
                          return;
                        }
                        final exists = _preferences.any(
                          (p) => p.toLowerCase() == text.toLowerCase(),
                        );
                        if (exists) {
                          ToastHelper.warning(
                            context,
                            context.tr(
                              'Sở thích này đã tồn tại.',
                              'This preference already exists.',
                            ),
                          );
                          return;
                        }
                        setState(() {
                          _preferences.add(text);
                          _customPrefCtrl.clear();
                        });
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
              if (canManageCustomers) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('customer_flag_dropdown'),
                  initialValue: kCustomerFlagMeta.containsKey(_flagStatus)
                      ? _flagStatus
                      : 'NORMAL',
                  decoration: InputDecoration(
                    labelText: context.tr('Đánh dấu CSKH', 'Care flag'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: kCustomerFlagMeta.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.code,
                          child: Text(
                            DomainL10n.customerFlagLabel(
                              m.code,
                              m.label,
                              isEn: isEn,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _flagStatus = v ?? 'NORMAL'),
                ),
                if (_flagStatus != 'NORMAL') ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const Key('customer_flag_reason_field'),
                    controller: _flagReasonCtrl,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: context.tr('Lý do gắn cờ', 'Flag reason'),
                      counterText: '',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (value) {
                      if (_flagStatus == 'NORMAL') return null;
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 3 || trimmed.length > 500) {
                        return context.tr(
                          'Vui lòng nhập lý do gắn cờ (3–500 ký tự).',
                          'Please enter a flag reason (3–500 characters).',
                        );
                      }
                      return null;
                    },
                  ),
                ],
              ],
              if (canManageNotes || canManageCustomers) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('customer_save_crm_btn'),
                    onPressed: _isSaving ? null : () => _saveCrm(),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      context.tr('Lưu thông tin CSKH', 'Save CRM Profile'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(List<BookingModel> bookings) {
    if (bookings.isEmpty) {
      return Center(
        child: Text(
          context.tr(
            'Khách chưa có lịch sử đặt phòng nào.',
            'No booking history yet.',
          ),
          style: const TextStyle(color: AppColors.onSurfaceMuted),
        ),
      );
    }

    final isEn = context.isEn;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final b = bookings[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'Phòng ${b.roomId}${b.roomName != null ? ' — ${b.roomName}' : ''}',
                        'Room ${b.roomId}${b.roomName != null ? ' — ${b.roomName}' : ''}',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Text(
                    DomainL10n.status(b.status, isEn: isEn),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: b.isCompleted
                          ? AppColors.successDark
                          : b.isCancelled
                              ? AppColors.dangerDark
                              : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  '${b.id} • ${b.checkIn} → ${b.checkOut} (${b.nights} đêm)',
                  '${b.id} • ${b.checkIn} → ${b.checkOut} (${b.nights} ${b.nights == 1 ? 'night' : 'nights'})',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (b.loyaltyDiscountAmount > 0)
                    Text(
                      context.tr(
                        'Ưu đãi -${b.loyaltyDiscountPercent}% (-${CurrencyFormatter.formatVND(b.loyaltyDiscountAmount)})',
                        'Discount -${b.loyaltyDiscountPercent}% (-${CurrencyFormatter.formatVND(b.loyaltyDiscountAmount)})',
                      ),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.successDark,
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Text(
                    CurrencyFormatter.formatVND(b.totalAmount),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotesTab({
    required CustomerDetailModel detail,
    required bool canManageNotes,
    required bool canManageCustomers,
  }) {
    final notes = detail.careNotes;
    final isEn = context.isEn;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (canManageNotes || canManageCustomers) ...[
          _SectionCard(
            title: context.tr('Thêm ghi chú CSKH theo ca', 'Add Shift Care Note'),
            children: [
              DropdownButtonFormField<String>(
                key: const Key('customer_note_category_dropdown'),
                initialValue: kCustomerNoteCategoryMeta.containsKey(_noteCategory)
                    ? _noteCategory
                    : 'CARE',
                decoration: InputDecoration(
                  labelText: context.tr('Phân loại ghi chú', 'Category'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                items: kCustomerNoteCategoryMeta.values
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.code,
                        child: Text(
                          DomainL10n.noteCategoryLabel(
                            m.code,
                            m.label,
                            isEn: isEn,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _noteCategory = v ?? 'CARE'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteContentCtrl,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  hintText: context.tr(
                    'Nhập ghi chú phục vụ / phản hồi khách hàng...',
                    'Enter service note or guest feedback...',
                  ),
                  counterText: '',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _addNote,
                  icon: const Icon(Icons.add_comment_rounded),
                  label: Text(context.tr('Thêm ghi chú', 'Add note')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (notes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                context.tr('Chưa có ghi chú CSKH nào.', 'No care notes yet.'),
                style: const TextStyle(color: AppColors.onSurfaceMuted),
              ),
            ),
          )
        else
          for (final note in notes) ...[
            Builder(
              builder: (_) {
                final catMeta = getCustomerNoteCategoryMeta(
                  note.category,
                  isEn: isEn,
                );
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: catMeta.backgroundColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              catMeta.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: catMeta.foregroundColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (canManageCustomers)
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              onPressed:
                                  _isSaving ? null : () => _deleteNote(note.id),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        note.content,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          note.createdByName ?? context.tr('Hệ thống', 'System'),
                          if (note.createdByRole != null &&
                              note.createdByRole!.trim().isNotEmpty)
                            DomainL10n.roleName(note.createdByRole, isEn: isEn),
                          if (note.createdAt != null &&
                              note.createdAt!.trim().isNotEmpty)
                            note.createdAt!,
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceSubtle,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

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
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CccdImagePreview extends StatelessWidget {
  const _CccdImagePreview({required this.label, required this.source});

  final String label;
  final String? source;

  Uint8List? _tryDecodeDataUri(String raw) {
    final idx = raw.indexOf('base64,');
    if (idx == -1) return null;
    try {
      return base64Decode(raw.substring(idx + 7));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final raw = source?.trim() ?? '';
    Widget content;
    if (raw.isEmpty) {
      content = Center(
        child: Text(
          context.tr('Chưa có ảnh', 'No photo'),
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.onSurfaceSubtle,
          ),
        ),
      );
    } else if (raw.startsWith('data:image')) {
      final bytes = _tryDecodeDataUri(raw);
      content = bytes != null
          ? Image.memory(bytes, fit: BoxFit.cover)
          : const Center(child: Icon(Icons.broken_image_outlined));
    } else {
      content = Image.network(
        raw,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Center(child: Icon(Icons.broken_image_outlined)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 92,
            width: double.infinity,
            color: AppColors.surfaceRecessed,
            child: content,
          ),
        ),
      ],
    );
  }
}
