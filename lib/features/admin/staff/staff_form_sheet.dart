import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_repository.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Opens a modal bottom sheet for creating or editing a staff member (`StaffModal`).
Future<UserModel?> showStaffFormSheet(
  BuildContext context, {
  UserModel? staffToEdit,
}) {
  return showModalBottomSheet<UserModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StaffFormSheet(staffToEdit: staffToEdit),
  );
}

/// Form bottom sheet for adding or updating internal staff (`POST /public/staff`).
class StaffFormSheet extends ConsumerStatefulWidget {
  const StaffFormSheet({
    super.key,
    this.staffToEdit,
  });

  final UserModel? staffToEdit;

  @override
  ConsumerState<StaffFormSheet> createState() => _StaffFormSheetState();
}

class _StaffFormSheetState extends ConsumerState<StaffFormSheet> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late String _selectedRoleId;
  late String _selectedStatus;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  bool get _isEditing => widget.staffToEdit != null;
  bool get _isEditingSysAdmin => widget.staffToEdit?.isSysAdmin == true;

  @override
  void initState() {
    super.initState();
    final staff = widget.staffToEdit;
    _nameController = TextEditingController(
      text: staff?.displayName ?? '',
    );
    _usernameController = TextEditingController(
      text: staff?.username ?? '',
    );
    _passwordController = TextEditingController();
    _emailController = TextEditingController(text: staff?.email ?? '');
    _phoneController = TextEditingController(text: staff?.phone ?? '');

    final roles = _availableRolesRaw();
    final rawInitialRole = staff != null
        ? staff.normalizedRoleId
        : (roles.isNotEmpty ? roles.first.id : 'ROLE_RECEPTIONIST');
    final normInitial = RbacHelper.normalizeRoleId(rawInitialRole);
    _selectedRoleId =
        normInitial.isNotEmpty ? normInitial : 'ROLE_RECEPTIONIST';

    _selectedStatus =
        staff != null && staff.isLocked ? 'locked' : 'active';
  }

  List<RoleModel> _availableRolesRaw() {
    final fromRoles = ref.read(rolesProvider).roles;
    if (fromRoles.isNotEmpty) return fromRoles;
    return ref.read(adminContextProvider).rolesConfig;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<RoleModel> _buildSelectableRoles(
    List<RoleModel> allRoles, {
    required bool callerIsSysAdmin,
  }) {
    final filtered = allRoles.where((r) {
      final norm = RbacHelper.normalizeRoleId(r.id);
      if (norm == 'ROLE_USER') return false;
      if (norm == 'ROLE_SYSADMIN' && !callerIsSysAdmin && !_isEditingSysAdmin) {
        return false;
      }
      return true;
    }).toList();

    if (!filtered.any(
      (r) => RbacHelper.normalizeRoleId(r.id) == _selectedRoleId,
    )) {
      final fallbackName = widget.staffToEdit?.roleName.isNotEmpty == true
          ? widget.staffToEdit!.roleName
          : _selectedRoleId;
      filtered.add(
        RoleModel(
          id: _selectedRoleId,
          name: fallbackName,
          badgeColor: '#64748b',
        ),
      );
    }

    return filtered;
  }

  Future<void> _submit(List<RoleModel> roleOptions) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    RoleModel? matchedRole;
    for (final role in roleOptions) {
      if (RbacHelper.normalizeRoleId(role.id) == _selectedRoleId) {
        matchedRole = role;
        break;
      }
    }

    final payload = StaffSavePayload(
      id: widget.staffToEdit?.id,
      name: name,
      fullName: name,
      username: username.isNotEmpty ? username : email,
      email: email,
      phone: phone,
      roleId: _selectedRoleId,
      roleName: matchedRole?.name ?? _selectedRoleId,
      status: _selectedStatus,
      active: _selectedStatus == 'active',
      password: password.trim().isNotEmpty ? password : null,
      lastLogin: widget.staffToEdit?.lastLogin,
    );

    setState(() => _isSubmitting = true);
    final saved = await ref.read(staffProvider.notifier).saveStaff(payload);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (saved != null) {
      ToastHelper.success(
        context,
        _isEditing
            ? 'Đã cập nhật thông tin cho ${saved.displayName}.'
            : 'Đã cấp tài khoản cho ${saved.displayName} (${saved.id}).',
        title: _isEditing ? 'Cập nhật nhân sự' : 'Thêm nhân sự thành công',
      );
      Navigator.of(context).pop(saved);
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          'Không thể lưu thông tin nhân sự lên máy chủ.';
      ToastHelper.error(context, err, title: 'Lỗi lưu nhân sự');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final adminCtx = ref.watch(adminContextProvider);
    final rolesFromProvider = ref.watch(rolesProvider.select((s) => s.roles));
    final allRoles = rolesFromProvider.isNotEmpty
        ? rolesFromProvider
        : adminCtx.rolesConfig;

    final roleOptions = _buildSelectableRoles(
      allRoles,
      callerIsSysAdmin: adminCtx.isSysAdminUser,
    );
    final effectiveSelectedRole = roleOptions.any(
      (r) => RbacHelper.normalizeRoleId(r.id) == _selectedRoleId,
    )
        ? _selectedRoleId
        : roleOptions.first.id;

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
                    child: Icon(
                      _isEditing
                          ? Icons.manage_accounts_rounded
                          : Icons.person_add_alt_1_rounded,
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
                          _isEditing
                              ? 'Chỉnh Sửa Nhân Sự (${widget.staffToEdit!.id})'
                              : 'Thêm Nhân Sự Mới',
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _isEditing
                              ? 'Cập nhật hồ sơ & phân gán vai trò'
                              : 'Cấp tài khoản đăng nhập hệ thống quản trị',
                          style: const TextStyle(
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
                key: const Key('staff_form_name_field'),
                controller: _nameController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Họ và Tên Nhân Viên *',
                  hintText: 'VD: Vũ Hoàng Long',
                  prefixIcon: Icon(
                    Icons.badge_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập họ và tên nhân viên.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_username_field'),
                controller: _usernameController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Tên Đăng Nhập *',
                  hintText: 'VD: long.vu',
                  prefixIcon: Icon(
                    Icons.alternate_email_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên đăng nhập.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_password_field'),
                controller: _passwordController,
                enabled: !_isSubmitting,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: _isEditing
                      ? 'Mật Khẩu (Để trống nếu không đổi)'
                      : 'Mật Khẩu *',
                  hintText: _isEditing
                      ? 'Nhập mật khẩu mới nếu muốn đổi'
                      : 'Tối thiểu 6 ký tự',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.goldDark,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) {
                  final raw = value ?? '';
                  if (!_isEditing && raw.trim().isEmpty) {
                    return 'Vui lòng nhập mật khẩu (tối thiểu 6 ký tự).';
                  }
                  if (raw.isNotEmpty && raw.length < 6) {
                    return 'Mật khẩu phải có ít nhất 6 ký tự.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_email_field'),
                controller: _emailController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Nội Bộ *',
                  hintText: 'long.vu@grandhotel.vn',
                  prefixIcon: Icon(
                    Icons.email_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Vui lòng nhập email nội bộ.';
                  }
                  if (!_emailRegex.hasMatch(trimmed)) {
                    return 'Email không đúng định dạng.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_phone_field'),
                controller: _phoneController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Số Điện Thoại *',
                  hintText: '0912345678',
                  prefixIcon: Icon(
                    Icons.phone_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập số điện thoại.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('staff_form_role_field'),
                initialValue: effectiveSelectedRole,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Phân Gán Vai Trò (Role) *',
                  prefixIcon: Icon(
                    Icons.shield_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                items: roleOptions
                    .map(
                      (r) => DropdownMenuItem<String>(
                        value: RbacHelper.normalizeRoleId(r.id),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.parseHexColor(r.badgeColor),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                r.name.isNotEmpty ? r.name : r.id,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (_isSubmitting || _isEditingSysAdmin)
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedRoleId = val);
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('staff_form_status_field'),
                initialValue: _selectedStatus,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Trạng Thái Tài Khoản',
                  prefixIcon: Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'active',
                    child: Text('Đang hoạt động'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'locked',
                    child: Text('Tạm khóa'),
                  ),
                ],
                onChanged: (_isSubmitting || _isEditingSysAdmin)
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedStatus = val);
                        }
                      },
              ),
              if (_isEditingSysAdmin) ...[
                const SizedBox(height: 8),
                const Text(
                  'Tài khoản SysAdmin được bảo vệ: không thể hạ cấp vai trò hoặc tạm khóa.',
                  style: TextStyle(
                    color: AppColors.warningDark,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('staff_form_submit_btn'),
                label: 'Lưu Thông Tin Nhân Sự',
                icon: Icons.how_to_reg_rounded,
                variant: LuxuryButtonVariant.gold,
                isLoading: _isSubmitting,
                fullWidth: true,
                onPressed: () => _submit(roleOptions),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
