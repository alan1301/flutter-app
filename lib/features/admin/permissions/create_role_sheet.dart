import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Opens a modal bottom sheet for creating a new RBAC role (`NewRoleModal`).
Future<RoleModel?> showCreateRoleSheet(BuildContext context) {
  return showModalBottomSheet<RoleModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => const CreateRoleSheet(),
  );
}

/// Form bottom sheet for creating a new RBAC role (`PUT /public/roles/{id}`).
class CreateRoleSheet extends ConsumerStatefulWidget {
  const CreateRoleSheet({super.key});

  @override
  ConsumerState<CreateRoleSheet> createState() => _CreateRoleSheetState();
}

class _CreateRoleSheetState extends ConsumerState<CreateRoleSheet> {
  static const List<String> _colorPalette = [
    '#0284c7',
    '#D4AF37',
    '#10B981',
    '#8B5CF6',
    '#EF4444',
    '#F59E0B',
    '#0F172A',
    '#EC4899',
    '#14B8A6',
    '#64748B',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _descController = TextEditingController();

  String _selectedColor = '#0284c7';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final created = await ref.read(rolesProvider.notifier).createRole(
          rawId: _idController.text,
          name: _nameController.text.trim(),
          badgeColor: _selectedColor,
          description: _descController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (created != null) {
      ToastHelper.success(
        context,
        context.tr(
          "Đã thêm vai trò '${created.name}' vào ma trận quyền hạn.",
          "Added role '${created.name}' to the permissions matrix.",
        ),
        title: context.tr('Tạo vai trò mới', 'Role created'),
      );
      Navigator.of(context).pop(created);
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          context.tr(
            'Không thể tạo vai trò mới.',
            'Unable to create new role.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Lỗi tạo vai trò', 'Create role failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final existingRoles = ref.watch(rolesProvider.select((s) => s.roles));
    final previewNormalized = RbacHelper.normalizeRoleId(_idController.text);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.navyDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.goldPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppColors.goldPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'Tạo Vai Trò Chức Danh Mới',
                            'Create New Role',
                          ),
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          context.tr(
                            'Thêm vai trò mới vào ma trận phân quyền RBAC',
                            'Add a custom role to the RBAC permissions matrix',
                          ),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Đóng', 'Close'),
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('create_role_name_field'),
                controller: _nameController,
                enabled: !_isSubmitting,
                maxLength: 100,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr(
                    'Tên Vai Trò (Chức Danh) *',
                    'Role Display Name *',
                  ),
                  hintText: context.tr(
                    'VD: Quản Lý F&B Nhà Hàng',
                    'e.g. Restaurant F&B Manager',
                  ),
                  prefixIcon: const Icon(
                    Icons.work_outline_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return context.tr(
                      'Vui lòng nhập tên vai trò.',
                      'Please enter a role name.',
                    );
                  }
                  if (trimmed.length < 2 || trimmed.length > 100) {
                    return context.tr(
                      'Tên vai trò phải từ 2 đến 100 ký tự.',
                      'Role name must be between 2 and 100 characters.',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('create_role_id_field'),
                controller: _idController,
                enabled: !_isSubmitting,
                maxLength: 59,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr(
                    'Mã Vai Trò (ID không dấu) *',
                    'Role ID (ASCII letters/numbers) *',
                  ),
                  hintText: context.tr('VD: fnb_manager', 'e.g. fnb_manager'),
                  prefixIcon: const Icon(
                    Icons.key_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  final stripped = raw.replaceFirst(RegExp(r'^ROLE_', caseSensitive: false), '');
                  if (raw.isEmpty || stripped.isEmpty) {
                    return context.tr(
                      'Mã vai trò không hợp lệ (dùng chữ cái/số không dấu).',
                      'Invalid role ID (use ASCII letters or numbers).',
                    );
                  }
                  if (!RegExp(r'^[A-Za-z0-9_]+$').hasMatch(raw)) {
                    return context.tr(
                      'Mã vai trò chỉ gồm chữ không dấu, số và dấu gạch dưới (_).',
                      'Role ID may only contain ASCII letters, digits, and underscores.',
                    );
                  }
                  final normalized = RbacHelper.normalizeRoleId(raw);
                  if (normalized.isEmpty || normalized.length > 64) {
                    return context.tr(
                      'Mã vai trò không hợp lệ (tối đa 64 ký tự).',
                      'Invalid role ID (max 64 characters).',
                    );
                  }
                  if (RolesNotifier.protectedSystemRoles.contains(normalized) ||
                      existingRoles.any(
                        (r) => RbacHelper.normalizeRoleId(r.id) == normalized,
                      )) {
                    return context.tr(
                      "Mã vai trò '$normalized' đã tồn tại.",
                      "Role ID '$normalized' already exists.",
                    );
                  }
                  return null;
                },
              ),
              if (previewNormalized.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      context.tr('Chuẩn hóa thành: ', 'Normalized as: '),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.parseHexColor(_selectedColor)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        previewNormalized,
                        style: TextStyle(
                          color: AppColors.parseHexColor(_selectedColor),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Text(
                context.tr('Màu Sắc Nhận Diện', 'Badge Color'),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final hex in _colorPalette)
                    InkWell(
                      key: Key('role_color_swatch_$hex'),
                      borderRadius: BorderRadius.circular(99),
                      onTap: _isSubmitting
                          ? null
                          : () => setState(() => _selectedColor = hex),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.parseHexColor(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == hex
                                ? AppColors.navyDark
                                : Colors.white,
                            width: _selectedColor == hex ? 3 : 1.5,
                          ),
                          boxShadow: [
                            if (_selectedColor == hex)
                              BoxShadow(
                                color: AppColors.parseHexColor(hex)
                                    .withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                          ],
                        ),
                        child: _selectedColor == hex
                            ? const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('create_role_desc_field'),
                controller: _descController,
                enabled: !_isSubmitting,
                maxLength: 500,
                maxLines: 2,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr('Mô Tả Nhiệm Vụ', 'Responsibilities'),
                  hintText: context.tr(
                    'Mô tả phạm vi trách nhiệm của vai trò...',
                    'Describe the scope of responsibilities for this role...',
                  ),
                  prefixIcon: const Icon(
                    Icons.notes_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('create_role_submit_btn'),
                label: context.tr('Khởi Tạo Vai Trò Mới', 'Create Role'),
                icon: Icons.add_rounded,
                variant: LuxuryButtonVariant.gold,
                isLoading: _isSubmitting,
                fullWidth: true,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
