import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        "Đã thêm vai trò '${created.name}' (${created.id}) vào ma trận quyền hạn.",
        title: 'Tạo vai trò mới',
      );
      Navigator.of(context).pop(created);
    } else {
      final err =
          ref.read(rolesProvider).errorMessage ?? 'Không thể tạo vai trò mới.';
      ToastHelper.error(context, err, title: 'Lỗi tạo vai trò');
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tạo Vai Trò Chức Danh Mới',
                          style: TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Thêm vai trò mới vào ma trận phân quyền RBAC',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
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
                decoration: const InputDecoration(
                  labelText: 'Tên Vai Trò (Chức Danh) *',
                  hintText: 'VD: Quản Lý F&B Nhà Hàng',
                  prefixIcon: Icon(
                    Icons.work_outline_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên vai trò.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('create_role_id_field'),
                controller: _idController,
                enabled: !_isSubmitting,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Mã Vai Trò (ID không dấu) *',
                  hintText: 'VD: fnb_manager',
                  prefixIcon: Icon(
                    Icons.key_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final normalized = RbacHelper.normalizeRoleId(value);
                  if (normalized.isEmpty) {
                    return 'Mã vai trò không hợp lệ (dùng chữ cái/số không dấu).';
                  }
                  final duplicate = existingRoles.any(
                    (r) => RbacHelper.normalizeRoleId(r.id) == normalized,
                  );
                  if (duplicate) {
                    return "Mã vai trò '$normalized' đã tồn tại.";
                  }
                  return null;
                },
              ),
              if (previewNormalized.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text(
                      'Chuẩn hóa thành: ',
                      style: TextStyle(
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
              const Text(
                'Màu Sắc Nhận Diện',
                style: TextStyle(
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
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Mô Tả Nhiệm Vụ',
                  hintText: 'Mô tả phạm vi trách nhiệm của vai trò...',
                  prefixIcon: Icon(
                    Icons.notes_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('create_role_submit_btn'),
                label: 'Khởi Tạo Vai Trò Mới',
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
