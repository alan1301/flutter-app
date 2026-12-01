import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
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

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final user = await ref.read(authProvider.notifier).login(
          usernameOrEmail: _usernameController.text,
          password: _passwordController.text,
        );
    if (!mounted || user == null) return;

    ToastHelper.success(
      context,
      user.hasAdminAccess
          ? 'Chào mừng ${user.displayName} vào hệ thống quản trị.'
          : 'Chào mừng quý khách ${user.displayName} đến với Grand Hotel.',
      title: user.hasAdminAccess
          ? 'Đăng nhập Quản Trị thành công'
          : 'Đăng nhập thành công',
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Đăng Nhập Hệ Thống',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: AppColors.navyDark),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sử dụng Tên đăng nhập, Email, Số điện thoại hoặc Số CCCD của bạn.',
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
                          textInputAction: TextInputAction.next,
                          enabled: !authState.isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Username / Email / SĐT / CCCD',
                            hintText: 'Nhập tên đăng nhập, email, SĐT hoặc CCCD',
                            prefixIcon: Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.goldDark,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập tên đăng nhập, email, SĐT hoặc CCCD.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('login_password_field'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          enabled: !authState.isLoading,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Mật khẩu',
                            hintText: 'Nhập mật khẩu',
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
                                  ? 'Hiện mật khẩu'
                                  : 'Ẩn mật khẩu',
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng nhập mật khẩu.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 22),
                        LuxuryButton(
                          key: const Key('login_submit_btn'),
                          label: authState.isLoading
                              ? 'Đang xác thực...'
                              : 'Đăng Nhập',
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
                            const Text(
                              'Chưa có tài khoản?',
                              style: TextStyle(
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
                              child: const Text(
                                'Đăng ký ngay',
                                style: TextStyle(
                                  color: AppColors.goldDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'hoặc',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        LuxuryButton(
                          key: const Key('login_guest_browse_btn'),
                          label: 'Xem phòng với tư cách Khách',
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
      padding: EdgeInsets.fromLTRB(24, topPadding + 28, 24, 30),
      decoration: BoxDecoration(
        color: AppColors.navyDark,
        border: Border(
          bottom: BorderSide(
            color: AppColors.goldPrimary.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.navyCard,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.goldPrimary.withValues(alpha: 0.55),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.goldGlow,
                  blurRadius: 24,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const FaIcon(
              FontAwesomeIcons.crown,
              color: AppColors.goldPrimary,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'GRAND HOTEL & RESORTS',
            textAlign: TextAlign.center,
            style: AppTheme.goldTitleStyle(
              fontSize: 21,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '5-STAR LUXURY HOSPITALITY',
            style: TextStyle(
              color: AppColors.goldLight,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 3.0,
            ),
          ),
        ],
      ),
    );
  }
}
