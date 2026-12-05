import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_pages.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_theme.dart';
import 'package:trustcue_mobile/features/auth/domain/contracts/auth_repository.dart';
import 'package:trustcue_mobile/features/auth/presentation/bindings/auth_binding.dart';
import 'package:trustcue_mobile/features/incoming_share/domain/contracts/incoming_share_adapter.dart';
import 'package:trustcue_mobile/features/incoming_share/presentation/controllers/incoming_share_coordinator.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:trustcue_mobile/features/localization/presentation/controllers/localization_controller.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';

class TrustCueApp extends StatefulWidget {
  const TrustCueApp({
    super.key,
    this.initialRoute,
    this.preferences,
    this.navigatorObservers = const [],
    this.incomingShareAdapter,
    this.incomingShareCoordinator,
    this.authRepository,
  });

  final String? initialRoute;
  final OnboardingPreferences? preferences;
  final List<NavigatorObserver> navigatorObservers;
  final IncomingShareAdapter? incomingShareAdapter;
  final IncomingShareCoordinator? incomingShareCoordinator;
  final AuthRepository? authRepository;

  @override
  State<TrustCueApp> createState() => _TrustCueAppState();
}

class _TrustCueAppState extends State<TrustCueApp> {
  late final AppPages _pages = AppPages(
    widget.preferences ?? LocalOnboardingPreferences(),
    requestedRoute: widget.initialRoute,
  );

  late final LocalizationController _localizationController;

  @override
  void initState() {
    super.initState();
    final prefs = widget.preferences ?? LocalOnboardingPreferences();
    if (!Get.isRegistered<IncomingShareCoordinator>()) {
      Get.put<IncomingShareCoordinator>(
        widget.incomingShareCoordinator ??
            IncomingShareCoordinator(
              adapter: widget.incomingShareAdapter,
              preferences: prefs,
            ),
        permanent: true,
      );
    }
    _localizationController = Get.isRegistered<LocalizationController>()
        ? Get.find<LocalizationController>()
        : Get.put<LocalizationController>(
            LocalizationController(),
            permanent: true,
          );
    AuthBinding.ensureInitialized(authRepository: widget.authRepository);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Obx(
      () => GetMaterialApp(
        title: 'TrustCue',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        highContrastTheme: AppTheme.highContrastLightTheme,
        highContrastDarkTheme: AppTheme.highContrastDarkTheme,
        themeMode: ThemeMode.system,
        defaultTransition: reduceMotion
            ? Transition.noTransition
            : Transition.cupertino,
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        translations: AppTranslations(),
        locale: _localizationController.activeLocale,
        fallbackLocale: const Locale('en', 'US'),
        supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: AppRoutes.startup,
        // Supplying getPages would override these factories in GetX 4.7.3.
        onGenerateRoute: _pages.resolve,
        onGenerateInitialRoutes: _pages.initialRoutes,
        navigatorObservers: widget.navigatorObservers,
      ),
    );
  }
}
