import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/phone_input_field.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/features/auth/widgets/profile_summary_cards.dart';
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

  String _phoneCountryCode = FormValidators.defaultPhoneCountryCode;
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
    final splitPhone = FormValidators.splitPhoneNumber(user.phone);
    _phoneCountryCode = splitPhone.countryCode;
    _phoneController.text = splitPhone.localNumber;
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
      phone: FormValidators.composePhoneNumber(
        _phoneCountryCode,
        _phoneController.text,
      ),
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
      context.tr(
        'Thông tin cá nhân và ảnh CCCD đã được lưu trữ thành công.',
        'Your personal details and ID photos have been saved.',
      ),
      title: context.tr('Cập nhật hồ sơ thành công', 'Profile updated'),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(context.tr('Xác nhận đăng xuất', 'Confirm sign out')),
          content: Text(
            context.tr(
              'Quý khách có chắc chắn muốn đăng xuất khỏi tài khoản Grand Hotel?',
              'Are you sure you want to sign out of your Grand Hotel account?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('Hủy', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              child: Text(context.tr('Đăng xuất', 'Sign out')),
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
      context.tr(
        'Quý khách đã đăng xuất an toàn khỏi hệ thống.',
        'You have safely signed out.',
      ),
      title: context.tr('Đã đăng xuất', 'Signed out'),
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
        appBar: AppBar(title: Text(context.tr('HỒ SƠ CÁ NHÂN', 'PROFILE'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: LuxuryButton(
              label: context.tr('Đăng nhập ngay', 'Sign in now'),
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
        title: Text(context.tr('HỒ SƠ & ĐỊNH DANH', 'PROFILE & IDENTITY')),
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
                ProfileUserSummaryCard(
                  user: user,
                  hasVerifiedCccd: hasVerifiedCccd,
                  hasNumberOnly: hasNumberOnly,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.language_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr('Ngôn ngữ hiển thị', 'Display Language'),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: AppColors.navyDark,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageSwitcher(dense: true),
                      ],
                    ),
                  ),
                ),
                if (!user.hasAdminAccess) ...[
                  const SizedBox(height: 16),
                  ProfileLoyaltySummaryCard(user: user),
                ],
                if (user.hasAdminAccess) ...[
                  const SizedBox(height: 16),
                  ProfileAdminAccessCard(
                    user: user,
                    onEnterAdmin: () => context.go(AppRoutes.admin),
                  ),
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
                        ProfileSectionHeader(
                          icon: Icons.person_outline_rounded,
                          title: context.tr(
                            '1. Thông tin liên hệ',
                            '1. Contact Information',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('profile_fullname_field'),
                          controller: _fullNameController,
                          enabled: !authState.isLoading,
                          maxLength: 100,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [UpperCaseTextFormatter()],
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: context.tr('Họ và tên *', 'Full name *'),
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
                            labelVi: 'họ và tên',
                            labelEn: 'full name',
                            isEn: context.isEn,
                          ),
                        ),
                        const SizedBox(height: 14),
                        PhoneInputField(
                          fieldKey: const Key('profile_phone_field'),
                          controller: _phoneController,
                          countryCode: _phoneCountryCode,
                          onCountryCodeChanged: (code) =>
                              setState(() => _phoneCountryCode = code),
                          enabled: !authState.isLoading,
                          required: true,
                          labelText:
                              context.tr('Số điện thoại *', 'Phone number *'),
                          hintText: '0987612345',
                          iconColor: AppColors.goldDark,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_email_field'),
                          controller: _emailController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText:
                                context.tr('Email / Tài khoản', 'Email / Account'),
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
                                decoration: InputDecoration(
                                  labelText:
                                      context.tr('Ngày sinh', 'Date of birth'),
                                  hintText: 'dd/MM/yyyy',
                                  prefixIcon: const Icon(
                                    Icons.calendar_today_outlined,
                                    color: AppColors.goldDark,
                                    size: 19,
                                  ),
                                ),
                                validator: (value) => FormValidators.validateDob(
                                  value,
                                  required: false,
                                  minAge: 14,
                                  maxAge: 120,
                                  isEn: context.isEn,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('profile_gender_$_gender'),
                                initialValue: _gender,
                                decoration: InputDecoration(
                                  labelText: context.tr('Giới tính', 'Gender'),
                                ),
                                items: _genderOptions
                                    .map(
                                      (option) => DropdownMenuItem<String>(
                                        value: option,
                                        child: Text(
                                          DomainL10n.gender(
                                            option,
                                            isEn: context.isEn,
                                          ),
                                        ),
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
                          maxLength: 80,
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: context.tr('Quốc tịch', 'Nationality'),
                            prefixIcon: const Icon(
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
                          maxLength: 255,
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: context.tr(
                              'Địa chỉ thường trú',
                              'Permanent address',
                            ),
                            prefixIcon: const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ProfileSectionHeader(
                          icon: Icons.credit_card_rounded,
                          title: context.tr(
                            '2. Định danh CCCD & Ảnh chụp',
                            '2. National ID / Passport & Photos',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('profile_cccd_field'),
                          controller: _cccdController,
                          enabled: !authState.isLoading,
                          maxLength: 12,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                          decoration: InputDecoration(
                            labelText: context.tr(
                              'Số CCCD (9 hoặc 12 số)',
                              'ID Number (9 or 12 digits)',
                            ),
                            counterText: '',
                            prefixIcon: const Icon(
                              Icons.badge_rounded,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) => FormValidators.validateCccd(
                            value,
                            required: false,
                            isEn: context.isEn,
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
                          decoration: InputDecoration(
                            labelText: context.tr('Ngày cấp CCCD', 'Issue date'),
                            hintText: 'dd/MM/yyyy',
                            prefixIcon: const Icon(
                              Icons.event_available_outlined,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) => FormValidators.validateCccdDate(
                            value,
                            required: false,
                            dobText: _dobController.text,
                            isEn: context.isEn,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('profile_cccd_place_field'),
                          controller: _cccdPlaceController,
                          enabled: !authState.isLoading,
                          maxLength: 150,
                          decoration: InputDecoration(
                            counterText: '',
                            labelText:
                                context.tr('Nơi cấp CCCD', 'Issuing authority'),
                            prefixIcon: const Icon(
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
                                label: context.tr(
                                  'Đổi CCCD Mặt Trước',
                                  'Update ID Front',
                                ),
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
                                label: context.tr(
                                  'Đổi CCCD Mặt Sau',
                                  'Update ID Back',
                                ),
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
                              ? context.tr('Đang lưu hồ sơ...', 'Saving...')
                              : context.tr(
                                  'Lưu Thay Đổi Hồ Sơ',
                                  'Save Profile Changes',
                                ),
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
                  label: context.tr('Đăng Xuất', 'Sign Out'),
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
}
