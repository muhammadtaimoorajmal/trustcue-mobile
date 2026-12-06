import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_spacing.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/core/widgets/app_text_field.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/reset_password_controller.dart';

class ResetPasswordScreen extends GetView<ResetPasswordController> {
  const ResetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(trOr('ui_update_password_350c35', 'Update password')),
      ),
      body: AppPageBody(
        child: SingleChildScrollView(
          child: Obx(() {
            if (controller.isSuccess.value) {
              return _buildSuccessView(theme);
            }
            return _buildFormView(theme);
          }),
        ),
      ),
    );
  }

  Widget _buildSuccessView(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          trOr('ui_password_updated_1de6d0', 'Password updated'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Text(
            trOr(
              'ui_your_password_has_been_changed_successfu_f4ac67',
              'Your password has been changed successfully. You can now use your new credentials to sign in.',
            ),
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.pagePaddingLarge),
        AppButton.primary(
          label: trOr('ui_continue_to_sign_in_c02a5a', 'Continue to sign in'),
          onPressed: () => Get.offAllNamed(AppRoutes.authLogin),
        ),
      ],
    );
  }

  Widget _buildFormView(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          trOr('ui_choose_a_new_password_3f657f', 'Choose a new password'),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          trOr(
            'ui_enter_a_new_password_for_your_c7aff1',
            'Enter a new password for your account.',
          ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.pagePaddingLarge),
        Obx(() {
          final error = controller.errorMessage.value;
          if (error == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AppCard(
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: theme.colorScheme.error),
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
        Obx(
          () => AppTextField(
            label: trOr('ui_new_password_d850ee', 'New password'),
            hint: 'At least 6 characters',
            helperText: trOr(
              'ui_minimum_6_characters_925c18',
              'Minimum 6 characters',
            ),
            controller: controller.newPasswordController,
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
            label: trOr(
              'ui_confirm_new_password_f85039',
              'Confirm new password',
            ),
            controller: controller.confirmPasswordController,
            obscureText: !controller.isConfirmVisible.value,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => controller.updatePassword(),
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
            label: trOr('ui_save_new_password_2a76cb', 'Save new password'),
            isLoading: controller.isSubmitting.value,
            onPressed: controller.isSubmitting.value
                ? null
                : () => controller.updatePassword(),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => Get.offAllNamed(AppRoutes.home),
            child: Text(
              trOr(
                'ui_cancel_and_return_to_home_43e0d8',
                'Cancel and return to home',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
