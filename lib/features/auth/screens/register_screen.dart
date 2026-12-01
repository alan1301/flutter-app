import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:intl/intl.dart';

/// 3-step VIP member registration screen with CCCD verification and Base64 ID upload.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const List<String> _genderOptions = ['Nam', 'Nữ', 'Khác'];

  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _nationalityController = TextEditingController(text: 'Việt Nam');
  final _addressController = TextEditingController();

  final _cccdController = TextEditingController();
  final _cccdDateController = TextEditingController();
  final _cccdPlaceController = TextEditingController(
    text: 'Cục Cảnh sát QLHC về TTXH',
  );

  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _currentStep = 0;
  String _gender = 'Nam';
  String? _cccdFrontBase64;
  String? _cccdBackBase64;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required DateTime initialDate,
    required DateTime firstDate,
  }) async {
    final parsed = DateTime.tryParse(controller.text.trim());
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
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _goNextStep() {
    FocusScope.of(context).unfocus();
    ref.read(authProvider.notifier).clearError();

    if (_currentStep == 0) {
      if (!_step1Key.currentState!.validate()) return;
      setState(() => _currentStep = 1);
      return;
    }

    if (_currentStep == 1) {
      if (!_step2Key.currentState!.validate()) return;
      setState(() => _currentStep = 2);
    }
  }

  void _goPreviousStep() {
    FocusScope.of(context).unfocus();
    ref.read(authProvider.notifier).clearError();
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    if (!_step3Key.currentState!.validate()) return;

    final payload = RegisterPayload(
      fullName: _fullNameController.text,
      phone: _phoneController.text,
      email: _emailController.text,
      dob: _dobController.text,
      gender: _gender,
      nationality: _nationalityController.text,
      address: _addressController.text,
      cccd: _cccdController.text,
      cccdDate: _cccdDateController.text,
      cccdPlace: _cccdPlaceController.text,
      cccdFront: _cccdFrontBase64,
      cccdBack: _cccdBackBase64,
      password: _passwordController.text,
    );

    final user = await ref.read(authProvider.notifier).register(payload);
    if (!mounted || user == null) return;

    ToastHelper.success(
      context,
      'Hồ sơ thành viên VIP của ${user.displayName} đã sẵn sàng.',
      title: 'Đăng ký hoàn tất',
    );
    context.go(AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('ĐĂNG KÝ THÀNH VIÊN'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            ref.read(authProvider.notifier).clearError();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.login);
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RegisterStepBar(currentStep: _currentStep),
              if (authState.errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthErrorBanner(
                  message: authState.errorMessage!,
                  isRateLimited: authState.isRateLimited,
                  onDismiss: () => ref.read(authProvider.notifier).clearError(),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: switch (_currentStep) {
                    0 => _buildStep1Personal(authState.isLoading),
                    1 => _buildStep2Cccd(authState.isLoading),
                    _ => _buildStep3Password(authState.isLoading),
                  },
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (_currentStep > 0) ...[
                    Expanded(
                      child: LuxuryButton(
                        key: const Key('register_back_btn'),
                        label: 'Quay lại',
                        icon: Icons.arrow_back_rounded,
                        variant: LuxuryButtonVariant.outlineGold,
                        fullWidth: true,
                        onPressed:
                            authState.isLoading ? null : _goPreviousStep,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: LuxuryButton(
                      key: const Key('register_next_or_submit_btn'),
                      label: _currentStep < 2
                          ? 'Tiếp tục'
                          : (authState.isLoading
                              ? 'Đang đăng ký...'
                              : 'Hoàn Tất Đăng Ký'),
                      icon: _currentStep < 2
                          ? Icons.arrow_forward_rounded
                          : Icons.verified_user_rounded,
                      variant: LuxuryButtonVariant.gold,
                      isLoading: authState.isLoading,
                      fullWidth: true,
                      onPressed: authState.isLoading
                          ? null
                          : (_currentStep < 2
                              ? _goNextStep
                              : _submitRegistration),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Personal(bool isLoading) {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            icon: Icons.person_pin_rounded,
            title: 'Bước 1: Thông tin cá nhân',
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_fullname_field'),
            controller: _fullNameController,
            enabled: !isLoading,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [UpperCaseTextFormatter()],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Họ và tên (In hoa theo CCCD) *',
              hintText: 'NGUYỄN VĂN AN',
              prefixIcon: Icon(Icons.badge_outlined, color: AppColors.goldDark),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 2) {
                return 'Vui lòng nhập họ và tên đầy đủ.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_phone_field'),
            controller: _phoneController,
            enabled: !isLoading,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Số điện thoại *',
              hintText: '0901234567',
              prefixIcon: Icon(Icons.phone_outlined, color: AppColors.goldDark),
            ),
            validator: (value) {
              final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
              if (digits.length < 8) {
                return 'Số điện thoại phải có ít nhất 8 chữ số.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_email_field'),
            controller: _emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email liên hệ *',
              hintText: 'an.nguyen@email.com',
              prefixIcon: Icon(Icons.email_outlined, color: AppColors.goldDark),
            ),
            validator: (value) {
              if (value == null || !_emailRegex.hasMatch(value.trim())) {
                return 'Vui lòng nhập địa chỉ email hợp lệ.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final dobField = TextFormField(
                key: const Key('reg_dob_field'),
                controller: _dobController,
                readOnly: true,
                enabled: !isLoading,
                onTap: () => _pickDate(
                  _dobController,
                  initialDate: DateTime(1995, 1, 1),
                  firstDate: DateTime(1920, 1, 1),
                ),
                decoration: const InputDecoration(
                  labelText: 'Ngày sinh *',
                  hintText: 'YYYY-MM-DD',
                  prefixIcon: Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.goldDark,
                    size: 19,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Chọn ngày sinh.';
                  }
                  return null;
                },
              );
              final genderField = DropdownButtonFormField<String>(
                key: ValueKey('reg_gender_$_gender'),
                initialValue: _gender,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Giới tính *',
                ),
                items: _genderOptions
                    .map(
                      (option) => DropdownMenuItem<String>(
                        value: option,
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _gender = value);
                        }
                      },
              );

              if (constraints.maxWidth < 280) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    dobField,
                    const SizedBox(height: 14),
                    genderField,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: dobField),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: genderField),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_nationality_field'),
            controller: _nationalityController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Quốc tịch *',
              hintText: 'Việt Nam',
              prefixIcon: Icon(Icons.public_rounded, color: AppColors.goldDark),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập quốc tịch.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_address_field'),
            controller: _addressController,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Địa chỉ thường trú *',
              hintText: 'Quận 1, TP. Hồ Chí Minh',
              prefixIcon: Icon(
                Icons.location_on_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập địa chỉ thường trú.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Cccd(bool isLoading) {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            icon: Icons.credit_card_rounded,
            title: 'Bước 2: Định danh CCCD / Hộ chiếu',
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_cccd_field'),
            controller: _cccdController,
            enabled: !isLoading,
            maxLength: 15,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Số CCCD / Hộ chiếu *',
              hintText: '079095001234',
              counterText: '',
              prefixIcon: Icon(Icons.badge_rounded, color: AppColors.goldDark),
            ),
            validator: (value) {
              if (value == null || value.trim().length < 6) {
                return 'Vui lòng nhập số CCCD hoặc hộ chiếu hợp lệ.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_cccd_date_field'),
            controller: _cccdDateController,
            readOnly: true,
            enabled: !isLoading,
            onTap: () => _pickDate(
              _cccdDateController,
              initialDate: DateTime(2022, 1, 1),
              firstDate: DateTime(1970, 1, 1),
            ),
            decoration: const InputDecoration(
              labelText: 'Ngày cấp CCCD *',
              hintText: 'YYYY-MM-DD',
              prefixIcon: Icon(
                Icons.event_available_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng chọn ngày cấp CCCD.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_cccd_place_field'),
            controller: _cccdPlaceController,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Nơi cấp *',
              hintText: 'Cục Cảnh sát QLHC về TTXH',
              prefixIcon: Icon(
                Icons.account_balance_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập nơi cấp CCCD.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'Ảnh chụp CCCD 2 mặt (Camera hoặc Thư viện, nén < 1.5MB)',
            style: TextStyle(
              color: AppColors.navyDark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('reg_cccd_front_picker'),
                  label: 'CCCD Mặt Trước',
                  imageBase64: _cccdFrontBase64,
                  enabled: !isLoading,
                  onImageChanged: (val) =>
                      setState(() => _cccdFrontBase64 = val),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('reg_cccd_back_picker'),
                  label: 'CCCD Mặt Sau',
                  imageBase64: _cccdBackBase64,
                  enabled: !isLoading,
                  onImageChanged: (val) =>
                      setState(() => _cccdBackBase64 = val),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Password(bool isLoading) {
    final hasFront = _cccdFrontBase64 != null && _cccdFrontBase64!.isNotEmpty;
    final hasBack = _cccdBackBase64 != null && _cccdBackBase64!.isNotEmpty;

    return Form(
      key: _step3Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            icon: Icons.lock_rounded,
            title: 'Bước 3: Tạo mật khẩu bảo mật',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(AppColors.radiusMd),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tóm tắt hồ sơ đăng ký',
                  style: TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Họ tên',
                  value: _fullNameController.text.trim().toUpperCase(),
                ),
                _SummaryRow(
                  label: 'Email',
                  value: _emailController.text.trim(),
                ),
                _SummaryRow(
                  label: 'Số CCCD',
                  value: _cccdController.text.trim(),
                ),
                _SummaryRow(
                  label: 'Ảnh CCCD',
                  value: (hasFront && hasBack)
                      ? 'Đã tải đủ 2 mặt'
                      : (hasFront || hasBack)
                          ? 'Đã tải 1 mặt'
                          : 'Chưa đính kèm ảnh',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('reg_password_field'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Mật khẩu (>= 6 ký tự) *',
              hintText: 'Nhập mật khẩu tối thiểu 6 ký tự',
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 6) {
                return 'Mật khẩu phải có ít nhất 6 ký tự.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_confirm_password_field'),
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitRegistration(),
            decoration: InputDecoration(
              labelText: 'Xác nhận mật khẩu *',
              hintText: 'Nhập lại mật khẩu',
              prefixIcon: const Icon(
                Icons.verified_user_outlined,
                color: AppColors.goldDark,
              ),
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng xác nhận mật khẩu.';
              }
              if (value != _passwordController.text) {
                return 'Mật khẩu xác nhận không khớp.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}

class _RegisterStepBar extends StatelessWidget {
  const _RegisterStepBar({required this.currentStep});

  final int currentStep;

  static const _titles = [
    'Cá nhân',
    'CCCD',
    'Mật khẩu',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_titles.length, (index) {
        final isActive = index == currentStep;
        final isDone = index < currentStep;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < _titles.length - 1 ? 8 : 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.navyDark
                    : isDone
                        ? AppColors.goldPrimary.withValues(alpha: 0.16)
                        : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
                border: Border.all(
                  color: isActive || isDone
                      ? AppColors.goldPrimary
                      : AppColors.borderColor,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.goldPrimary
                          : isDone
                              ? AppColors.goldDark
                              : AppColors.backgroundLight,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: isDone
                        ? const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          )
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isActive
                                  ? AppColors.navyDark
                                  : AppColors.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _titles[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isActive
                            ? Colors.white
                            : AppColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value.isEmpty ? '---' : value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.navyDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
