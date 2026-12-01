import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/app/startup_screen.dart';
import 'package:trustcue_mobile/features/auth/data/services/secure_local_storage.dart';
import 'package:trustcue_mobile/features/export/data/services/export_storage_service.dart';
import 'package:trustcue_mobile/features/onboarding/data/onboarding_preferences.dart';
import 'package:trustcue_mobile/features/reports/data/services/retention_preferences.dart';
import 'package:trustcue_mobile/features/reports/domain/contracts/local_report_repository.dart';
import 'package:trustcue_mobile/features/reports/domain/models/retention_policy.dart';

import '../../reports/mocks/fake_report_repository.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> values = <String, String>{};
  bool throwOnRead = false;
  bool throwOnWrite = false;
  bool throwOnDelete = false;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) throw Exception('keystore unavailable');
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnWrite) throw Exception('keystore write error');
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnDelete) throw Exception('keystore delete error');
    values.remove(key);
  }
}

class _SpyExportStorageService implements ExportStorageService {
  int pruneCalls = 0;

  @override
  Future<int> pruneOldExports({
    Duration maxAge = const Duration(hours: 2),
  }) async {
    pruneCalls++;
    return 0;
  }

  @override
  Future<int> cleanupAllExports({
    bool force = false,
    Duration activeGraceDuration = Duration.zero,
  }) async => 0;

  @override
  Future<File> writePdfReport(Uint8List bytes, {DateTime? timestamp}) =>
      throw UnimplementedError();

  @override
  Future<File> writePlainTextReport(String content, {DateTime? timestamp}) =>
      throw UnimplementedError();

  @override
  void acquireLease(String filePath) {}

  @override
  void releaseLease(String filePath) {}

  @override
  bool isLeased(String filePath) => false;
}

class _StubOnboardingPreferences implements OnboardingPreferences {
  @override
  Future<Object?> readVersion() async => OnboardingPreferences.currentVersion;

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
  String resolveFrontendRoot() {
    final cwd = Directory.current.path;
    if (File(p.join(cwd, 'pubspec.yaml')).existsSync()) {
      return cwd;
    }
    return p.join(cwd, 'frontend');
  }

  group('Module 75: Local Data & Privacy Closeout Verification', () {
    test('AndroidManifest locks down backup, data extraction, and cleartext traffic', () {
      final root = resolveFrontendRoot();
      final manifestFile = File(
        p.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'),
      );
      expect(manifestFile.existsSync(), isTrue);

      final manifest = manifestFile.readAsStringSync();
      expect(manifest, contains('android:allowBackup="false"'));
      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
      expect(manifest, contains('android:usesCleartextTraffic="false"'));

      // Least-privilege permission check: only INTERNET declared in main manifest
      final permissionMatches = RegExp(
        r'<uses-permission\s+android:name="([^"]+)"',
      ).allMatches(manifest).map((m) => m.group(1)).toList();
      expect(
        permissionMatches,
        equals(<String>['android.permission.INTERNET']),
      );
    });

    test('Android backup_rules.xml and data_extraction_rules.xml exclude all local domains', () {
      final root = resolveFrontendRoot();
      final backupRulesFile = File(
        p.join(
          root,
          'android',
          'app',
          'src',
          'main',
          'res',
          'xml',
          'backup_rules.xml',
        ),
      );
      final extractionRulesFile = File(
        p.join(
          root,
          'android',
          'app',
          'src',
          'main',
          'res',
          'xml',
          'data_extraction_rules.xml',
        ),
      );

      expect(backupRulesFile.existsSync(), isTrue);
      expect(extractionRulesFile.existsSync(), isTrue);

      final backupXml = backupRulesFile.readAsStringSync();
      final extractionXml = extractionRulesFile.readAsStringSync();
      const domains = <String>[
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
      ];

      for (final domain in domains) {
        final excludeTag = '<exclude domain="$domain" path="."';
        expect(backupXml, contains(excludeTag));
        expect(
          RegExp(RegExp.escape(excludeTag)).allMatches(extractionXml).length,
          equals(2),
          reason:
              'Expected $domain excluded in both <cloud-backup> and <device-transfer>.',
        );
      }
      expect(extractionXml, contains('<cloud-backup'));
      expect(extractionXml, contains('<device-transfer>'));
    });

    test('SecureLocalStorage persists tokens inside FlutterSecureStorage and handles errors', () async {
      final fakeSecure = _InMemorySecureStorage();
      final storage = SecureLocalStorage(storage: fakeSecure);

      await storage.initialize();
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);

      await storage.persistSession('{"access_token":"synthetic-jwt-token"}');
      expect(fakeSecure.values['trustcue_secure_session'], isNotNull);
      expect(await storage.hasAccessToken(), isTrue);
      expect(
        await storage.accessToken(),
        equals('{"access_token":"synthetic-jwt-token"}'),
      );

      // Simulate storage read/write/delete error resilience
      fakeSecure.throwOnRead = true;
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);

      fakeSecure.throwOnRead = false;
      fakeSecure.throwOnDelete = true;
      await storage.removePersistedSession();
      expect(fakeSecure.values.containsKey('trustcue_secure_session'), isTrue);

      fakeSecure.throwOnDelete = false;
      await storage.removePersistedSession();
      expect(await storage.hasAccessToken(), isFalse);
    });

    testWidgets(
      'StartupScreen triggers background pruning for stale temporary exports',
      (tester) async {
        Get.testMode = true;
        Get.reset();

        final spyExport = _SpyExportStorageService();
        Get.put<LocalReportRepository>(FakeReportRepository(), permanent: true);
        Get.put<RetentionPreferences>(
          _StubRetentionPreferences(),
          permanent: true,
        );
        Get.put<ExportStorageService>(spyExport, permanent: true);

        await tester.pumpWidget(
          GetMaterialApp(
            initialRoute: AppRoutes.startup,
            getPages: [
              GetPage(
                name: AppRoutes.startup,
                page: () =>
                    StartupScreen(preferences: _StubOnboardingPreferences()),
              ),
              GetPage(
                name: AppRoutes.home,
                page: () => const Scaffold(body: Text('Home')),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(spyExport.pruneCalls, equals(1));
        Get.reset();
      },
    );
  });
}
