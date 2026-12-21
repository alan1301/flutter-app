import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// User profile & CCCD verification screen supporting standalone route and tab embedding.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    super.key,
    this.embeddedInShell = false,
  });

  final bool embeddedInShell;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const List<String> _genderOptions = ['Nam', 'Nữ', 'Khác'];

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _nationalityController = TextEditingController();
  final _addressController = TextEditingController();
  final _cccdController = TextEditingController();
  final _cccdDateController = TextEditingController();
  final _cccdPlaceController = TextEditingController();

  String _gender = 'Nam';
  String? _cccdFrontBase64;
  String? _cccdBackBase64;
  String? _hydratedUserKey;

  @override
  void initState() {
    super.initState();
    final initialUser = ref.read(authProvider).user;
    if (initialUser != null) {
      _hydrateFromUser(initialUser);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _nationalityController.dispose();
    _addressController.dispose();
    _cccdController.dispose();
    _cccdDateController.dispose();
    _cccdPlaceController.dispose();
    super.dispose();
  }

  void _hydrateFromUser(UserModel user, {bool force = false}) {
    final nextKey = '${user.id}_${user.updatedAt?.millisecondsSinceEpoch ?? 0}';
    if (!force && _hydratedUserKey == nextKey) return;
    _hydratedUserKey = nextKey;

    _fullNameController.text = user.displayName.toUpperCase();
    _phoneController.text = user.phone ?? '';
    _emailController.text = (user.email != null && user.email!.isNotEmpty)
        ? user.email!
        : user.username;
    _dobController.text = DateFormatter.formatDate(user.dob, fallback: '');
    _gender = _genderOptions.contains(user.gender) ? user.gender! : 'Nam';
    _nationalityController.text =
        (user.nationality != null && user.nationality!.trim().isNotEmpty)
            ? user.nationality!
            : 'Việt Nam';
    _addressController.text = user.address ?? '';
    _cccdController.text = user.cccd ?? '';
    _cccdDateController.text =
        DateFormatter.formatDate(user.cccdDate, fallback: '');
    _cccdPlaceController.text = user.cccdPlace ?? '';
    _cccdFrontBase64 = user.cccdFront;
    _cccdBackBase64 = user.cccdBack;
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required DateTime initialDate,
    required DateTime firstDate,
  }) async {
    final parsed = DateFormatter.tryParseFlexible(controller.text);
    final now = DateTime.now();
    final safeInitial = parsed != null &&
            !parsed.isBefore(firstDate) &&
            !parsed.isAfter(now)
        ? parsed
        : initialDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.navyDark,
                  onPrimary: AppColors.goldPrimary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        controller.text = DateFormatter.formatDateObj(picked);
      });
    }
  }

  Future<void> _submitProfileUpdate() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final currentUser = ref.read(authProvider).user;
    final payload = ProfileUpdatePayload(
      fullName: _fullNameController.text,
      phone: _phoneController.text,
      dob: DateFormatter.toIsoDate(_dobController.text),
      gender: _gender,
      nationality: _nationalityController.text,
      address: _addressController.text,
      cccd: _cccdController.text,
      cccdDate: DateFormatter.toIsoDate(_cccdDateController.text),
      cccdPlace: _cccdPlaceController.text,
      cccdFront: _cccdFrontBase64,
      cccdBack: _cccdBackBase64,
      avatar: currentUser?.avatar,
    );

    final updated = await ref.read(authProvider.notifier).updateProfile(payload);
    if (!mounted || updated == null) return;

    setState(() {
      _hydrateFromUser(updated, force: true);
    });
    ToastHelper.success(
      context,
      'Thông tin cá nhân và ảnh CCCD đã được lưu trữ thành công.',
      title: 'Cập nhật hồ sơ thành công',
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xác nhận đăng xuất'),
          content: const Text(
            'Quý khách có chắc chắn muốn đăng xuất khỏi tài khoản Grand Hotel?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Đăng xuất'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) return;
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    ToastHelper.info(
      context,
      'Quý khách đã đăng xuất an toàn khỏi hệ thống.',
      title: 'Đã đăng xuất',
    );
    context.go(AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.user != null && previous?.user != next.user) {
        setState(() {
          _hydrateFromUser(next.user!, force: true);
        });
      }
    });

    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(title: const Text('HỒ SƠ CÁ NHÂN')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: LuxuryButton(
              label: 'Đăng nhập ngay',
              variant: LuxuryButtonVariant.gold,
              onPressed: () => context.go(AppRoutes.login),
            ),
          ),
        ),
      );
    }

    final isValidCccdNumber = FormValidators.isValidCccd(user.cccd);
    final hasBothImages =
        (user.cccdFront?.trim().isNotEmpty == true) &&
        (user.cccdBack?.trim().isNotEmpty == true);
    final hasVerifiedCccd = isValidCccdNumber && hasBothImages;
    final hasNumberOnly = isValidCccdNumber && !hasBothImages;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embeddedInShell,
        title: const Text('HỒ SƠ & ĐỊNH DANH'),
        leading: widget.embeddedInShell
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.explore);
                  }
                },
              ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildUserSummaryCard(
                  user,
                  hasVerifiedCccd: hasVerifiedCccd,
                  hasNumberOnly: hasNumberOnly,
                ),
                if (user.hasAdminAccess) ...[
                  const SizedBox(height: 16),
                  _buildAdminAccessCard(user),
                ],
                if (authState.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  AuthErrorBanner(
                    message: authState.errorMessage!,
                    isRateLimited: authState.isRateLimited,
                    onDismiss: () =>
                        ref.read(authProvider.notifier).clearError(),
                  ),
                ],
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _ProfileSectionHeader(
                          icon: Icons.person_outline_rounded,
                          title: '1. Thông tin liên hệ',
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('profile_fullname_field'),
                          controller: _fullNameController,
                          enabled: !authState.isLoading,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [UpperCaseTextFormatter()],
                          decoration: const InputDecoration(
                            labelText: 'Họ và tên *',
                            prefixIcon: Icon(
                              Icons.badge_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập họ và tên.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_phone_field'),
                          controller: _phoneController,
                          enabled: !authState.isLoading,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Số điện thoại *',
                            prefixIcon: Icon(
                              Icons.phone_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) => FormValidators.validateVnPhone(
                            value,
                            required: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_email_field'),
                          controller: _emailController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: 'Email / Tài khoản',
                            fillColor: const Color(0xFFF1F5F9),
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                key: const Key('profile_dob_field'),
                                controller: _dobController,
                                readOnly: true,
                                enabled: !authState.isLoading,
                                onTap: () => _pickDate(
                                  _dobController,
                                  initialDate: DateTime(1995, 1, 1),
                                  firstDate: DateTime(1920, 1, 1),
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Ngày sinh',
                                  hintText: 'dd/MM/yyyy',
                                  prefixIcon: Icon(
                                    Icons.calendar_today_outlined,
                                    color: AppColors.goldDark,
                                    size: 19,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('profile_gender_$_gender'),
                                initialValue: _gender,
                                decoration: const InputDecoration(
                                  labelText: 'Giới tính',
                                ),
                                items: _genderOptions
                                    .map(
                                      (option) => DropdownMenuItem<String>(
                                        value: option,
                                        child: Text(option),
                                      ),
                                    )
                                    .toList(),
                                onChanged: authState.isLoading
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setState(() => _gender = value);
                                        }
                                      },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_nationality_field'),
                          controller: _nationalityController,
                          enabled: !authState.isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Quốc tịch',
                            prefixIcon: Icon(
                              Icons.public_rounded,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_address_field'),
                          controller: _addressController,
                          enabled: !authState.isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Địa chỉ thường trú',
                            prefixIcon: Icon(
                              Icons.location_on_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const _ProfileSectionHeader(
                          icon: Icons.credit_card_rounded,
                          title: '2. Định danh CCCD & Ảnh chụp',
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('profile_cccd_field'),
                          controller: _cccdController,
                          enabled: !authState.isLoading,
                          maxLength: 30,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Số CCCD (9 hoặc 12 số)',
                            counterText: '',
                            prefixIcon: Icon(
                              Icons.badge_rounded,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) => FormValidators.validateCccd(
                            value,
                            required: false,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_cccd_date_field'),
                          controller: _cccdDateController,
                          readOnly: true,
                          enabled: !authState.isLoading,
                          onTap: () => _pickDate(
                            _cccdDateController,
                            initialDate: DateTime(2022, 1, 1),
                            firstDate: DateTime(1970, 1, 1),
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Ngày cấp CCCD',
                            hintText: 'dd/MM/yyyy',
                            prefixIcon: Icon(
                              Icons.event_available_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_cccd_place_field'),
                          controller: _cccdPlaceController,
                          enabled: !authState.isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Nơi cấp CCCD',
                            prefixIcon: Icon(
                              Icons.account_balance_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: CccdUploadPicker(
                                key: const Key('profile_cccd_front_picker'),
                                label: 'Đổi CCCD Mặt Trước',
                                imageBase64: _cccdFrontBase64,
                                enabled: !authState.isLoading,
                                onImageChanged: (val) =>
                                    setState(() => _cccdFrontBase64 = val),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CccdUploadPicker(
                                key: const Key('profile_cccd_back_picker'),
                                label: 'Đổi CCCD Mặt Sau',
                                imageBase64: _cccdBackBase64,
                                enabled: !authState.isLoading,
                                onImageChanged: (val) =>
                                    setState(() => _cccdBackBase64 = val),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        LuxuryButton(
                          key: const Key('profile_save_btn'),
                          label: authState.isLoading
                              ? 'Đang lưu hồ sơ...'
                              : 'Lưu Thay Đổi Hồ Sơ',
                          icon: Icons.save_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isLoading: authState.isLoading,
                          fullWidth: true,
                          onPressed:
                              authState.isLoading ? null : _submitProfileUpdate,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                LuxuryButton(
                  key: const Key('profile_logout_btn'),
                  label: 'Đăng Xuất',
                  icon: Icons.logout_rounded,
                  variant: LuxuryButtonVariant.danger,
                  fullWidth: true,
                  onPressed: authState.isLoading ? null : _confirmLogout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserSummaryCard(
    UserModel user, {
    required bool hasVerifiedCccd,
    required bool hasNumberOnly,
  }) {
    final avatarRaw = user.avatar?.trim() ?? '';
    final isImageAvatar = avatarRaw.toLowerCase().startsWith('http') ||
        avatarRaw.toLowerCase().startsWith('data:image');
    final initial = AvatarHelper.getAvatarInitial(
      isImageAvatar ? user.displayName : (avatarRaw.isNotEmpty ? avatarRaw : user.displayName),
      fallback: 'U',
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.navyDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.goldPrimary,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.goldGlow,
                    blurRadius: 16,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: isImageAvatar
                  ? Base64ImageView(
                      imageSource: avatarRaw,
                      width: 66,
                      height: 66,
                      fit: BoxFit.cover,
                    )
                  : Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.goldPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.navyDark,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user.email ?? user.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (hasVerifiedCccd)
                        const StatusBadge(
                          label: 'Đã đủ hồ sơ CCCD',
                          type: StatusBadgeType.verified,
                          icon: Icons.verified_rounded,
                        )
                      else if (hasNumberOnly)
                        const StatusBadge(
                          label: 'Đã khai báo số (thiếu ảnh)',
                          type: StatusBadgeType.reserved,
                          icon: Icons.pending_outlined,
                        )
                      else
                        const StatusBadge(
                          label: 'Chưa cập nhật CCCD',
                          type: StatusBadgeType.reserved,
                          icon: Icons.error_outline_rounded,
                        ),
                      if (user.roleName.trim().isNotEmpty)
                        StatusBadge(
                          label: user.roleName,
                          type: user.hasAdminAccess
                              ? StatusBadgeType.deposit
                              : StatusBadgeType.neutral,
                          showDot: false,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminAccessCard(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(
          color: AppColors.primaryBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Quyền Quản Trị & Vận Hành',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tài khoản ${user.roleName.isNotEmpty ? user.roleName : user.normalizedRoleId} có quyền chuyển sang bảng điều khiển nội bộ.',
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          LuxuryButton(
            key: const Key('profile_enter_admin_btn'),
            label: 'Vào Trang Quản Trị',
            icon: Icons.admin_panel_settings_rounded,
            variant: LuxuryButtonVariant.gold,
            fullWidth: true,
            onPressed: () => context.go(AppRoutes.admin),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.goldDark, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}
