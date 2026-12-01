import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/app/startup_screen.dart';
import 'package:trustcue_mobile/core/theme/app_theme.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/analysis_report.dart';
import 'package:trustcue_mobile/features/analysis/domain/rules/local_rule_catalog.dart';
import 'package:trustcue_mobile/features/analysis/domain/services/local_analysis_pipeline.dart';
import 'package:trustcue_mobile/features/analysis/domain/services/local_assessment_synthesizer.dart';
import 'package:trustcue_mobile/features/analysis/domain/services/local_rule_engine.dart';
import 'package:trustcue_mobile/features/analysis/presentation/controllers/analysis_results_controller.dart';
import 'package:trustcue_mobile/features/analysis/presentation/models/analysis_results_args.dart';
import 'package:trustcue_mobile/features/analysis/presentation/screens/analysis_results_screen.dart';
import 'package:trustcue_mobile/features/auth/data/services/account_api_client.dart';
import 'package:trustcue_mobile/features/auth/domain/contracts/auth_repository.dart';
import 'package:trustcue_mobile/features/auth/domain/models/auth_state.dart';
import 'package:trustcue_mobile/features/auth/domain/models/auth_user.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:trustcue_mobile/features/auth/presentation/screens/account_screen.dart';
import 'package:trustcue_mobile/features/education/presentation/controllers/education_controller.dart';
import 'package:trustcue_mobile/features/education/presentation/screens/education_screen.dart';
import 'package:trustcue_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:trustcue_mobile/features/home/presentation/screens/home_screen.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/reviewed_text_result.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/input/presentation/controllers/input_text_controller.dart';
import 'package:trustcue_mobile/features/input/presentation/screens/input_text_screen.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';
import 'package:trustcue_mobile/features/privacy/presentation/controllers/privacy_controller.dart';
import 'package:trustcue_mobile/features/privacy/presentation/screens/privacy_screen.dart';
import 'package:trustcue_mobile/features/reports/data/services/retention_preferences.dart';
import 'package:trustcue_mobile/features/reports/data/services/retention_service.dart';
import 'package:trustcue_mobile/features/reports/domain/contracts/local_report_repository.dart';
import 'package:trustcue_mobile/features/reports/domain/models/retention_policy.dart';
import 'package:trustcue_mobile/features/reports/domain/models/saved_report.dart';
import 'package:trustcue_mobile/features/reports/presentation/controllers/history_controller.dart';
import 'package:trustcue_mobile/features/reports/presentation/screens/history_screen.dart';

import '../features/auth/mocks/fake_auth_repository.dart';
import '../features/reports/mocks/fake_report_repository.dart';

class _PendingOnboardingPreferences implements OnboardingPreferences {
  final Completer<Object?> completer = Completer<Object?>();

  @override
  Future<Object?> readVersion() => completer.future;

  @override
  Future<void> saveVersion(int version) async {}
}

class _StubRetentionPreferences implements RetentionPreferences {
  @override
  Future<RetentionPolicy> getRetentionPolicy() async => RetentionPolicy.never;

  @override
  Future<void> setRetentionPolicy(RetentionPolicy policy) async {}
}

