import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/features/auth/widgets/auth_form_helpers.dart';
import 'package:hotel_mobile_app/features/auth/widgets/register_step_bar.dart';
import 'package:hotel_mobile_app/features/auth/widgets/register_step_widgets.dart';

/// 3-step VIP member registration screen with CCCD verification and Base64 ID upload.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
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
  String _phoneCountryCode = FormValidators.defaultPhoneCountryCode;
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
                  primary: AppColors.primary,
                  onPrimary: Colors.white,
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
      phone: FormValidators.composePhoneNumber(
        _phoneCountryCode,
        _phoneController.text,
      ),
      email: _emailController.text,
      dob: DateFormatter.toIsoDate(_dobController.text),
      gender: _gender,
      nationality: _nationalityController.text,
      address: _addressController.text,
      cccd: _cccdController.text,
      cccdDate: DateFormatter.toIsoDate(_cccdDateController.text),
      cccdPlace: _cccdPlaceController.text,
      cccdFront: _cccdFrontBase64,
      cccdBack: _cccdBackBase64,
      password: _passwordController.text,
    );

    final user = await ref.read(authProvider.notifier).register(payload);
    if (!mounted || user == null) return;

    ToastHelper.success(
      context,
      context.tr(
        'Hồ sơ thành viên VIP của ${user.displayName} đã sẵn sàng.',
        'The VIP member profile for ${user.displayName} is ready.',
      ),
      title: context.tr('Đăng ký hoàn tất', 'Registration complete'),
    );
    context.go(AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(context.tr('ĐĂNG KÝ THÀNH VIÊN', 'MEMBER REGISTRATION')),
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
              RegisterStepBar(currentStep: _currentStep),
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
                    0 => RegisterStep1PersonalForm(
                        formKey: _step1Key,
                        isLoading: authState.isLoading,
                        fullNameController: _fullNameController,
                        phoneController: _phoneController,
                        phoneCountryCode: _phoneCountryCode,
                        onPhoneCountryCodeChanged: (code) =>
                            setState(() => _phoneCountryCode = code),
                        emailController: _emailController,
                        dobController: _dobController,
                        nationalityController: _nationalityController,
                        addressController: _addressController,
                        gender: _gender,
                        genderOptions: _genderOptions,
                        onPickDob: () => _pickDate(
                          _dobController,
                          initialDate: DateTime(1995, 1, 1),
                          firstDate: DateTime(1920, 1, 1),
                        ),
                        onGenderChanged: (value) =>
                            setState(() => _gender = value),
                      ),
                    1 => RegisterStep2CccdForm(
                        formKey: _step2Key,
                        isLoading: authState.isLoading,
                        cccdController: _cccdController,
                        cccdDateController: _cccdDateController,
                        cccdPlaceController: _cccdPlaceController,
                        dobText: _dobController.text,
                        cccdFrontBase64: _cccdFrontBase64,
                        cccdBackBase64: _cccdBackBase64,
                        onPickCccdDate: () => _pickDate(
                          _cccdDateController,
                          initialDate: DateTime(2022, 1, 1),
                          firstDate: DateTime(1970, 1, 1),
                        ),
                        onCccdFrontChanged: (val) =>
                            setState(() => _cccdFrontBase64 = val),
                        onCccdBackChanged: (val) =>
                            setState(() => _cccdBackBase64 = val),
                      ),
                    _ => RegisterStep3PasswordForm(
                        formKey: _step3Key,
                        isLoading: authState.isLoading,
                        fullName: _fullNameController.text,
                        email: _emailController.text,
                        cccd: _cccdController.text,
                        cccdFrontBase64: _cccdFrontBase64,
                        cccdBackBase64: _cccdBackBase64,
                        passwordController: _passwordController,
                        confirmPasswordController: _confirmPasswordController,
                        obscurePassword: _obscurePassword,
                        obscureConfirmPassword: _obscureConfirmPassword,
                        onTogglePassword: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        onToggleConfirmPassword: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                        onSubmit: _submitRegistration,
                      ),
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
                        label: context.tr('Quay lại', 'Back'),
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
                          ? context.tr('Tiếp tục', 'Continue')
                          : (authState.isLoading
                              ? context.tr('Đang đăng ký...', 'Registering...')
                              : context.tr(
                                  'Hoàn Tất Đăng Ký',
                                  'Complete Registration',
                                )),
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
}
