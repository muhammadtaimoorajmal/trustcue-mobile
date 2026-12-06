import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_spacing.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/core/widgets/app_text_field.dart';
import 'package:trustcue_mobile/core/widgets/illustrations/app_illustrations.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/register_controller.dart';

class RegisterScreen extends GetView<RegisterController> {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(trOr('ui_create_account_aaf374', 'Create account')),
      ),
      body: AppPageBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/branding/logo.png',
                    width: 28,
                    height: 28,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      trOr('ui_join_trustcue_cb7714', 'Join TrustCue'),
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                trOr(
                  'ui_create_an_account_to_manage_your_5bf30a',
                  'Create an account to manage your session and prepare for future features.',
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      trOr(
                        'ui_account_is_optional_local_scam_analysis_cfe320',
                        'Account is optional. Local scam analysis works completely on your device without signing in.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.pagePaddingMedium),
              Obx(() {
                final error = controller.errorMessage.value;
                if (error == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            error,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              AppTextField(
                label: trOr('ui_email_address_c94d31', 'Email address'),
                hint: 'name@example.com',
                controller: controller.emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.pagePaddingMedium),
              Obx(
                () => AppTextField(
                  label: trOr('ui_password_8be3c9', 'Password'),
                  hint: 'At least 6 characters',
                  helperText: trOr(
                    'ui_minimum_6_characters_925c18',
                    'Minimum 6 characters',
                  ),
                  controller: controller.passwordController,
                  obscureText: !controller.isPasswordVisible.value,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  suffixIcon: IconButton(
                    icon: Icon(
                      controller.isPasswordVisible.value
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    tooltip: controller.isPasswordVisible.value
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: controller.togglePasswordVisibility,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.pagePaddingMedium),
              Obx(
                () => AppTextField(
                  label: trOr('ui_confirm_password_4a7c56', 'Confirm password'),
                  controller: controller.confirmPasswordController,
                  obscureText: !controller.isConfirmVisible.value,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => controller.signUp(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      controller.isConfirmVisible.value
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    tooltip: controller.isConfirmVisible.value
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: controller.toggleConfirmVisibility,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.pagePaddingLarge),
              Obx(
                () => AppButton.primary(
                  label: trOr('ui_create_account_aaf374', 'Create account'),
                  isLoading: controller.isSubmitting.value,
                  onPressed: controller.isSubmitting.value
                      ? null
                      : () => controller.signUp(),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    trOr(
                      'ui_already_have_an_account_855903',
                      'Already have an account?',
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  TextButton(
                    onPressed: () => Get.offNamed(AppRoutes.authLogin),
                    child: Text(trOr('ui_sign_in_ada2e9', 'Sign in')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.home),
                  child: Text(
                    trOr('ui_continue_as_guest_4baa1b', 'Continue as guest'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: LocalCloudBoundaryIllustration(width: 180, height: 90),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