void main() {
  group(
    'Module 77: 200% Dynamic Type Scale & Animated Startup Verification',
    () {
      void configureNarrow200Viewport(WidgetTester tester) {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      }

      Widget wrapAt200Scale(
        Widget child, {
        bool disableAnimations = false,
        Map<String, WidgetBuilder>? routes,
      }) {
        return GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          theme: AppTheme.lightTheme,
          builder: (context, appChild) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: const TextScaler.linear(2.0),
                disableAnimations: disableAnimations,
              ),
              child: appChild!,
            );
          },
          getPages: routes != null
              ? routes.entries
                    .map(
                      (e) => GetPage(
                        name: e.key,
                        page: () => e.value(Get.context!),
                      ),
                    )
                    .toList()
              : null,
          home: child,
        );
      }

      setUp(() {
        Get.testMode = true;
        Get.reset();
      });

      tearDown(() {
        Get.reset();
      });

      testWidgets(
        'StartupScreen animated splash renders cleanly at 200% font scale and honors reduce motion',
        (tester) async {
          configureNarrow200Viewport(tester);
          final pendingPrefs = _PendingOnboardingPreferences();

          await tester.pumpWidget(
            wrapAt200Scale(
              StartupScreen(preferences: pendingPrefs),
              disableAnimations: false,
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Understand the signals.'), findsOneWidget);
          expect(
            find.text('Privacy-first on-device scam inspection'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // Complete pending preference check before teardown
          pendingPrefs.completer.complete(OnboardingPreferences.currentVersion);
          await tester.pump();

          // Now verify reduce-motion path renders immediately at full scale
          final reducedPrefs = _PendingOnboardingPreferences();
          await tester.pumpWidget(
            wrapAt200Scale(
              StartupScreen(preferences: reducedPrefs),
              disableAnimations: true,
            ),
          );
          await tester.pump();
          expect(find.text('Understand the signals.'), findsOneWidget);
          expect(tester.takeException(), isNull);
          reducedPrefs.completer.complete(OnboardingPreferences.currentVersion);
          await tester.pump();
        },
      );

      testWidgets(
        'HomeScreen, InputTextScreen, and EducationScreen render without overflow at 200% font scale',
        (tester) async {
          configureNarrow200Viewport(tester);

          Get.put<HomeController>(HomeController());
          await tester.pumpWidget(
            wrapAt200Scale(const HomeScreen(title: 'TrustCue')),
          );
          await tester.pumpAndSettle();
          expect(find.text('Understand the signals.'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final inputCtrl = Get.put<InputTextController>(InputTextController());
          await tester.pumpWidget(wrapAt200Scale(const InputTextScreen()));
          await tester.pumpAndSettle();
          inputCtrl.textEditingController.text =
              'Urgent notice: verify your payment immediately.';
          inputCtrl.prepareText();
          await tester.pumpAndSettle();
          expect(find.text('Review text'), findsOneWidget);
          expect(tester.takeException(), isNull);

          Get.put<EducationController>(EducationController());
          await tester.pumpWidget(wrapAt200Scale(const EducationScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AnalysisResultsScreen and HistoryScreen (normal + selection mode) render without overflow at 200% scale',
        (tester) async {
          configureNarrow200Viewport(tester);

          final fakeRepo = FakeReportRepository();
          final registry = LocalRuleCatalog.createRegistry();
          final pipeline = LocalAnalysisPipeline(
            engine: LocalRuleEngine(registry: registry),
            synthesizer: LocalAssessmentSynthesizer(),
            registry: registry,
          );
          final snap = TextSnapshot(
            id: 'snap-200',
            text: 'URGENT verify your account now or wire \$500 gift card to http://example.test',
            source: InputSource.messageText,
            createdAt: DateTime.utc(2026, 12, 1, 10, 0),
          );
          final reviewResult = ReviewedTextResult(
            snapshot: snap,
            sourceSnapshotId: 'src-200',
            sourceRevision: 'rev-200',
            reviewedAt: DateTime.utc(2026, 12, 1, 10, 0),
          );
          final analysisCtrl = AnalysisResultsController(
            pipeline: pipeline,
            args: AnalysisResultsArgs(reviewResult: reviewResult),
            reportRepository: fakeRepo,
          );
          Get.put<AnalysisResultsController>(analysisCtrl);

          await tester.pumpWidget(
            wrapAt200Scale(const AnalysisResultsScreen()),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await fakeRepo.saveReport(
            SavedReport(
              id: 'rep-200-hist',
              snapshot: snap,
              analyzedAt: DateTime.utc(2026, 12, 1, 10, 0),
              savedAt: DateTime.utc(2026, 12, 1, 10, 0),
              localReport: AnalysisReport(
                id: 'rep-200-hist',
                snapshot: snap,
                analyzedAt: DateTime.utc(2026, 12, 1, 10, 0),
                findings: const [],
                limitations: const [],
                suggestedActions: const [],
              ),
            ),
          );

          final historyCtrl = HistoryController(repository: fakeRepo);
          Get.put<HistoryController>(historyCtrl);
          await tester.pumpWidget(wrapAt200Scale(const HistoryScreen()));
          await tester.pumpAndSettle();
          expect(find.text('1 saved report(s)'), findsOneWidget);
          expect(tester.takeException(), isNull);

          historyCtrl.enterSelectionMode();
          await tester.pumpAndSettle();
          expect(find.text('0 selected'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AccountScreen (authenticated w/ sync) and PrivacyScreen render without overflow at 200% scale',
        (tester) async {
          configureNarrow200Viewport(tester);

          final fakeAuth = FakeAuthRepository();
          final fakeRepo = FakeReportRepository();
          final testUser = AuthUser(
            id: 'uid-200-scale',
            email: 'dynamic.type.accessibility.user@trustcue.example',
            emailVerified: true,
            createdAt: DateTime.utc(2026, 11, 1),
          );
          final mockHttp = MockClient((request) async {
            if (request.url.path.contains('/api/v1/account/profile')) {
              return http.Response(
                '{"userId":"uid-200-scale","displayName":"Accessibility Reviewer","email":"dynamic.type.accessibility.user@trustcue.example","emailVerified":true,"createdAt":"2026-11-01T00:00:00Z","syncEnabled":true,"syncGeneration":1,"quotaRemainingToday":15}',
                200,
              );
            }
            return http.Response('{"error":"not_found"}', 404);
          });

          final accountApi = AccountApiClient(
            baseUrl: 'https://api.trustcue.test',
            httpClient: mockHttp,
            tokenProvider: () async => 'test-token',
          );
          final authCtrl = AuthController(
            authRepository: fakeAuth,
            accountApiClient: accountApi,
            reportRepository: fakeRepo,
          );
          fakeAuth.setStatus(AuthStatus.authenticated, user: testUser);
          await authCtrl.fetchProfile();

          Get.put<AuthRepository>(fakeAuth, permanent: true);
          Get.put<LocalReportRepository>(fakeRepo, permanent: true);
          Get.put<AuthController>(authCtrl, permanent: true);

          await tester.pumpWidget(
            wrapAt200Scale(
              const AccountScreen(),
              routes: {AppRoutes.home: (_) => const SizedBox.shrink()},
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sync Now'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final prefs = _StubRetentionPreferences();
          Get.put<PrivacyController>(
            PrivacyController(
              repository: fakeRepo,
              retentionService: RetentionService(
                preferences: prefs,
                repository: fakeRepo,
              ),
            ),
          );
          await tester.pumpWidget(wrapAt200Scale(const PrivacyScreen()));
          await tester.pumpAndSettle();
          expect(find.text('Keep indefinitely (Default)'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}
