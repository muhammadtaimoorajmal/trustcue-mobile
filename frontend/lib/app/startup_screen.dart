import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:trustcue_mobile/features/export/data/services/export_storage_service.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';
import 'package:trustcue_mobile/features/reports/data/database/app_database.dart';
import 'package:trustcue_mobile/features/reports/data/services/retention_preferences.dart';
import 'package:trustcue_mobile/features/reports/data/services/retention_service.dart';
import 'package:trustcue_mobile/features/reports/domain/contracts/local_report_repository.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({
    super.key,
    required this.preferences,
    this.requestedRoute,
  });
  final OnboardingPreferences preferences;
  final String? requestedRoute;

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  bool _reading = false;
  late final AnimationController _splashController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _splashController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _splashController, curve: Curves.easeOutBack),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _splashController.value = 1.0;
      } else {
        _splashController.forward();
      }
      _load();
    });
  }

  @override
  void dispose() {
    _splashController.dispose();
    super.dispose();
  }

  void _pruneExpiredReportsOnStartup() {
    try {
      final repo = Get.isRegistered<LocalReportRepository>()
          ? Get.find<LocalReportRepository>()
          : AppDatabase.getInstance();
      final prefs = Get.isRegistered<RetentionPreferences>()
          ? Get.find<RetentionPreferences>()
          : LocalRetentionPreferences();
      final currentAccountId = Get.isRegistered<AuthController>()
          ? Get.find<AuthController>().user.value?.id
          : null;
      final service = RetentionService(preferences: prefs, repository: repo);
      unawaited(
        service.pruneExpiredReports(
          currentAccountId: currentAccountId,
          includeGuest: true,
        ),
      );
      final exportStorage = Get.isRegistered<ExportStorageService>()
          ? Get.find<ExportStorageService>()
          : DefaultExportStorageService();
      unawaited(exportStorage.pruneOldExports());
    } catch (_) {}
  }

  Future<void> _load() async {
    if (!mounted || _reading) return;
    _reading = true;
    setState(() => _loading = true);
    try {
      final value = await widget.preferences.readVersion().timeout(
        const Duration(seconds: 10),
      );
      if (!mounted) return;

      _pruneExpiredReportsOnStartup();

      // Explicit internal destinations still use the exact resolver. Onboarding
      // is an introduction, not an authorization boundary.
      final destination =
          (widget.requestedRoute == AppRoutes.startup
              ? null
              : widget.requestedRoute) ??
          (OnboardingPreferences.isComplete(value)
              ? AppRoutes.home
              : AppRoutes.onboarding);
      Get.offNamed(destination);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    } finally {
      _reading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('TrustCue')),
      body: AppPageBody(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: _loading
                  ? [
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.primaryContainer
                                  .withValues(alpha: 0.25),
                              border: Border.all(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.35,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: Semantics(
                              label: 'TrustCue logo',
                              child: Image.asset(
                                'assets/branding/logo.png',
                                width: 72,
                                height: 72,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: Column(
                          children: [
                            Text(
                              'Understand the signals.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Privacy-first on-device scam inspection',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const CircularProgressIndicator(
                        semanticsLabel: 'Loading introduction preference',
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Getting TrustCue ready…',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ]
                  : [
                      Icon(
                        Icons.cloud_off_outlined,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'We couldn’t read your introduction preference. Please try again.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppButton.primary(label: 'Retry', onPressed: _load),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
