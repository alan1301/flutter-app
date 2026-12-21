import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/features/auth/widgets/register_step_bar.dart';

/// Registration Step 1: Personal information fields.
class RegisterStep1PersonalForm extends StatelessWidget {
  const RegisterStep1PersonalForm({
    required this.formKey,
    required this.isLoading,
    required this.fullNameController,
    required this.phoneController,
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
          const RegisterSectionTitle(
            icon: Icons.person_pin_rounded,
            title: 'Bước 1: Thông tin cá nhân',
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_fullname_field'),
            controller: fullNameController,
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
            controller: phoneController,
            enabled: !isLoading,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Số điện thoại *',
              hintText: '0901234567',
              prefixIcon: Icon(Icons.phone_outlined, color: AppColors.goldDark),
            ),
            validator: (value) =>
                FormValidators.validateVnPhone(value, required: true),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_email_field'),
            controller: emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email liên hệ *',
              hintText: 'an.nguyen@email.com',
              prefixIcon: Icon(Icons.email_outlined, color: AppColors.goldDark),
            ),
            validator: (value) =>
                FormValidators.validateEmail(value, required: true),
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
                decoration: const InputDecoration(
                  labelText: 'Ngày sinh *',
                  hintText: 'dd/MM/yyyy',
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
                key: ValueKey('reg_gender_$gender'),
                initialValue: gender,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Giới tính *',
                ),
                items: genderOptions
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
            controller: addressController,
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
}

/// Registration Step 2: CCCD / passport metadata and front/back photo uploads.
class RegisterStep2CccdForm extends StatelessWidget {
  const RegisterStep2CccdForm({
    required this.formKey,
    required this.isLoading,
    required this.cccdController,
    required this.cccdDateController,
    required this.cccdPlaceController,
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
          const RegisterSectionTitle(
            icon: Icons.credit_card_rounded,
            title: 'Bước 2: Định danh CCCD / Hộ chiếu',
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('reg_cccd_field'),
            controller: cccdController,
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
            validator: (value) =>
                FormValidators.validateCccd(value, required: true),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('reg_cccd_date_field'),
            controller: cccdDateController,
            readOnly: true,
            enabled: !isLoading,
            onTap: onPickCccdDate,
            decoration: const InputDecoration(
              labelText: 'Ngày cấp CCCD *',
              hintText: 'dd/MM/yyyy',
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
            controller: cccdPlaceController,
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
                  imageBase64: cccdFrontBase64,
                  enabled: !isLoading,
                  onImageChanged: onCccdFrontChanged,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CccdUploadPicker(
                  key: const Key('reg_cccd_back_picker'),
                  label: 'CCCD Mặt Sau',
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
          const RegisterSectionTitle(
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
                RegisterSummaryRow(
                  label: 'Họ tên',
                  value: fullName.trim().toUpperCase(),
                ),
                RegisterSummaryRow(
                  label: 'Email',
                  value: email.trim(),
                ),
                RegisterSummaryRow(
                  label: 'Số CCCD',
                  value: cccd.trim(),
                ),
                RegisterSummaryRow(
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
            controller: passwordController,
            obscureText: obscurePassword,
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
                onPressed: onTogglePassword,
                icon: Icon(
                  obscurePassword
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
            controller: confirmPasswordController,
            obscureText: obscureConfirmPassword,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmit(),
            decoration: InputDecoration(
              labelText: 'Xác nhận mật khẩu *',
              hintText: 'Nhập lại mật khẩu',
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
                return 'Vui lòng xác nhận mật khẩu.';
              }
              if (value != passwordController.text) {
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
