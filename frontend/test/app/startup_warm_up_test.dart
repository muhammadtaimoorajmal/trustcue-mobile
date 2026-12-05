import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/startup_screen.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';

class _PendingPrefs implements OnboardingPreferences {
  final Completer<Object?> completer = Completer<Object?>();

  @override
  Future<Object?> readVersion() => completer.future;

  @override
  Future<void> saveVersion(int version) async {}
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });
  tearDown(Get.reset);

  Widget wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: child,
    ),
  );

  testWidgets('splash fires the injected warm-up once and never blocks', (
    tester,
  ) async {
    var calls = 0;
    final hang = Completer<void>();
    final prefs = _PendingPrefs();
    await tester.pumpWidget(
      wrap(
        StartupScreen(
          preferences: prefs,
          warmUpBackend: () {
            calls++;
            return hang.future;
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(calls, 1);
    expect(find.text('TrustCue'), findsOneWidget);
    expect(find.text('Understand the signals.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    prefs.completer.complete(OnboardingPreferences.currentVersion);
    await tester.pump();
    hang.complete();
  });

  testWidgets('a failing warm-up is swallowed silently', (tester) async {
    final prefs = _PendingPrefs();
    await tester.pumpWidget(
      wrap(
        StartupScreen(
          preferences: prefs,
          warmUpBackend: () async => throw StateError('offline'),
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Understand the signals.'), findsOneWidget);

    prefs.completer.complete(OnboardingPreferences.currentVersion);
    await tester.pump();
  });
}
