import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/app/trustcue_app.dart';
import 'package:trustcue_mobile/core/theme/app_theme.dart';
import 'package:trustcue_mobile/features/auth/domain/contracts/auth_repository.dart';
import 'package:trustcue_mobile/features/auth/domain/models/auth_state.dart';
import 'package:trustcue_mobile/features/auth/domain/models/auth_user.dart';
import 'package:trustcue_mobile/features/auth/domain/models/user_profile.dart';
import 'package:trustcue_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:trustcue_mobile/features/auth/presentation/screens/account_screen.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/review_input.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/input/presentation/controllers/input_review_controller.dart';
import 'package:trustcue_mobile/features/input/presentation/screens/input_review_screen.dart';
import 'package:trustcue_mobile/features/localization/data/services/localization_service.dart';
import 'package:trustcue_mobile/features/localization/domain/models/app_language.dart';
import 'package:trustcue_mobile/features/localization/presentation/controllers/localization_controller.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:trustcue_mobile/features/localization/presentation/widgets/language_selector_dialog.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';

import '../features/auth/mocks/fake_auth_repository.dart';

class _CompletedOnboardingPrefs implements OnboardingPreferences {
  @override
  Future<Object?> readVersion() async => 1;

  @override
  Future<void> saveVersion(int version) async {}
}

void main() {
  group('Module 79: English & Urdu Bilingual Localization + BiDi Fidelity', () {
    setUp(() {
      Get.testMode = true;
      Get.reset();
    });

    tearDown(() {
      Get.reset();
    });

    test('LocalizationController restores saved Urdu locale on init', () async {
      SharedPreferences.setMockInitialValues({
        LocalizationService.prefKey: AppLanguage.urdu.code,
      });
      final prefs = await SharedPreferences.getInstance();
      final service = LocalizationService(preferences: prefs);
      final controller = LocalizationController(service: service);

      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.activeLanguage, equals(AppLanguage.urdu));
      expect(controller.isRtl.value, isTrue);
      expect(controller.activeLocale, equals(const Locale('ur', 'PK')));
      expect(Get.locale, equals(const Locale('ur', 'PK')));
    });

    testWidgets(
      'LanguageSelectorDialog offers strictly 2 languages and switches TrustCueApp live between English and Urdu without resetting on rebuilds',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final viewportBottomInset = ValueNotifier<double>(0.0);

        await tester.pumpWidget(
          ValueListenableBuilder<double>(
            valueListenable: viewportBottomInset,
            builder: (context, bottomInset, _) => MediaQuery(
              data: MediaQueryData(
                size: const Size(400, 800),
                viewInsets: EdgeInsets.only(bottom: bottomInset),
              ),
              child: TrustCueApp(
                initialRoute: AppRoutes.home,
                preferences: _CompletedOnboardingPrefs(),
                authRepository: FakeAuthRepository(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Starts cleanly in English (LTR)
        expect(find.text('Understand the signals.'), findsOneWidget);
        expect(find.text('Message text'), findsOneWidget);
        expect(
          Directionality.of(
            tester.element(find.text('Understand the signals.')),
          ),
          equals(TextDirection.ltr),
        );

        // 2. Open language selector via AppBar translate icon -> strictly 2 languages shown
        await tester.tap(find.byIcon(Icons.translate));
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSelectorDialog), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Urdu (اردو)'), findsOneWidget);
        expect(find.text('System default'), findsNothing);

        // 3. Switch to Urdu -> verify live translation & RTL direction
        await tester.tap(find.text('Urdu (اردو)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('بند کریں'));
        await tester.pumpAndSettle();

        expect(find.text('اشاروں کو سمجھیں۔'), findsOneWidget);
        expect(find.text('پیغام کا متن'), findsOneWidget);
        expect(find.text('اسکرین شاٹ'), findsOneWidget);
        expect(find.text('لنک یا کیو آر کوڈ'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('اشاروں کو سمجھیں۔'))),
          equals(TextDirection.rtl),
        );

        // 4. Simulate MediaQuery rebuild (keyboard opening) -> MUST stay Urdu!
        viewportBottomInset.value = 280.0;
        await tester.pumpAndSettle();
        expect(find.text('اشاروں کو سمجھیں۔'), findsOneWidget);

        // 5. Switch back to English cleanly
        await tester.tap(find.byIcon(Icons.translate));
        await tester.pumpAndSettle();
        await tester.tap(find.text('English (انگریزی)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        expect(find.text('Understand the signals.'), findsOneWidget);
        expect(
          Directionality.of(
            tester.element(find.text('Understand the signals.')),
          ),
          equals(TextDirection.ltr),
        );
      },
    );

    testWidgets(
      'AccountScreen & InputReviewScreen preserve RTL chrome and LTR BiDi technical tokens in Urdu',
      (tester) async {
        final fakeUser = AuthUser(
          id: 'user-bidi-999',
          email: 'user@trustcue.test',
          emailVerified: true,
          createdAt: DateTime.utc(2026, 12, 2),
        );
        final fakeAuth = FakeAuthRepository(
          initialStatus: AuthStatus.authenticated,
          initialUser: fakeUser,
        );
        Get.put<AuthRepository>(fakeAuth);
        final authCtrl = Get.put<AuthController>(
          AuthController(authRepository: fakeAuth),
        );
        authCtrl.status.value = AuthStatus.authenticated;
        authCtrl.user.value = fakeUser;
        authCtrl.profile.value = UserProfile(
          userId: fakeUser.id,
          displayName: 'Bilal K.',
          email: fakeUser.email,
          emailVerified: true,
          createdAt: DateTime.utc(2026, 12, 2),
          syncEnabled: false,
          quotaRemainingToday: 15,
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('ur', 'PK'),
            fallbackLocale: const Locale('en', 'US'),
            supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            home: const AccountScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('آپ کا اکاؤنٹ'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('آپ کا اکاؤنٹ'))),
          equals(TextDirection.rtl),
        );
        expect(
          Directionality.of(tester.element(find.text('user@trustcue.test'))),
          equals(TextDirection.ltr),
        );
        expect(
          Directionality.of(tester.element(find.text('user-bidi-999'))),
          equals(TextDirection.ltr),
        );
      },
    );

    testWidgets(
      'InputReviewScreen renders Urdu RTL chrome while isolating English preview excerpt LTR',
      (tester) async {
        final snap = TextSnapshot(
          id: 'snap-ur-1',
          text: 'Send PIN 1122 to test@example.com now.',
          source: InputSource.messageText,
          createdAt: DateTime.utc(2026, 12, 2),
        );
        Get.put<InputReviewController>(
          InputReviewController(
            reviewInput: ReviewInput(snapshot: snap, sourceRevision: 'rev-1'),
          ),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('ur', 'PK'),
            fallbackLocale: const Locale('en', 'US'),
            supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            home: const InputReviewScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('متن کا جائزہ'), findsOneWidget);
        expect(find.text('حتمی متن کا پیش نظارہ'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(SelectableText))),
          equals(TextDirection.ltr),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
