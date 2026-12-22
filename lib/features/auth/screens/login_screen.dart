import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';

/// 5-star luxury login screen supporting Username, Email, Phone, and CCCD sign-in.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submittedOnce = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submittedOnce = true);
    if (!_formKey.currentState!.validate()) return;

    final user = await ref.read(authProvider.notifier).login(
          usernameOrEmail: _usernameController.text,
          password: _passwordController.text,
        );
    if (!mounted || user == null) return;

    ToastHelper.success(
      context,
      user.hasAdminAccess
          ? context.tr(
              'Chào mừng ${user.displayName} vào hệ thống quản trị.',
              'Welcome to the admin console, ${user.displayName}.',
            )
          : (user.isReturningLogin
              ? context.tr(
                  'Chào mừng trở lại, ${user.displayName}. Rất vui được đón tiếp quý khách tại Grand Hotel.',
                  'Welcome back, ${user.displayName}. We are delighted to host you at Grand Hotel.',
                )
              : context.tr(
                  'Xin chào, ${user.displayName}. Chào mừng quý khách đến với Grand Hotel.',
                  'Hello, ${user.displayName}. Welcome to Grand Hotel.',
                )),
      title: user.hasAdminAccess
          ? context.tr(
              'Đăng nhập Quản Trị thành công',
              'Admin sign-in successful',
            )
          : context.tr('Đăng nhập thành công', 'Sign-in successful'),
    );
    context.go(user.hasAdminAccess ? AppRoutes.admin : AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildLuxuryHeader(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _submittedOnce
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.tr('Đăng Nhập Hệ Thống', 'Sign In'),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: AppColors.navyDark),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(
                            'Sử dụng tên đăng nhập, email, số điện thoại hoặc số CCCD để đăng nhập.',
                            'Use your username, email, phone number, or ID number to sign in.',
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (authState.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          AuthErrorBanner(
                            message: authState.errorMessage!,
                            isRateLimited: authState.isRateLimited,
                            onDismiss: () =>
                                ref.read(authProvider.notifier).clearError(),
                          ),
                        ],
                        const SizedBox(height: 20),
                        TextFormField(
                          key: const Key('login_username_field'),
                          controller: _usernameController,
                          maxLength: 150,
                          textInputAction: TextInputAction.next,
                          enabled: !authState.isLoading,
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: context.tr(
                              'Tên đăng nhập, email, SĐT hoặc CCCD',
                              'Username, email, phone, or ID',
                            ),
                            hintText: context.tr(
                              'Nhập tên đăng nhập, email, SĐT hoặc CCCD',
                              'Enter username, email, phone, or ID',
                            ),
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return context.tr(
                                'Vui lòng nhập tên đăng nhập, email, SĐT hoặc CCCD.',
                                'Please enter your username, email, phone, or ID.',
                              );
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('login_password_field'),
                          controller: _passwordController,
                          maxLength: 128,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          enabled: !authState.isLoading,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: context.tr('Mật khẩu', 'Password'),
                            hintText: context.tr('Nhập mật khẩu', 'Enter password'),
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.goldDark,
                            ),
                            suffixIcon: IconButton(
                              key: const Key('login_toggle_password_btn'),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                              tooltip: _obscurePassword
                                  ? context.tr('Hiện mật khẩu', 'Show password')
                                  : context.tr('Ẩn mật khẩu', 'Hide password'),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return context.tr(
                                'Vui lòng nhập mật khẩu.',
                                'Please enter your password.',
                              );
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 22),
                        LuxuryButton(
                          key: const Key('login_submit_btn'),
                          label: authState.isLoading
                              ? context.tr('Đang xác thực...', 'Signing in...')
                              : context.tr('Đăng Nhập', 'Sign In'),
                          icon: Icons.login_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isLoading: authState.isLoading,
                          fullWidth: true,
                          onPressed: authState.isLoading ? null : _submit,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              context.tr(
                                'Chưa có tài khoản?',
                                "Don't have an account?",
                              ),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13.5,
                              ),
                            ),
                            TextButton(
                              key: const Key('login_go_register_btn'),
                              onPressed: authState.isLoading
                                  ? null
                                  : () {
                                      ref
                                          .read(authProvider.notifier)
                                          .clearError();
                                      context.push(AppRoutes.register);
                                    },
                              child: Text(
                                context.tr('Đăng ký ngay', 'Sign up now'),
                                style: const TextStyle(
                                  color: AppColors.goldDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  context.tr('hoặc', 'or'),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        LuxuryButton(
                          key: const Key('login_guest_browse_btn'),
                          label: context.tr(
                            'Xem phòng với tư cách Khách',
                            'Browse rooms as Guest',
                          ),
                          icon: Icons.explore_outlined,
                          variant: LuxuryButtonVariant.outlineGold,
                          fullWidth: true,
                          onPressed: authState.isLoading
                              ? null
                              : () {
                                  ref.read(authProvider.notifier).clearError();
                                  context.go(AppRoutes.explore);
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLuxuryHeader(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, topPadding + 14, 24, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.hairline,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerRight,
            child: LanguageSwitcher(dense: true),
          ),
          const SizedBox(height: 6),
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryBorder,
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: const BrandLogo(width: 42, height: 34),
          ),
          const SizedBox(height: 16),
          Text(
            'GRAND HOTEL & RESORTS',
            textAlign: TextAlign.center,
            style: AppTheme.goldTitleStyle(
              fontSize: 20,
              color: AppColors.onSurface,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '5-STAR ARCHITECTURAL HOSPITALITY',
            style: AppTheme.monoStyle(
              fontSize: 10.5,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}
