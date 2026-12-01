import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
import 'package:trustcue_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:trustcue_mobile/features/home/presentation/screens/home_screen.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/reviewed_text_result.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/input/presentation/controllers/input_text_controller.dart';
import 'package:trustcue_mobile/features/input/presentation/screens/input_text_screen.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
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

class _StubRetentionPreferences implements RetentionPreferences {
  @override
  Future<RetentionPolicy> getRetentionPolicy() async => RetentionPolicy.never;

  @override
  Future<void> setRetentionPolicy(RetentionPolicy policy) async {}
}

void main() {
  group('Module 76: TalkBack Screen-Reader & Semantics Accessibility Audit', () {
    setUp(() {
      Get.testMode = true;
      Get.reset();
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'HomeScreen satisfies labeledTapTargetGuideline and exposes section headers',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          Get.put<HomeController>(HomeController());
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const HomeScreen(title: 'TrustCue'),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          final headerNode = tester.getSemantics(
            find.text('Understand the signals.'),
          );
          expect(headerNode.flagsCollection.isHeader, isTrue);

          final pauseHeader = tester.getSemantics(
            find.text('Pause before you act.'),
          );
          expect(pauseHeader.flagsCollection.isHeader, isTrue);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'InputTextScreen announces prepared confirmation via liveRegion',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final ctrl = Get.put<InputTextController>(InputTextController());
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const InputTextScreen(),
            ),
          );
          await tester.pumpAndSettle();

          ctrl.textEditingController.text =
              'Urgent notice: verify your payment link immediately.';
          ctrl.prepareText();
          await tester.pumpAndSettle();

          final preparedFinder = find.text(
            'Text prepared on this device. It has not been analyzed or sent anywhere.',
          );
          expect(preparedFinder, findsOneWidget);
          final preparedSemantics = tester.getSemantics(preparedFinder);
          expect(preparedSemantics.flagsCollection.isLiveRegion, isTrue);

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'AnalysisResultsScreen marks outcome heading and satisfies tap labels',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final fakeRepo = FakeReportRepository();
          final registry = LocalRuleCatalog.createRegistry();
          final pipeline = LocalAnalysisPipeline(
            engine: LocalRuleEngine(registry: registry),
            synthesizer: LocalAssessmentSynthesizer(),
            registry: registry,
          );
          final snap = TextSnapshot(
            id: 'snap-a11y',
            text: 'URGENT verify your account immediately http://example.test',
            source: InputSource.messageText,
            createdAt: DateTime.utc(2026, 12, 1, 10, 0),
          );
          final reviewResult = ReviewedTextResult(
            snapshot: snap,
            sourceSnapshotId: 'src-a11y',
            sourceRevision: 'rev-a11y',
            reviewedAt: DateTime.utc(2026, 12, 1, 10, 0),
          );
          final ctrl = AnalysisResultsController(
            pipeline: pipeline,
            args: AnalysisResultsArgs(reviewResult: reviewResult),
            reportRepository: fakeRepo,
          );
          Get.put<AnalysisResultsController>(ctrl);

          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const AnalysisResultsScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final outcomeFinder = find.textContaining('on-device checks');
          expect(outcomeFinder, findsWidgets);
          final outcomeNode = tester.getSemantics(outcomeFinder.first);
          expect(outcomeNode.flagsCollection.isHeader, isTrue);

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'HistoryScreen exposes liveRegion count and labeled selection checkboxes',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final fakeRepo = FakeReportRepository();
          final snap = TextSnapshot(
            id: 'snap-h-a11y',
            text: 'Suspicious invoice notice',
            source: InputSource.messageText,
            createdAt: DateTime.utc(2026, 12, 1, 9, 0),
          );
          await fakeRepo.saveReport(
            SavedReport(
              id: 'rep-h-a11y',
              snapshot: snap,
              analyzedAt: DateTime.utc(2026, 12, 1, 9, 0),
              savedAt: DateTime.utc(2026, 12, 1, 9, 0),
              localReport: AnalysisReport(
                id: 'rep-h-a11y',
                snapshot: snap,
                analyzedAt: DateTime.utc(2026, 12, 1, 9, 0),
                findings: const [],
                limitations: const [],
                suggestedActions: const [],
              ),
            ),
          );

          final ctrl = HistoryController(repository: fakeRepo);
          Get.put<HistoryController>(ctrl);

          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const HistoryScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final countNode = tester.getSemantics(find.text('1 saved report(s)'));
          expect(countNode.flagsCollection.isLiveRegion, isTrue);

          ctrl.enterSelectionMode();
          await tester.pumpAndSettle();

          final selectedCountNode = tester.getSemantics(
            find.text('0 selected'),
          );
          expect(selectedCountNode.flagsCollection.isLiveRegion, isTrue);

          final checkboxFinder = find.bySemanticsLabel(
            RegExp('Select report saved'),
          );
          expect(checkboxFinder, findsOneWidget);
          final checkboxNode = tester.getSemantics(checkboxFinder);
          expect(checkboxNode.label, contains('Select report saved'));
          await tester.tap(checkboxFinder);
          await tester.pumpAndSettle();
          expect(ctrl.selectedIds.length, equals(1));

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'AccountScreen and PrivacyScreen satisfy labeledTapTargetGuideline and expose semantics',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final fakeAuth = FakeAuthRepository();
          final fakeRepo = FakeReportRepository();
          final mockHttp = MockClient(
            (_) async => http.Response('{"error":"not_found"}', 404),
          );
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
          final testUser = AuthUser(
            id: 'uid-a11y',
            email: 'very.long.accessibility.address@trustcue.example',
            emailVerified: true,
            createdAt: DateTime.utc(2026, 11, 1),
          );
          fakeAuth.setStatus(AuthStatus.authenticated, user: testUser);

          Get.put<AuthRepository>(fakeAuth, permanent: true);
          Get.put<LocalReportRepository>(fakeRepo, permanent: true);
          Get.put<AuthController>(authCtrl, permanent: true);

          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const AccountScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final headerNode = tester.getSemantics(find.text('Your Account'));
          expect(headerNode.flagsCollection.isHeader, isTrue);
          expect(find.bySemanticsLabel('Profile avatar'), findsOneWidget);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          final prefs = _StubRetentionPreferences();
          final privacyCtrl = PrivacyController(
            repository: fakeRepo,
            retentionService: RetentionService(
              preferences: prefs,
              repository: fakeRepo,
            ),
          );
          Get.put<PrivacyController>(privacyCtrl);

          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.lightTheme,
              home: const PrivacyScreen(),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
