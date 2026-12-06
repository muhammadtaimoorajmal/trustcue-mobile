import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_colors.dart';
import 'package:trustcue_mobile/core/theme/app_semantic_colors.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:trustcue_mobile/features/localization/presentation/widgets/language_selector_dialog.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title == 'TrustCue' ? trOr('home_title', title) : title),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            tooltip: trOr('language', 'Language'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => LanguageSelectorDialog.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: trOr('saved_reports', 'Saved Reports'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              if (Get.currentRoute != AppRoutes.history) {
                Get.toNamed(AppRoutes.history);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: trOr('account', 'Account'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              if (Get.currentRoute != AppRoutes.account) {
                Get.toNamed(AppRoutes.account);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: trOr('about_title', 'About TrustCue'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              if (Get.currentRoute != AppRoutes.about) {
                Get.toNamed(AppRoutes.about);
              }
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: trOr('more_options', 'More options'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onSelected: (value) {
              switch (value) {
                case 'education':
                  if (Get.currentRoute != AppRoutes.education) {
                    Get.toNamed(AppRoutes.education);
                  }
                  break;
                case 'guide':
                  if (Get.currentRoute != AppRoutes.guide) {
                    Get.toNamed(AppRoutes.guide);
                  }
                  break;
                case 'privacy':
                  if (Get.currentRoute != AppRoutes.privacy) {
                    Get.toNamed(AppRoutes.privacy);
                  }
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'guide',
                child: Row(
                  children: [
                    Icon(
                      Icons.help_outline_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Text(trOr('guide_title', 'User Guide')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'education',
                child: Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Text(trOr('scam_education', 'Scam Education')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'privacy',
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Text(trOr('privacy_and_data', 'Privacy & Data')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AppPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _HomeHero(),
            const SizedBox(height: 20),
            _InputOptionCard(
              title: trOr('home_message_text_title', 'Message text'),
              description: trOr(
                'home_message_text_desc',
                'For messages copied from SMS, email, or chat. Review and local checks are available on this device.',
              ),
              icon: Icons.chat_bubble_outline_rounded,
              accent: AppColors.accentText,
              route: AppRoutes.inputText,
              statusText: trOr(
                'home_message_text_status',
                'Local checks available',
              ),
              actionLabel: trOr('home_message_text_action', 'Enter message'),
              primary: true,
            ),
            const SizedBox(height: 14),
            _InputOptionCard(
              title: trOr('home_screenshot_title', 'Screenshot'),
              description: trOr(
                'home_screenshot_desc',
                'For suspicious messages captured in an image. Preview, local text extraction, and local checks are available.',
              ),
              icon: Icons.image_outlined,
              accent: AppColors.accentImage,
              route: AppRoutes.inputScreenshot,
              statusText: trOr(
                'home_screenshot_status',
                'OCR & local checks available',
              ),
              actionLabel: trOr('home_screenshot_action', 'Choose screenshot'),
            ),
            const SizedBox(height: 14),
            _InputOptionCard(
              title: trOr('home_link_title', 'Link or QR code'),
              description: trOr(
                'home_link_desc',
                'For reviewing a destination before opening it. Link inspection, QR decoding, and local checks are available.',
              ),
              icon: Icons.qr_code_scanner_rounded,
              accent: AppColors.accentLink,
              route: AppRoutes.inputLink,
              statusText: trOr(
                'home_link_status',
                'Inspection & local checks available',
              ),
              actionLabel: trOr('home_link_action', 'Inspect link or QR'),
            ),
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _IconTile(
                        icon: Icons.school_rounded,
                        accent: AppColors.accentImage,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                trOr(
                                  'home_education_title',
                                  'Scam Education Center',
                                ),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trOr(
                                'home_education_subtag',
                                'Practice examples & verification',
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    trOr(
                      'home_education_desc',
                      'Explore 10 scam indicator patterns, safe verification steps, and interactive practice examples.',
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  AppButton.secondary(
                    label: trOr('home_education_action', 'Explore Education'),
                    icon: Icons.menu_book_outlined,
                    onPressed: () {
                      if (Get.currentRoute != AppRoutes.education) {
                        Get.toNamed(AppRoutes.education);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _IconTile(
                        icon: Icons.front_hand_outlined,
                        accent: AppColors.accentLink,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            trOr('home_pause_title', 'Pause before you act.'),
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    trOr(
                      'home_pause_desc',
                      'Verify unexpected requests through contact details you already trust. Never share passwords or one-time codes in response to an unverified message.',
                    ),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: AppButton.secondary(
                      label: trOr(
                        'home_safe_use_btn',
                        'Review safe-use guidance',
                      ),
                      onPressed: () {
                        if (Get.currentRoute != AppRoutes.guidance) {
                          Get.toNamed(AppRoutes.guidance);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    const onHero = Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: highContrast ? theme.appBarTheme.backgroundColor : null,
        gradient: highContrast
            ? null
            : const LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [AppColors.heroStart, AppColors.heroEnd],
              ),
        border: highContrast ? Border.all(color: onHero, width: 1.5) : null,
        boxShadow: highContrast
            ? null
            : [
                BoxShadow(
                  color: AppColors.heroStart.withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: onHero.withValues(alpha: 0.12),
                    border: Border.all(color: onHero.withValues(alpha: 0.28)),
                  ),
                  child: Image.asset(
                    'assets/branding/logo.png',
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.verified_user_outlined, color: onHero),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    trOr('home_headline', 'Understand the signals.'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: onHero,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            trOr(
              'home_subtitle',
              'Choose how you want to review a suspicious message or link.',
            ),
            style: theme.textTheme.bodyLarge?.copyWith(color: onHero),
          ),
          const SizedBox(height: 6),
          Text(
            trOr(
              'home_local_checks_note',
              'Local checks are available. Results are indicators, not a verdict.',
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: onHero.withValues(alpha: 0.86),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: onHero.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: onHero.withValues(alpha: 0.24)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.shield_rounded, color: onHero, size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    trOr(
                      'home_local_badge',
                      '100% On-Device Local Checks • No Account Required',
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: onHero,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;
  static const double size = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = highContrast
        ? theme.colorScheme.primary
        : (isDark ? Color.lerp(accent, Colors.white, 0.35)! : accent);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: color.withValues(
            alpha: highContrast ? 0.0 : (isDark ? 0.16 : 0.12),
          ),
          border: highContrast ? Border.all(color: color, width: 1.5) : null,
        ),
        child: Icon(icon, size: size * 0.52, color: color),
      ),
    );
  }
}

class _InputOptionCard extends StatelessWidget {
  const _InputOptionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.route,
    this.statusText = 'Coming soon',
    this.actionLabel = 'View input options',
    this.primary = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final String route;
  final String? statusText;
  final String actionLabel;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();
    final statusColor = semantic?.success ?? theme.colorScheme.primary;
    void open() {
      if (Get.currentRoute != route) {
        Get.toNamed(route);
      }
    }

    return Semantics(
      container: true,
      child: AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconTile(icon: icon, accent: accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (statusText != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: statusColor,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                statusText!,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 14),
            primary
                ? AppButton.primary(label: actionLabel, onPressed: open)
                : AppButton.secondary(label: actionLabel, onPressed: open),
          ],
        ),
      ),
    );
  }
}
