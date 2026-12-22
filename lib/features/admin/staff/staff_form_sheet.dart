import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/phone_input_field.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_repository.dart';
import 'package:hotel_mobile_app/features/admin/staff/widgets/staff_form_sections.dart';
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
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late String _phoneCountryCode;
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
    final splitPhone = FormValidators.splitPhoneNumber(staff?.phone);
    _phoneCountryCode = splitPhone.countryCode;
    _phoneController = TextEditingController(text: splitPhone.localNumber);

    final roles = _availableRolesRaw();
    final rawInitialRole = staff != null
        ? staff.normalizedRoleId
        : (roles.isNotEmpty ? roles.first.id : 'ROLE_RECEPTIONIST');
    final normInitial = RbacHelper.normalizeRoleId(rawInitialRole);
    _selectedRoleId =
        normInitial.isNotEmpty ? normInitial : 'ROLE_RECEPTIONIST';

    _selectedStatus = staff != null && staff.isLocked ? 'locked' : 'active';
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

  Future<void> _submit(List<RoleModel> roleOptions) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final phone = FormValidators.composePhoneNumber(
      _phoneCountryCode,
      _phoneController.text,
    );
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
            ? context.tr(
                'Đã cập nhật thông tin cho ${saved.displayName}.',
                'Updated account for ${saved.displayName}.',
              )
            : context.tr(
                'Đã cấp tài khoản cho ${saved.displayName}.',
                'Created account for ${saved.displayName}.',
              ),
        title: _isEditing
            ? context.tr('Cập nhật nhân sự', 'Staff updated')
            : context.tr('Thêm nhân sự thành công', 'Staff added'),
      );
      Navigator.of(context).pop(saved);
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          context.tr(
            'Không thể lưu thông tin nhân sự lên máy chủ.',
            'Unable to save staff member.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Lỗi lưu nhân sự', 'Save failed'),
      );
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

    final roleOptions = buildSelectableStaffRoles(
      allRoles: allRoles,
      selectedRoleId: _selectedRoleId,
      callerIsSysAdmin: adminCtx.isSysAdminUser,
      isEditingSysAdmin: _isEditingSysAdmin,
      staffToEdit: widget.staffToEdit,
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
              StaffFormHeader(
                isEditing: _isEditing,
                staffDisplayName: widget.staffToEdit?.displayName,
                isSubmitting: _isSubmitting,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('staff_form_name_field'),
                controller: _nameController,
                enabled: !_isSubmitting,
                maxLength: 100,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr(
                    'Họ và Tên Nhân Viên *',
                    'Full Name *',
                  ),
                  hintText: context.tr('VD: Vũ Hoàng Long', 'e.g. Jane Smith'),
                  prefixIcon: const Icon(
                    Icons.badge_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) => FormValidators.validateHumanName(
                  value,
                  required: true,
                  min: 2,
                  max: 100,
                  labelVi: 'họ và tên nhân viên',
                  labelEn: 'full name',
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_username_field'),
                controller: _usernameController,
                enabled: !_isSubmitting,
                maxLength: 100,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr('Tên Đăng Nhập *', 'Username *'),
                  hintText: context.tr('VD: long.vu', 'e.g. jane.smith'),
                  prefixIcon: const Icon(
                    Icons.alternate_email_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) => FormValidators.validateUsername(
                  value,
                  required: true,
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_password_field'),
                controller: _passwordController,
                enabled: !_isSubmitting,
                maxLength: 100,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: _isEditing
                      ? context.tr(
                          'Mật Khẩu (Để trống nếu không đổi)',
                          'Password (leave blank to keep)',
                        )
                      : context.tr('Mật Khẩu *', 'Password *'),
                  hintText: _isEditing
                      ? context.tr(
                          'Nhập mật khẩu mới nếu muốn đổi',
                          'Enter a new password if changing',
                        )
                      : context.tr('Tối thiểu 8 ký tự', 'Minimum 8 characters'),
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.goldDark,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? context.tr('Hiện mật khẩu', 'Show password')
                        : context.tr('Ẩn mật khẩu', 'Hide password'),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) => FormValidators.validatePassword(
                  value,
                  required: !_isEditing,
                  min: 8,
                  max: 100,
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('staff_form_email_field'),
                controller: _emailController,
                enabled: !_isSubmitting,
                maxLength: 150,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  counterText: '',
                  labelText: context.tr('Email Nội Bộ *', 'Staff Email *'),
                  hintText: 'long.vu@grandhotel.vn',
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) => FormValidators.validateEmail(
                  value,
                  required: true,
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              PhoneInputField(
                fieldKey: const Key('staff_form_phone_field'),
                controller: _phoneController,
                countryCode: _phoneCountryCode,
                onCountryCodeChanged: (code) =>
                    setState(() => _phoneCountryCode = code),
                enabled: !_isSubmitting,
                required: true,
                labelText: context.tr('Số Điện Thoại *', 'Phone Number *'),
                hintText: '0912345678',
                iconColor: AppColors.goldDark,
              ),
              const SizedBox(height: 12),
              StaffRoleAndStatusFields(
                roleOptions: roleOptions,
                effectiveSelectedRole: effectiveSelectedRole,
                selectedStatus: _selectedStatus,
                isDisabled: _isSubmitting || _isEditingSysAdmin,
                isEditingSysAdmin: _isEditingSysAdmin,
                onRoleChanged: (val) => setState(() => _selectedRoleId = val),
                onStatusChanged: (val) => setState(() => _selectedStatus = val),
              ),
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('staff_form_submit_btn'),
                label: context.tr(
                  'Lưu Thông Tin Nhân Sự',
                  'Save Staff Member',
                ),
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
