import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_spacing.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/features/auth/data/services/avatar_image_service.dart';
import 'package:trustcue_mobile/features/auth/domain/models/auth_state.dart';
import 'package:trustcue_mobile/features/auth/domain/models/user_profile.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:trustcue_mobile/features/localization/presentation/widgets/language_selector_dialog.dart';

/// Picks raw avatar image bytes; returns `null` when the user cancels.
typedef AvatarBytesPicker = Future<Uint8List?> Function();

class AccountScreen extends GetView<AuthController> {
  const AccountScreen({super.key});

  /// Test seam replacing the platform gallery picker in widget tests.
  @visibleForTesting
  static AvatarBytesPicker? debugAvatarPicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(trOr('account', 'Account')),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            tooltip: trOr('language', 'Language'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => LanguageSelectorDialog.show(context),
          ),
        ],
      ),
      body: AppPageBody(
        child: Obx(() {
          final status = controller.status.value;
          final user = controller.user.value;

          if (status == AuthStatus.unconfigured) {
            return _buildUnconfiguredView(theme);
          }

          if (status == AuthStatus.authenticated && user != null) {
            return _buildAuthenticatedView(context, theme, user);
          }

          return _buildGuestView(theme);
        }),
      ),
    );
  }

  Widget _buildUnconfiguredView(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    color: theme.colorScheme.secondary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      trOr(
                        'ui_cloud_service_not_configured_021bad',
                        'Cloud Service Not Configured',
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                trOr(
                  'ui_cloud_authentication_is_not_configured_i_3a0f3c',
                  'Cloud authentication is not configured in this build. '
                      'All local scam analysis, text extraction, link inspection, and '
                      'evidence review features remain 100% operational on this device.',
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.pagePaddingLarge),
        AppButton.secondary(
          label: trOr('ui_return_to_home_7d7083', 'Return to Home'),
          onPressed: () => Get.offAllNamed(AppRoutes.home),
        ),
      ],
    );
  }

  Widget _buildGuestView(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            trOr('account_guest_mode', 'Guest Mode'),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          trOr(
            'account_guest_desc',
            'You are currently using TrustCue locally without an account. '
                'Local scam checks, OCR text extraction, and safety rules work '
                'entirely on your device.',
          ),
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.pagePaddingLarge),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trOr('account_optional_title', 'Optional Account Access'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                trOr(
                  'account_optional_desc',
                  'An account allows managing your session and preparing for '
                      'optional features in upcoming modules. Signing in is never '
                      'required for local analysis.',
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              AppButton.primary(
                label: trOr('account_sign_in', 'Sign in'),
                onPressed: () => Get.toNamed(AppRoutes.authLogin),
              ),
              const SizedBox(height: 8),
              AppButton.secondary(
                label: trOr('account_create_account', 'Create an account'),
                onPressed: () => Get.toNamed(AppRoutes.authRegister),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.pagePaddingMedium),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      trOr('account_privacy_retention', 'Privacy & Retention'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                trOr(
                  'account_privacy_retention_desc',
                  'Manage local data retention policies, clear cached images, and delete guest reports stored on this device.',
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              AppButton.secondary(
                label: trOr('account_open_privacy', 'Open Privacy Center'),
                icon: Icons.privacy_tip_outlined,
                onPressed: () => Get.toNamed(AppRoutes.privacy),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuthenticatedView(
    BuildContext context,
    ThemeData theme,
    dynamic user,
  ) {
    final profile = controller.profile.value;
    final displayName = profile?.displayName ?? 'Not set';
    final quota = profile?.quotaRemainingToday ?? 15;
    final syncEnabled = profile?.syncEnabled ?? false;
    final createdDateStr = _formatDate(user.createdAt);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              trOr('account_your_account', 'Your Account'),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Identity & Display Name Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildAvatarWidget(theme, profile, user),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              user.email,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                user.emailVerified
                                    ? Icons.check_circle_outline
                                    : Icons.hourglass_top_outlined,
                                size: 16,
                                color: user.emailVerified
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  user.emailVerified
                                      ? 'Email verified'
                                      : 'Verification pending',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: user.emailVerified
                                        ? Colors.green
                                        : Colors.orange,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _showEditProfileDialog(context),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(trOr('account_edit_profile', 'Edit Profile')),
                  ),
                ),
                const Divider(height: 24),

                // Display Name row with edit action
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trOr('account_display_name', 'Display Name'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.hintColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => _showEditDisplayNameDialog(
                        context,
                        profile?.displayName,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(trOr('account_edit', 'Edit')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // User ID
                Text(
                  trOr('account_user_id', 'User ID'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
                const SizedBox(height: 2),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    user.id,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Account Created Timestamp
                Text(
                  trOr('account_member_since', 'Member since'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(createdDateStr, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Services & Quota Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trOr('account_quota_title', 'Protected Cloud AI Quota'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.bolt_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$quota of 15 analysis queries remaining today',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  trOr(
                    'account_quota_reset',
                    'Quotas reset daily at midnight UTC.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Cloud Report Backup Card (Module 39)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trOr('account_backup_title', 'Cloud Report Backup'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            syncEnabled
                                ? trOr(
                                    'account_backup_enabled',
                                    'Enabled (Summary backup)',
                                  )
                                : trOr(
                                    'account_backup_disabled',
                                    'Disabled (Local only)',
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: syncEnabled
                                  ? Colors.green
                                  : theme.hintColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Obx(() {
                      final isSyncing = controller.isSyncing.value;
                      return Semantics(
                        label: trOr(
                          'ui_cloud_report_backup_86fabe',
                          'Cloud Report Backup',
                        ),
                        child: Switch.adaptive(
                          value: syncEnabled,
                          onChanged: isSyncing
                              ? null
                              : (val) async {
                                  if (val) {
                                    final ok = await controller.toggleCloudSync(
                                      true,
                                    );
                                    if (!ok &&
                                        controller.syncError.value != null) {
                                      Get.snackbar(
                                        'Sync Unavailable',
                                        controller.syncError.value!,
                                        snackPosition: SnackPosition.BOTTOM,
                                      );
                                    }
                                  } else {
                                    _showDisableSyncDialog(context);
                                  }
                                },
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 12),

                // Privacy Disclosure Banner
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: 0.25,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.privacy_tip_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          trOr(
                            'ui_strict_privacy_protection_raw_message_te_c8c00e',
                            'Strict Privacy Protection: Raw message text, images, and evidence quotes are NEVER uploaded. Only metadata summaries (timestamps, category, indicator count) are synced.',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (syncEnabled) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Last synced time & Sync Now button
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Obx(() {
                        final lastTime = controller.lastSyncTime.value;
                        final text = lastTime != null
                            ? 'Last synced: ${_formatDateTime(lastTime)}'
                            : 'Not synced yet';
                        return Text(
                          text,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.hintColor,
                          ),
                        );
                      }),
                      Obx(() {
                        final isSyncing = controller.isSyncing.value;
                        return OutlinedButton.icon(
                          onPressed: isSyncing
                              ? null
                              : () async {
                                  final res = await controller.syncNow();
                                  if (res != null) {
                                    Get.snackbar(
                                      'Sync Complete',
                                      'Uploaded ${res.pushedCount} summaries, checked ${res.pulledCount} updates.',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  }
                                },
                          icon: isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.sync, size: 16),
                          label: Text(isSyncing ? 'Syncing...' : 'Sync Now'),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Delete Cloud Backups action
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Obx(() {
                      final isPurging = controller.isPurgingSync.value;
                      return TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: isPurging
                            ? null
                            : () => _showPurgeCloudBackupsDialog(context),
                        icon: isPurging
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.cloud_off, size: 16),
                        label: Text(
                          trOr(
                            'ui_delete_cloud_backups_e7f0e3',
                            'Delete Cloud Backups',
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Privacy & Data Controls Card (Module 40)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        trOr(
                          'ui_privacy_data_controls_df9d14',
                          'Privacy & Data Controls',
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  trOr(
                    'ui_manage_local_report_retention_periods_pu_ef4833',
                    'Manage local report retention periods, purge cloud backups, clear cached images, and review data boundaries.',
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                AppButton.secondary(
                  label: trOr(
                    'ui_open_privacy_center_0b1cc9',
                    'Open Privacy Center',
                  ),
                  icon: Icons.privacy_tip_outlined,
                  onPressed: () => Get.toNamed(AppRoutes.privacy),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Session Security Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trOr('ui_session_security_95f6ab', 'Session Security'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trOr(
                    'ui_session_credentials_are_encrypted_in_loc_63d1db',
                    'Session credentials are encrypted in local secure storage. '
                        'Local analysis drafts and preferences remain isolated on this device.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Account Security Card (Password Change)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      trOr(
                        'ui_password_security_c33356',
                        'Password & Security',
                      ),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showChangePasswordDialog(context),
                      icon: const Icon(Icons.lock_reset, size: 16),
                      label: Text(trOr('ui_change_64fbd9', 'Change')),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  trOr(
                    'ui_update_your_account_password_with_fresh_82bf16',
                    'Update your account password with fresh authentication verification.',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final success = await controller.sendPasswordResetEmail();
                    if (success) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'A secure password recovery link has been sent to ${user.email}. Check your inbox to update your password.',
                            ),
                            backgroundColor: theme.colorScheme.primary,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 5),
                          ),
                        );
                      }
                      Get.snackbar(
                        'Reset Email Dispatched',
                        'A secure password recovery link has been sent to ${user.email}. Check your inbox to update your password.',
                        snackPosition: SnackPosition.BOTTOM,
                        duration: const Duration(seconds: 5),
                      );
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              trOr(
                                'ui_failed_to_send_password_reset_email_2c7785',
                                'Failed to send password reset email. Please try again.',
                              ),
                            ),
                            backgroundColor: theme.colorScheme.error,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                      Get.snackbar(
                        'Error',
                        'Failed to send password reset email. Please try again.',
                        snackPosition: SnackPosition.BOTTOM,
                      );
                    }
                  },
                  icon: const Icon(Icons.mark_email_read_outlined, size: 16),
                  label: Text(
                    trOr(
                      'ui_send_password_reset_email_5ad992',
                      'Send Password Reset Email',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingLarge),

          // Sign out Button
          AppButton.secondary(
            label: trOr('account_sign_out', 'Sign out'),
            icon: Icons.logout,
            onPressed: () => _confirmSignOut(theme),
          ),
          const SizedBox(height: AppSpacing.pagePaddingMedium),

          // Delete Account Button (Destructive)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(
                color: theme.colorScheme.error.withValues(alpha: 0.6),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.delete_forever_outlined),
            label: Text(trOr('account_delete_account', 'Delete Account')),
            onPressed: () => _showAccountDeletionDialog(context),
          ),
          const SizedBox(height: AppSpacing.pagePaddingLarge),
        ],
      ),
    );
  }

  Widget _buildAvatarWidget(
    ThemeData theme,
    UserProfile? profile,
    dynamic user,
  ) {
    const double size = 52;
    final avatarUrl = profile?.avatarUrl;
    final Widget avatar = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? ClipRRect(
            borderRadius: BorderRadius.circular(size / 2),
            child: Image.network(
              avatarUrl,
              key: ValueKey<String>(avatarUrl),
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : _AvatarLoadingIndicator(size: size),
              errorBuilder: (_, _, _) =>
                  _buildFallbackAvatar(theme, profile, user, size),
            ),
          )
        : _buildFallbackAvatar(theme, profile, user, size);
    return Semantics(
      label: trOr('ui_profile_avatar_167153', 'Profile avatar'),
      image: true,
      excludeSemantics: true,
      child: avatar,
    );
  }

  Widget _buildFallbackAvatar(
    ThemeData theme,
    UserProfile? profile,
    dynamic user,
    double size,
  ) {
    final name = profile?.displayName?.trim();
    String initials = '';
    if (name != null && name.isNotEmpty) {
      final parts = name.split(' ');
      if (parts.length > 1 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
        initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      } else if (name.isNotEmpty) {
        initials = name[0].toUpperCase();
      }
    } else if (user?.email != null && (user.email as String).isNotEmpty) {
      initials = (user.email as String)[0].toUpperCase();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.4,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            )
          : Icon(
              Icons.person,
              size: size * 0.55,
              color: theme.colorScheme.primary,
            ),
    );
  }

  void _showEditProfileDialog(BuildContext context) {
    Get.dialog<void>(
      _EditProfileDialog(
        controller: controller,
        fallbackBuilder: (dialogContext, size) => _buildFallbackAvatar(
          Theme.of(dialogContext),
          controller.profile.value,
          controller.user.value,
          size,
        ),
      ),
    );
  }

  void _showEditDisplayNameDialog(BuildContext context, String? currentName) {
    final textController = TextEditingController(text: currentName ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog<void>(
      AlertDialog(
        title: Text(trOr('ui_edit_display_name_525cba', 'Edit Display Name')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: textController,
                maxLength: 64,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: trOr('ui_display_name_8d6b34', 'Display Name'),
                  hintText: trOr(
                    'ui_enter_a_name_max_64_characters_f70d91',
                    'Enter a name (max 64 characters)',
                  ),
                  counterText: '',
                ),
                validator: (val) {
                  if (val != null && val.trim().length > 64) {
                    return 'Cannot exceed 64 characters';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final success = await controller.updateDisplayName(
                  textController.text,
                );
                if (success) {
                  Get.back();
                } else {
                  Get.snackbar(
                    'Error',
                    controller.profileError.value ??
                        'Failed to update display name.',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              }
            },
            child: Text(trOr('ui_save_efc007', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final errorRx = RxnString();
    final isSubmitting = false.obs;
    final isCurrentVisible = false.obs;
    final isNewVisible = false.obs;

    Get.dialog<void>(
      AlertDialog(
        title: Text(trOr('ui_change_password_49289d', 'Change Password')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Obx(() {
                  final err = errorRx.value;
                  if (err == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      err,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 13,
                      ),
                    ),
                  );
                }),
                Obx(
                  () => TextFormField(
                    controller: currentPasswordController,
                    obscureText: !isCurrentVisible.value,
                    decoration: InputDecoration(
                      labelText: trOr(
                        'ui_current_password_4d5967',
                        'Current Password',
                      ),
                      hintText: trOr(
                        'ui_enter_current_password_149b39',
                        'Enter current password',
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isCurrentVisible.value
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            isCurrentVisible.value = !isCurrentVisible.value,
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please enter your current password';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => TextFormField(
                    controller: newPasswordController,
                    obscureText: !isNewVisible.value,
                    decoration: InputDecoration(
                      labelText: trOr('ui_new_password_4894cb', 'New Password'),
                      hintText: trOr(
                        'ui_minimum_6_characters_925c18',
                        'Minimum 6 characters',
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isNewVisible.value
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            isNewVisible.value = !isNewVisible.value,
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: trOr(
                      'ui_confirm_new_password_68dcd7',
                      'Confirm New Password',
                    ),
                    hintText: trOr(
                      'ui_re_enter_new_password_8b8d6a',
                      'Re-enter new password',
                    ),
                  ),
                  validator: (val) {
                    if (val != newPasswordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          Obx(
            () => FilledButton(
              onPressed: isSubmitting.value
                  ? null
                  : () async {
                      if (formKey.currentState?.validate() ?? false) {
                        isSubmitting.value = true;
                        errorRx.value = null;

                        final user = controller.user.value;
                        if (user == null) {
                          errorRx.value = 'No authenticated user session.';
                          isSubmitting.value = false;
                          return;
                        }

                        // 1. Re-authenticate with current password
                        final reauth = await controller.authRepository
                            .signInWithPassword(
                              email: user.email,
                              password: currentPasswordController.text,
                            );

                        if (reauth.isFailure) {
                          errorRx.value = 'Current password is incorrect.';
                          isSubmitting.value = false;
                          return;
                        }

                        // 2. Update password
                        final updateResult = await controller.authRepository
                            .updatePassword(
                              newPassword: newPasswordController.text,
                            );

                        isSubmitting.value = false;

                        updateResult.when(
                          success: (_) {
                            Get.back();
                            Get.rawSnackbar(
                              title: trOr(
                                'ui_password_updated_abd28e',
                                'Password Updated',
                              ),
                              message: trOr(
                                'ui_your_account_password_has_been_changed_1c32dc',
                                'Your account password has been changed successfully.',
                              ),
                              duration: const Duration(seconds: 4),
                              snackPosition: SnackPosition.BOTTOM,
                            );
                          },
                          failure: (failure) {
                            errorRx.value = failure.message;
                          },
                        );
                      }
                    },
              child: isSubmitting.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(trOr('ui_update_fb91e2', 'Update')),
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountDeletionDialog(BuildContext context) {
    final passwordController = TextEditingController();
    final theme = Theme.of(context);
    final errorRx = RxnString();

    Get.dialog<void>(
      AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(trOr('ui_delete_account_ee1b9a', 'Delete Account')),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trOr(
                  'ui_this_action_is_irreversible_please_revie_188edd',
                  'This action is irreversible. Please review what happens to your data:',
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildDisclosureItem(
                theme,
                icon: Icons.cloud_outlined,
                title: trOr('ui_hosted_cloud_data_e4d2ae', 'Hosted Cloud Data'),
                description: 'Your server profile, daily AI quota allocation, and encrypted sync data will be permanently wiped from the database.',
              ),
              const SizedBox(height: 8),
              _buildDisclosureItem(
                theme,
                icon: Icons.phone_android_outlined,
                title: trOr(
                  'ui_this_device_storage_74bd8c',
                  'This Device Storage',
                ),
                description: 'All saved analysis reports and history linked to this account on this device will be permanently purged. (Local guest reports remain safe).',
              ),
              const SizedBox(height: 8),
              _buildDisclosureItem(
                theme,
                icon: Icons.hub_outlined,
                title: trOr(
                  'ui_third_party_ai_diagnostics_43bad5',
                  'Third-Party AI Diagnostics',
                ),
                description: 'AI inference queries previously sent to Groq Cloud may have transient diagnostic logs retained up to 30 days per Groq policy, which cannot be erased immediately by TrustCue.',
              ),
              const SizedBox(height: 16),
              Text(
                trOr(
                  'ui_enter_your_password_to_authorize_permane_90a66b',
                  'Enter your password to authorize permanent deletion:',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: trOr(
                    'ui_current_password_4d5967',
                    'Current Password',
                  ),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              Obx(() {
                final err = errorRx.value;
                if (err == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    err,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          Obx(() {
            final isDeleting = controller.isDeletingAccount.value;
            return FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
              ),
              onPressed: isDeleting
                  ? null
                  : () async {
                      final pwd = passwordController.text.trim();
                      if (pwd.isEmpty) {
                        errorRx.value = 'Please enter your password.';
                        return;
                      }
                      final success = await controller.deleteAccount(
                        password: pwd,
                      );
                      if (success) {
                        Get.back();
                        Get.offAllNamed(AppRoutes.home);
                        Get.snackbar(
                          'Account Deleted',
                          'Your account and associated local records have been permanently removed.',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      } else {
                        errorRx.value = controller.deletionError.value ?? 'Account deletion failed. Please check credentials.';
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      trOr(
                        'ui_delete_permanently_a9ec7c',
                        'Delete Permanently',
                      ),
                    ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDisclosureItem(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.hintColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmSignOut(ThemeData theme) {
    Get.dialog<void>(
      AlertDialog(
        title: Text(
          trOr('ui_sign_out_of_trustcue_d9e37d', 'Sign out of TrustCue?'),
        ),
        content: Text(
          trOr(
            'ui_your_active_session_will_be_cleared_061f9b',
            'Your active session will be cleared on this device. '
                'Your local analysis history, drafts, and preferences will be preserved.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              Get.back();
              await controller.signOut();
            },
            child: Text(trOr('ui_sign_out_dc1649', 'Sign out')),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final year = local.year.toString();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final year = local.year.toString();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }

  void _showDisableSyncDialog(BuildContext context) {
    final theme = Theme.of(context);
    Get.dialog<void>(
      AlertDialog(
        title: Text(
          trOr('ui_turn_off_cloud_backup_f27fef', 'Turn Off Cloud Backup?'),
        ),
        content: Text(
          trOr(
            'ui_choose_what_you_would_like_to_a38232',
            'Choose what you would like to do with previously synchronized cloud report summaries:\n\n'
                '• Keep cloud copies: Existing summaries remain stored in your cloud account.\n'
                '• Delete cloud copies: Cloud summaries are permanently wiped. Your local reports on this device are untouched.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          OutlinedButton(
            onPressed: () async {
              Get.back();
              final ok = await controller.toggleCloudSync(
                false,
                purgeCloud: false,
              );
              if (!ok) {
                Get.snackbar(
                  'Cloud Backup Update Failed',
                  controller.syncError.value ??
                      'Unable to turn off cloud backup. Please try again.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: Text(
              trOr('ui_keep_cloud_copies_c0598e', 'Keep Cloud Copies'),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: () async {
              Get.back();
              final ok = await controller.toggleCloudSync(
                false,
                purgeCloud: true,
              );
              if (ok) {
                Get.snackbar(
                  'Cloud Backups Deleted',
                  'Cloud report summaries have been erased. Local reports remain intact.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              } else {
                Get.snackbar(
                  'Cloud Purge Failed',
                  controller.syncError.value ??
                      'Unable to delete cloud copies. Please try again.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: Text(
              trOr('ui_delete_cloud_copies_a87fab', 'Delete Cloud Copies'),
            ),
          ),
        ],
      ),
    );
  }

  void _showPurgeCloudBackupsDialog(BuildContext context) {
    final theme = Theme.of(context);
    Get.dialog<void>(
      AlertDialog(
        title: Text(
          trOr('ui_delete_cloud_backups_5cea02', 'Delete Cloud Backups?'),
        ),
        content: Text(
          trOr(
            'ui_this_will_permanently_erase_all_synchron_8bcf62',
            'This will permanently erase all synchronized report summaries from TrustCue cloud servers.\n\n'
                'All reports saved locally on this device will be 100% preserved.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(trOr('ui_cancel_77dfd2', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: () async {
              Get.back();
              final success = await controller.purgeCloudBackups();
              if (success) {
                Get.snackbar(
                  'Cloud Backups Deleted',
                  'Cloud report summaries have been erased. Local reports remain intact.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              } else {
                Get.snackbar(
                  'Cloud Purge Failed',
                  controller.syncError.value ??
                      'Unable to delete cloud backups. Please try again.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: Text(
              trOr('ui_delete_cloud_copies_a87fab', 'Delete Cloud Copies'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bounded spinner shown while a remote avatar image is loading.
class _AvatarLoadingIndicator extends StatelessWidget {
  const _AvatarLoadingIndicator({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: SizedBox(
          width: size * 0.4,
          height: size * 0.4,
          child: const CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

/// Edit Profile dialog owning its own text controller and avatar draft state.
///
/// Draft changes (picked photo, pending removal) stay local until Save; the
/// avatar preview reflects them immediately and never shows a stale image.
class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.controller,
    required this.fallbackBuilder,
  });

  final AuthController controller;
  final Widget Function(BuildContext context, double size) fallbackBuilder;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  static const double _previewSize = 90;

  late final TextEditingController _nameController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  Uint8List? _pickedBytes;
  bool _clearAvatar = false;
  bool _isPicking = false;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.controller.profile.value?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _hasAvatar =>
      _pickedBytes != null ||
      (widget.controller.profile.value?.avatarPath != null && !_clearAvatar);

  Future<Uint8List?> _pickFromGallery() async {
    final xFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 90,
    );
    return xFile?.readAsBytes();
  }

  Future<void> _choosePhoto() async {
    setState(() => _isPicking = true);
    try {
      final picker = AccountScreen.debugAvatarPicker ?? _pickFromGallery;
      final bytes = await picker();
      if (!mounted || bytes == null) return;
      final validation = AvatarImageService.validate(bytes);
      setState(() {
        if (validation.isFailure) {
          _error = validation.failureOrNull?.message;
        } else {
          _error = null;
          _pickedBytes = bytes;
          _clearAvatar = false;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = trOr(
            'avatar_pick_failed',
            'Could not open the selected image. Please try another photo.',
          ),
        );
      }
      debugPrint('Avatar picker notice: $e');
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removePhoto() {
    setState(() {
      _pickedBytes = null;
      _clearAvatar = true;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    final success = await widget.controller.updateProfileData(
      displayName: _nameController.text,
      newAvatarBytes: _pickedBytes,
      clearAvatar: _clearAvatar,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (success) {
      Get.back<void>();
      Get.snackbar(
        trOr('profile_updated_title', 'Profile Updated'),
        trOr('profile_updated_desc', 'Your profile details have been saved.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      setState(
        () => _error =
            widget.controller.profileError.value ??
            trOr(
              'profile_save_failed',
              'Failed to save profile. Please retry.',
            ),
      );
    }
  }

  Widget _buildPreview(BuildContext context) {
    final currentUrl = widget.controller.profile.value?.avatarUrl;
    Widget image;
    if (_isPicking) {
      image = const _AvatarLoadingIndicator(size: _previewSize);
    } else if (_pickedBytes != null) {
      image = Image.memory(
        _pickedBytes!,
        width: _previewSize,
        height: _previewSize,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, _) => widget.fallbackBuilder(ctx, _previewSize),
      );
    } else if (!_clearAvatar && currentUrl != null && currentUrl.isNotEmpty) {
      image = Image.network(
        currentUrl,
        key: ValueKey<String>(currentUrl),
        width: _previewSize,
        height: _previewSize,
        fit: BoxFit.cover,
        loadingBuilder: (ctx, child, progress) => progress == null
            ? child
            : const _AvatarLoadingIndicator(size: _previewSize),
        errorBuilder: (ctx, _, _) => widget.fallbackBuilder(ctx, _previewSize),
      );
    } else {
      image = widget.fallbackBuilder(context, _previewSize);
    }
    return Semantics(
      key: const ValueKey<String>('edit_profile_avatar_preview'),
      label: trOr('profile_avatar_preview', 'Profile photo preview'),
      image: true,
      child: ClipOval(
        child: SizedBox(
          width: _previewSize,
          height: _previewSize,
          child: image,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final contentWidth = (screenWidth - 96).clamp(200.0, 400.0);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(trOr('account_edit_profile', 'Edit Profile')),
      content: SizedBox(
        width: contentWidth,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: _buildPreview(context)),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      key: const ValueKey<String>('avatar_choose_photo'),
                      onPressed: _isPicking || _isSaving ? null : _choosePhoto,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(trOr('avatar_choose_photo', 'Choose Photo')),
                    ),
                    if (_hasAvatar)
                      TextButton.icon(
                        key: const ValueKey<String>('avatar_remove'),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        onPressed: _isSaving ? null : _removePhoto,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(trOr('avatar_remove', 'Remove')),
                      ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  maxLength: 64,
                  decoration: InputDecoration(
                    labelText: trOr('account_display_name', 'Display Name'),
                    hintText: trOr(
                      'display_name_hint',
                      'Enter your preferred name',
                    ),
                    counterText: '',
                  ),
                  validator: (val) {
                    if (val != null && val.trim().length > 64) {
                      return trOr(
                        'display_name_too_long',
                        'Cannot exceed 64 characters',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  trOr(
                    'avatar_privacy_note',
                    'Privacy Note: Your avatar is stored in a private, encrypted storage bucket and is only accessible to your authenticated account.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Get.back<void>(),
          child: Text(trOr('cancel', 'Cancel')),
        ),
        FilledButton(
          onPressed: _isSaving || _isPicking ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(trOr('save', 'Save')),
        ),
      ],
    );
  }
}
