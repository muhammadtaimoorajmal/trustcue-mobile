import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/trustcue_app.dart';
import 'package:trustcue_mobile/core/theme/app_colors.dart';
import 'package:trustcue_mobile/core/theme/app_semantic_colors.dart';
import 'package:trustcue_mobile/core/theme/app_theme.dart';
import 'package:trustcue_mobile/features/auth/domain/contracts/auth_repository.dart';
import 'package:trustcue_mobile/features/auth/presentation/bindings/auth_binding.dart';
import 'package:trustcue_mobile/features/auth/presentation/screens/account_screen.dart';
import 'package:trustcue_mobile/features/home/presentation/controllers/home_controller.dart';
import 'package:trustcue_mobile/features/home/presentation/screens/home_screen.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/review_input.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/input/presentation/controllers/input_review_controller.dart';
import 'package:trustcue_mobile/features/input/presentation/screens/input_review_screen.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';

import '../features/auth/mocks/fake_auth_repository.dart';

class _PendingOnboardingPreferences implements OnboardingPreferences {
  final Completer<Object?> completer = Completer<Object?>();

  @override
  Future<Object?> readVersion() => completer.future;

  @override
  Future<void> saveVersion(int version) async {}
}

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Module 78: High-Contrast Themes, Touch Targets & Visual Redaction Tool', () {
    setUp(() {
      Get.testMode = true;
      Get.reset();
    });

    tearDown(() {
      Get.reset();
    });

    test('High-contrast light and dark themes satisfy WCAG AAA (>= 7.0:1)', () {
      for (final theme in [
        AppTheme.highContrastLightTheme,
        AppTheme.highContrastDarkTheme,
      ]) {
        final scheme = theme.colorScheme;
        final semantic = theme.extension<AppSemanticColors>()!;
        final cardBg = theme.cardTheme.color!;

        expect(
          _contrastRatio(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          _contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          _contrastRatio(theme.textTheme.bodyMedium!.color!, cardBg),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          _contrastRatio(scheme.onError, scheme.error),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          _contrastRatio(semantic.successForeground, semantic.success),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          _contrastRatio(semantic.cautionForeground, semantic.caution),
          greaterThanOrEqualTo(7.0),
        );

        final shape = theme.cardTheme.shape! as RoundedRectangleBorder;
        expect(shape.side.width, equals(1.5));
        expect(shape.side.color, equals(semantic.border));
      }
    });

    testWidgets(
      'TrustCueApp wires highContrastTheme and highContrastDarkTheme',
      (tester) async {
        final prefs = _PendingOnboardingPreferences();
        final app = TrustCueApp(
          preferences: prefs,
          authRepository: FakeAuthRepository(),
        );
        await tester.pumpWidget(
          Builder(
            builder: (context) => MediaQuery(
              data: const MediaQueryData(highContrast: true),
              child: app,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        final getMaterialApp = tester.widget<GetMaterialApp>(
          find.byType(GetMaterialApp),
        );
        expect(
          getMaterialApp.highContrastTheme?.colorScheme.primary,
          equals(AppColors.highContrastPrimaryLight),
        );
        expect(
          getMaterialApp.highContrastDarkTheme?.colorScheme.primary,
          equals(AppColors.highContrastPrimaryDark),
        );

        // Pump past StartupScreen's 10s failsafe timer cleanly before teardown.
        prefs.completer.complete(1);
        await tester.pump(const Duration(seconds: 11));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'HomeScreen, AccountScreen, and InputReviewScreen pass androidTapTargetGuideline under high contrast',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          // 1. HomeScreen
          Get.put<HomeController>(HomeController());
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.highContrastLightTheme,
              home: const HomeScreen(title: 'TrustCue'),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          // 2. AccountScreen
          Get.reset();
          Get.testMode = true;
          Get.put<AuthRepository>(FakeAuthRepository());
          AuthBinding().dependencies();
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.highContrastDarkTheme,
              home: const AccountScreen(),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

          // 3. InputReviewScreen
          Get.reset();
          Get.testMode = true;
          final snapshot = TextSnapshot(
            id: 'snap-hc-1',
            text: 'Urgent verify at support@example.com with code 842910',
            source: InputSource.messageText,
            createdAt: DateTime.utc(2026, 12, 2),
          );
          Get.put<InputReviewController>(
            InputReviewController(
              reviewInput: ReviewInput(
                snapshot: snapshot,
                sourceRevision: 'rev-1',
              ),
            ),
          );
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              theme: AppTheme.highContrastLightTheme,
              home: const InputReviewScreen(),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'Visual Redaction Span Tool redacts selected text, updates span badges, and highlights preview tokens',
      (tester) async {
        const initialMessage =
            'Send account PIN 9988 to alerts@bank-example.com immediately.';
        final snapshot = TextSnapshot(
          id: 'snap-redact-1',
          text: initialMessage,
          source: InputSource.messageText,
          createdAt: DateTime.utc(2026, 12, 2),
        );
        final controller = Get.put<InputReviewController>(
          InputReviewController(
            reviewInput: ReviewInput(
              snapshot: snapshot,
              sourceRevision: 'rev-1',
            ),
          ),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            theme: AppTheme.highContrastLightTheme,
            home: const InputReviewScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Confirm initial detected candidate exists and manual redact button is disabled
        expect(controller.hasDetected.value, isTrue);
        expect(controller.hasTextSelection.value, isFalse);

        // Select "9988" without changing text -> must NOT wipe detected candidates
        final pinStart = initialMessage.indexOf('9988');
        controller.textEditingController.selection = TextSelection(
          baseOffset: pinStart,
          extentOffset: pinStart + 4,
        );
        await tester.pumpAndSettle();

        expect(controller.hasTextSelection.value, isTrue);
        expect(controller.hasDetected.value, isTrue);

        // Tap 'Redact selection' toolbar action
        final redactButtonFinder = find.text('Redact selection');
        await tester.ensureVisible(redactButtonFinder);
        await tester.tap(redactButtonFinder);
        await tester.pumpAndSettle();

        expect(controller.manualRedactionCount.value, equals(1));
        expect(
          controller.textEditingController.text,
          contains('Send account PIN [REDACTED] to alerts@bank-example.com'),
        );
        expect(find.text('1 redacted span'), findsOneWidget);

        // Also select the auto-detected email candidate to verify combined span highlighting
        final selectAllFinder = find.text('Select all');
        await tester.ensureVisible(selectAllFinder);
        await tester.tap(selectAllFinder);
        await tester.pumpAndSettle();

        expect(find.text('2 redacted spans'), findsOneWidget);
        expect(controller.previewText.value, contains('[REDACTED]'));
        expect(controller.previewText.value, contains('[EMAIL]'));

        // Verify highlighted TextSpan runs inside SelectableText.rich preview
        final previewWidget = tester.widget<SelectableText>(
          find.byType(SelectableText),
        );
        final rootSpan = previewWidget.textSpan!;
        final highlightedTokens = rootSpan.children!
            .whereType<TextSpan>()
            .where((span) => span.style?.backgroundColor != null)
            .map((span) => span.text)
            .toList();
        expect(highlightedTokens, equals(['[REDACTED]', '[EMAIL]']));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
