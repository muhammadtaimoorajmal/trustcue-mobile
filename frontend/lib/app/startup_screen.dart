import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trustcue_mobile/core/theme/app_colors.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/network/backend_wake_up.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:trustcue_mobile/features/export/data/services/export_storage_service.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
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
    this.warmUpBackend,
  });
  final OnboardingPreferences preferences;
  final String? requestedRoute;

  /// Fire-and-forget backend warm-up hook; defaults to
  /// [BackendWakeUp.warmUpIfConfigured], which is a no-op unless a cloud
  /// backend URL is configured. Tests inject a fake to stay offline.
  final BackendWarmUp? warmUpBackend;

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  bool _reading = false;
  late final AnimationController _splashController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    );
    Animation<double> interval(double begin, double end, Curve curve) =>
        CurvedAnimation(
          parent: _splashController,
          curve: Interval(begin, end, curve: curve),
        );
    _logoFade = interval(0.0, 0.55, Curves.easeOut);
    _logoScale = Tween<double>(
      begin: 0.86,
      end: 1.0,
    ).animate(interval(0.0, 0.7, Curves.easeOutBack));
    _titleFade = interval(0.25, 0.8, Curves.easeOut);
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(interval(0.25, 0.8, Curves.easeOutCubic));
    _taglineFade = interval(0.45, 1.0, Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _splashController.value = 1.0;
      } else {
        _splashController.forward();
      }
      _wakeBackendSilently();
      _load();
    });
  }

  /// Starts the optional cloud warm-up without awaiting it; never throws.
  void _wakeBackendSilently() {
    final warmUp = widget.warmUpBackend ?? BackendWakeUp.warmUpIfConfigured;
    try {
      unawaited(warmUp().catchError((Object _) {}));
    } catch (_) {}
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

  Widget _buildLogo(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Container(
      width: 128,
      height: 128,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            scheme.primary,
            scheme.tertiary,
            scheme.primary.withValues(alpha: 0.35),
            scheme.primary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.18),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.55),
              scheme.surface,
            ],
          ),
        ),
        alignment: Alignment.center,
        child: Semantics(
          label: trOr('startup_logo_label', 'TrustCue shield logo'),
          image: true,
          child: Image.asset('assets/branding/logo.png', width: 72, height: 72),
        ),
      ),
    );
  }

  List<Widget> _buildSplash(ThemeData theme) {
    return [
      FadeTransition(
        opacity: _logoFade,
        child: ScaleTransition(scale: _logoScale, child: _buildLogo(theme)),
      ),
      const SizedBox(height: 28),
      FadeTransition(
        opacity: _titleFade,
        child: SlideTransition(
          position: _titleSlide,
          child: Column(
            children: [
              Text(
                'TrustCue',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                trOr('home_headline', 'Understand the signals.'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      FadeTransition(
        opacity: _taglineFade,
        child: Text(
          trOr('startup_tagline', 'Privacy-first on-device scam inspection'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      const SizedBox(height: 32),
      FadeTransition(
        opacity: _taglineFade,
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            semanticsLabel: trOr('startup_loading', 'Getting TrustCue ready…'),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildError(ThemeData theme) {
    return [
      Icon(Icons.cloud_off_outlined, size: 48, color: theme.colorScheme.error),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          trOr(
            'startup_error',
            'We couldn’t read your introduction preference. Please try again.',
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
      ),
      const SizedBox(height: 24),
      AppButton.primary(label: trOr('retry', 'Retry'), onPressed: _load),
    ];
  }

  ThemeData _immersiveTheme(ThemeData base) {
    const onHero = Colors.white;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: onHero,
        tertiary: const Color(0xFF64FFDA),
        primaryContainer: const Color(0xFF2E7D74),
        surface: AppColors.heroStart,
        onSurfaceVariant: onHero.withValues(alpha: 0.82),
      ),
      textTheme: base.textTheme.apply(bodyColor: onHero, displayColor: onHero),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: onHero),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final immersive = _loading && !MediaQuery.highContrastOf(context);
    final theme = immersive ? _immersiveTheme(baseTheme) : baseTheme;
    return Scaffold(
      backgroundColor: immersive ? AppColors.heroStart : null,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: immersive
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.heroStart, Color(0xFF06463F)],
                )
              : null,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Theme(
                      data: theme,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: _loading
                            ? _buildSplash(theme)
                            : _buildError(theme),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
