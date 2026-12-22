import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/phone_input_field.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/features/auth/widgets/register_step_bar.dart';

/// Registration Step 1: Personal information fields.
class RegisterStep1PersonalForm extends StatelessWidget {
  const RegisterStep1PersonalForm({
    required this.formKey,
    required this.isLoading,
    required this.fullNameController,
    required this.phoneController,
    required this.phoneCountryCode,
    required this.onPhoneCountryCodeChanged,
    required this.emailController,
    required this.dobController,
    required this.nationalityController,
    required this.addressController,
    required this.gender,
    required this.genderOptions,
    required this.onPickDob,
    required this.onGenderChanged,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final TextEditingController fullNameController;
  final TextEditingController phoneController;
  final String phoneCountryCode;
  final ValueChanged<String> onPhoneCountryCodeChanged;
  final TextEditingController emailController;
  final TextEditingController dobController;
  final TextEditingController nationalityController;
  final TextEditingController addressController;
  final String gender;
  final List<String> genderOptions;
  final VoidCallback onPickDob;
  final ValueChanged<String> onGenderChanged;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RegisterSectionTitle(
            icon: Icons.person_pin_rounded,
            title: context.tr(
              'Bước 1: Thông tin cá nhân',
              'Step 1: Personal Information',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_fullname_field'),
            controller: fullNameController,
            enabled: !isLoading,
            maxLength: 100,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [UpperCaseTextFormatter()],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr(
                'Họ và tên (In hoa theo CCCD) *',
                'Full name (as on ID) *',
              ),
              hintText: context.tr('NGUYỄN VĂN AN', 'JOHN DOE'),
              prefixIcon:
                  const Icon(Icons.badge_outlined, color: AppColors.goldDark),
            ),
            validator: (value) => FormValidators.validateHumanName(
              value,
              required: true,
              min: 2,
              max: 100,
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 14),
          PhoneInputField(
            fieldKey: const Key('reg_phone_field'),
            controller: phoneController,
            countryCode: phoneCountryCode,
            onCountryCodeChanged: onPhoneCountryCodeChanged,
            enabled: !isLoading,
            required: true,
            textInputAction: TextInputAction.next,
            labelText: context.tr('Số điện thoại *', 'Phone number *'),
            hintText: '0987612345',
            iconColor: AppColors.goldDark,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_email_field'),
            controller: emailController,
            enabled: !isLoading,
            maxLength: 150,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr('Email liên hệ *', 'Contact email *'),
              hintText: 'an.nguyen@email.com',
              prefixIcon:
                  const Icon(Icons.email_outlined, color: AppColors.goldDark),
            ),
            validator: (value) => FormValidators.validateEmail(
              value,
              required: true,
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final dobField = TextFormField(
                key: const Key('reg_dob_field'),
                controller: dobController,
                readOnly: true,
                enabled: !isLoading,
                onTap: onPickDob,
                decoration: InputDecoration(
                  labelText: context.tr('Ngày sinh *', 'Date of birth *'),
                  hintText: 'dd/MM/yyyy',
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.goldDark,
                    size: 19,
                  ),
                ),
                validator: (value) => FormValidators.validateDob(
                  value,
                  required: true,
                  minAge: 14,
                  maxAge: 120,
                  isEn: context.isEn,
                ),
              );
              final genderField = DropdownButtonFormField<String>(
                key: ValueKey('reg_gender_$gender'),
                initialValue: gender,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('Giới tính *', 'Gender *'),
                ),
                items: genderOptions
                    .map(
                      (option) => DropdownMenuItem<String>(
                        value: option,
                        child: Text(
                          DomainL10n.gender(option, isEn: context.isEn),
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
                          onGenderChanged(value);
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
            controller: nationalityController,
            enabled: !isLoading,
            maxLength: 80,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr('Quốc tịch *', 'Nationality *'),
              hintText: context.tr('Việt Nam', 'Vietnam'),
              prefixIcon:
                  const Icon(Icons.public_rounded, color: AppColors.goldDark),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return context.tr(
                  'Vui lòng nhập quốc tịch.',
                  'Please enter your nationality.',
                );
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_address_field'),
            controller: addressController,
            enabled: !isLoading,
            maxLength: 255,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              counterText: '',
              labelText:
                  context.tr('Địa chỉ thường trú *', 'Permanent address *'),
              hintText: context.tr(
                'Quận 1, TP. Hồ Chí Minh',
                'District 1, Ho Chi Minh City',
              ),
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return context.tr(
                  'Vui lòng nhập địa chỉ thường trú.',
                  'Please enter your permanent address.',
                );
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}

/// Registration Step 2: CCCD / passport metadata and front/back photo uploads.
class RegisterStep2CccdForm extends StatelessWidget {
  const RegisterStep2CccdForm({
    required this.formKey,
    required this.isLoading,
    required this.cccdController,
    required this.cccdDateController,
    required this.cccdPlaceController,
    this.dobText = '',
    required this.cccdFrontBase64,
    required this.cccdBackBase64,
    required this.onPickCccdDate,
    required this.onCccdFrontChanged,
    required this.onCccdBackChanged,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final TextEditingController cccdController;
  final TextEditingController cccdDateController;
  final TextEditingController cccdPlaceController;
  final String dobText;
  final String? cccdFrontBase64;
  final String? cccdBackBase64;
  final VoidCallback onPickCccdDate;
  final ValueChanged<String?> onCccdFrontChanged;
  final ValueChanged<String?> onCccdBackChanged;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RegisterSectionTitle(
            icon: Icons.credit_card_rounded,
            title: context.tr(
              'Bước 2: Định danh CCCD / Hộ chiếu',
              'Step 2: National ID / Passport',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_cccd_field'),
            controller: cccdController,
            enabled: !isLoading,
            maxLength: 12,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: context.tr(
                'Số CCCD / CMND *',
                'National ID (9 or 12 digits) *',
              ),
              hintText: '079095001234',
              counterText: '',
              prefixIcon:
                  const Icon(Icons.badge_rounded, color: AppColors.goldDark),
            ),
            validator: (value) => FormValidators.validateCccd(
              value,
              required: true,
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_cccd_date_field'),
            controller: cccdDateController,
            readOnly: true,
            enabled: !isLoading,
            onTap: onPickCccdDate,
            decoration: InputDecoration(
              labelText: context.tr('Ngày cấp CCCD *', 'Issue date *'),
              hintText: 'dd/MM/yyyy',
              prefixIcon: const Icon(
                Icons.event_available_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) => FormValidators.validateCccdDate(
              value,
              required: true,
              dobText: dobText,
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_cccd_place_field'),
            controller: cccdPlaceController,
            enabled: !isLoading,
            maxLength: 150,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr('Nơi cấp *', 'Issuing authority *'),
              hintText: 'Cục Cảnh sát QLHC về TTXH',
              prefixIcon: const Icon(
                Icons.account_balance_outlined,
                color: AppColors.goldDark,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return context.tr(
                  'Vui lòng nhập nơi cấp CCCD.',
                  'Please enter the issuing authority.',
                );
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          Text(
            context.tr(
              'Ảnh chụp CCCD 2 mặt (Camera hoặc Thư viện, nén < 1.5MB)',
              'ID photos - front & back (Camera or Gallery, compressed < 1.5MB)',
            ),
            style: const TextStyle(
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
                  label: context.tr('CCCD Mặt Trước', 'ID Front'),
                  imageBase64: cccdFrontBase64,
                  enabled: !isLoading,
                  onImageChanged: onCccdFrontChanged,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('reg_cccd_back_picker'),
                  label: context.tr('CCCD Mặt Sau', 'ID Back'),
                  imageBase64: cccdBackBase64,
                  enabled: !isLoading,
                  onImageChanged: onCccdBackChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Registration Step 3: Summary review and password creation fields.
class RegisterStep3PasswordForm extends StatelessWidget {
  const RegisterStep3PasswordForm({
    required this.formKey,
    required this.isLoading,
    required this.fullName,
    required this.email,
    required this.cccd,
    required this.cccdFrontBase64,
    required this.cccdBackBase64,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePassword,
    required this.onToggleConfirmPassword,
    required this.onSubmit,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final String fullName;
  final String email;
  final String cccd;
  final String? cccdFrontBase64;
  final String? cccdBackBase64;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirmPassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final hasFront = cccdFrontBase64 != null && cccdFrontBase64!.isNotEmpty;
    final hasBack = cccdBackBase64 != null && cccdBackBase64!.isNotEmpty;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RegisterSectionTitle(
            icon: Icons.lock_rounded,
            title: context.tr(
              'Bước 3: Tạo mật khẩu bảo mật',
              'Step 3: Create Password',
            ),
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
                Text(
                  context.tr(
                    'Tóm tắt hồ sơ đăng ký',
                    'Registration Summary',
                  ),
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                RegisterSummaryRow(
                  label: context.tr('Họ tên', 'Full name'),
                  value: fullName.trim().toUpperCase(),
                ),
                RegisterSummaryRow(
                  label: 'Email',
                  value: email.trim(),
                ),
                RegisterSummaryRow(
                  label: context.tr('Số CCCD', 'ID Number'),
                  value: cccd.trim(),
                ),
                RegisterSummaryRow(
                  label: context.tr('Ảnh CCCD', 'ID Photos'),
                  value: (hasFront && hasBack)
                      ? context.tr('Đã tải đủ 2 mặt', 'Both sides uploaded')
                      : (hasFront || hasBack)
                          ? context.tr('Đã tải 1 mặt', '1 side uploaded')
                          : context.tr('Chưa đính kèm ảnh', 'No photos yet'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('reg_password_field'),
            controller: passwordController,
            maxLength: 100,
            obscureText: obscurePassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr(
                'Mật khẩu (>= 8 ký tự) *',
                'Password (>= 8 characters) *',
              ),
              hintText: context.tr(
                'Nhập mật khẩu tối thiểu 8 ký tự',
                'Enter at least 8 characters',
              ),
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: IconButton(
                onPressed: onTogglePassword,
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => FormValidators.validatePassword(
              value,
              required: true,
              min: 8,
              max: 100,
              isEn: context.isEn,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_confirm_password_field'),
            controller: confirmPasswordController,
            maxLength: 100,
            obscureText: obscureConfirmPassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmit(),
            decoration: InputDecoration(
              counterText: '',
              labelText:
                  context.tr('Xác nhận mật khẩu *', 'Confirm password *'),
              hintText:
                  context.tr('Nhập lại mật khẩu', 'Re-enter your password'),
              prefixIcon: const Icon(
                Icons.verified_user_outlined,
                color: AppColors.goldDark,
              ),
              suffixIcon: IconButton(
                onPressed: onToggleConfirmPassword,
                icon: Icon(
                  obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return context.tr(
                  'Vui lòng xác nhận mật khẩu.',
                  'Please confirm your password.',
                );
              }
              if (value != passwordController.text) {
                return context.tr(
                  'Mật khẩu xác nhận không khớp.',
                  'Passwords do not match.',
                );
              }
              return null;
            },
          ),
        ],
      ),
    );
  }
}
