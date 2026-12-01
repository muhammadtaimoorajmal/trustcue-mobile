import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/analysis_report.dart';
import 'package:trustcue_mobile/features/auth/data/services/account_api_client.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/reports/data/services/report_sync_service.dart';
import 'package:trustcue_mobile/features/reports/data/services/sync_api_client.dart';
import 'package:trustcue_mobile/features/reports/domain/models/saved_report.dart';

import '../../mocks/fake_report_repository.dart';

void main() {
  late FakeReportRepository repository;

  setUp(() {
    repository = FakeReportRepository();
  });

  SavedReport makeReport({
    required String id,
    required String accountId,
    required String text,
  }) {
    final snap = TextSnapshot(
      id: 'snap-$id',
      text: text,
      source: InputSource.messageText,
      createdAt: DateTime.utc(2026, 10, 16),
    );

    final localReport = AnalysisReport(
      id: id,
      snapshot: snap,
      analyzedAt: DateTime.utc(2026, 10, 16),
      findings: const [],
      limitations: const [],
      suggestedActions: const [],
    );

    return SavedReport(
      id: id,
      schemaVersion: 1,
      snapshot: snap,
      accountId: accountId,
      analyzedAt: DateTime.utc(2026, 10, 16),
      savedAt: DateTime.utc(2026, 10, 16),
      localReport: localReport,
    );
  }

  group('ReportSyncService Tests', () {
    test('synchronize does nothing when syncEnabled is false', () async {
      final syncClient = SyncApiClient(tokenProvider: () async => 'token');
      final accountClient = AccountApiClient(
        tokenProvider: () async => 'token',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      final result = await service.synchronize(
        accountId: 'usr-123',
        syncEnabled: false,
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.pushedCount, equals(0));
      expect(result.valueOrNull?.message, contains('Cloud sync is disabled'));
    });

    test(
      'synchronize pushes pending reports and updates sync metadata',
      () async {
        await repository.saveReport(
          makeReport(
            id: 'rep-local-1',
            accountId: 'usr-123',
            text: 'Scam text 1',
          ),
        );
        await repository.saveReport(
          makeReport(
            id: 'rep-local-2',
            accountId: 'usr-123',
            text: 'Scam text 2',
          ),
        );

        final mockHttp = MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/sync/reports') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final list = body['reports'] as List;
            expect(list.length, equals(2));

            return http.Response(
              jsonEncode({
                'status': 'success',
                'acceptedCount': 2,
                'rejectedCount': 0,
                'serverTimestamp': '2026-10-16T12:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          if (request.method == 'GET' &&
              request.url.path == '/api/v1/sync/reports') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [],
                'hasMore': false,
                'serverTimestamp': '2026-10-16T12:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          return http.Response('Not found', 404);
        });

        final syncClient = SyncApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        );
        final accountClient = AccountApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        );

        final service = ReportSyncService(
          repository: repository,
          syncApiClient: syncClient,
          accountApiClient: accountClient,
        );

        final syncResult = await service.synchronize(
          accountId: 'usr-123',
          syncEnabled: true,
        );

        expect(syncResult.isSuccess, isTrue);
        expect(syncResult.valueOrNull?.pushedCount, equals(2));
        expect(repository.syncedReportIds.contains('rep-local-1'), isTrue);
        expect(repository.syncedReportIds.contains('rep-local-2'), isTrue);
      },
    );

    test('synchronize applies remote deletion tombstones', () async {
      await repository.saveReport(
        makeReport(
          id: 'rep-to-delete',
          accountId: 'usr-123',
          text: 'Delete me',
        ),
      );

      final mockHttp = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'acceptedCount': 1,
              'rejectedCount': 0,
              'serverTimestamp': '2026-10-16T12:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'reports': [
                {
                  'id': 'cloud-tomb-1',
                  'userId': 'usr-123',
                  'clientReportId': 'rep-to-delete',
                  'snapshotId': 'snap-rep-to-delete',
                  'schemaVersion': 1,
                  'revision': 1,
                  'reportPayload': {
                    'formatVersion': 1,
                    'outcomeState': 'deleted',
                  },
                  'isDeleted': true,
                  'deletedAt': '2026-10-16T12:00:00Z',
                  'clientUpdatedAt': '2026-10-16T12:00:00Z',
                  'createdAt': '2026-10-16T12:00:00Z',
                  'updatedAt': '2026-10-16T12:00:00Z',
                },
              ],
              'hasMore': false,
              'serverTimestamp': '2026-10-16T12:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('Not found', 404);
      });

      final syncClient = SyncApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );
      final accountClient = AccountApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      final syncResult = await service.synchronize(
        accountId: 'usr-123',
        syncEnabled: true,
      );

      expect(syncResult.isSuccess, isTrue);
      expect(syncResult.valueOrNull?.tombstonesApplied, equals(1));

      // Local report was deleted by remote tombstone
      final checkReport = await repository.getReportById('rep-to-delete');
      expect(checkReport.valueOrNull, isNull);
    });

    test('purgeCloudBackups invokes API client and clears metadata', () async {
      final mockHttp = MockClient((request) async {
        expect(request.method, equals('DELETE'));
        return http.Response(
          jsonEncode({
            'status': 'success',
            'purgedCount': 3,
            'message': 'Purged',
            'serverTimestamp': '2026-10-16T12:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final syncClient = SyncApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );
      final accountClient = AccountApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      repository.syncedReportIds.addAll(['rep-1', 'rep-2']);

      final purgeResult = await service.purgeCloudBackups(accountId: 'usr-123');
      expect(purgeResult.isSuccess, isTrue);
      expect(purgeResult.valueOrNull, equals(3));
      expect(repository.syncedReportIds, isEmpty);
    });

    test('synchronize prevents concurrent overlapping cycles', () async {
      final completer = Completer<http.Response>();
      final mockHttp = MockClient((request) async {
        return completer.future;
      });

      final syncClient = SyncApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );
      final accountClient = AccountApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      // Start first sync
      final firstSync = service.synchronize(
        accountId: 'usr-123',
        syncEnabled: true,
      );

      expect(service.isSyncing, isTrue);

      // Attempt second sync concurrently
      final secondSync = await service.synchronize(
        accountId: 'usr-123',
        syncEnabled: true,
      );

      expect(secondSync.isFailure, isTrue);
      expect(
        secondSync.failureOrNull?.message,
        contains('already in progress'),
      );

      // Complete first sync
      completer.complete(
        http.Response(
          jsonEncode({
            'status': 'success',
            'records': [],
            'tombstones': [],
            'serverTimestamp': '2026-10-16T12:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );

      final firstResult = await firstSync;
      expect(firstResult.isSuccess, isTrue);
      expect(service.isSyncing, isFalse);
    });

    test('synchronize pushes pending local tombstones with cautious outcomeState and matching syncGeneration', () async {
      // Record a tombstone locally
      repository.pendingTombstoneIds.add('rep-tomb-test');

      final mockHttp = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/sync/reports') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final list = body['reports'] as List;
          expect(list.length, equals(1));
          final tomb = list[0] as Map<String, dynamic>;
          expect(tomb['clientReportId'], equals('rep-tomb-test'));
          expect(tomb['isDeleted'], isTrue);
          expect(tomb['syncGeneration'], equals(3));
          expect(tomb['reportPayload']['outcomeState'], equals('cautious'));

          return http.Response(
            jsonEncode({
              'status': 'success',
              'acceptedCount': 1,
              'rejectedCount': 0,
              'serverTimestamp': '2026-10-18T12:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.method == 'GET' &&
            request.url.path == '/api/v1/sync/reports') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'reports': [],
              'hasMore': false,
              'serverTimestamp': '2026-10-18T12:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('Not found', 404);
      });

      final syncClient = SyncApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );
      final accountClient = AccountApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      final syncResult = await service.synchronize(
        accountId: 'usr-123',
        syncEnabled: true,
        syncGeneration: 3,
      );

      expect(syncResult.isSuccess, isTrue);
      expect(syncResult.valueOrNull?.pushedCount, equals(1));
      // Tombstone cleared locally
      final remainingTombstones = await repository.getPendingTombstones(
        'usr-123',
      );
      expect(remainingTombstones.valueOrNull, isEmpty);
    });

    test(
      'pulls active report summaries on secondary client and applies them',
      () async {
        final mockHttp = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/sync/reports') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [
                  {
                    'id': 'syn-1',
                    'clientReportId': 'rep-pulled-1',
                    'snapshotId': 'snap-pulled-1',
                    'schemaVersion': 1,
                    'revision': 1,
                    'syncGeneration': 1,
                    'reportPayload': {
                      'formatVersion': 1,
                      'outcomeState': 'indicatorsDetected',
                      'hasAiAnalysis': false,
                      'indicatorCount': 2,
                      'categories': ['urgency'],
                      'source': 'messageText',
                    },
                    'isDeleted': false,
                    'clientUpdatedAt': '2026-11-03T10:00:00Z',
                    'createdAt': '2026-11-03T10:00:00Z',
                    'updatedAt': '2026-11-03T10:00:00Z',
                  },
                ],
                'hasMore': false,
                'serverTimestamp': '2026-11-03T10:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('Not found', 404);
        });

        final syncClient = SyncApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        );
        final accountClient = AccountApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        );

        final service = ReportSyncService(
          repository: repository,
          syncApiClient: syncClient,
          accountApiClient: accountClient,
        );

        final syncResult = await service.synchronize(
          accountId: 'usr-client-b',
          syncEnabled: true,
        );

        expect(syncResult.isSuccess, isTrue);
        expect(syncResult.valueOrNull?.pulledCount, equals(1));

        final restored = (await repository.getReportById(
          'rep-pulled-1',
          accountId: 'usr-client-b',
        )).valueOrNull;
        expect(restored, isNotNull);
        expect(restored!.id, equals('rep-pulled-1'));
        expect(restored.snapshot.text, isEmpty);
      },
    );

    test('paginates pull when hasMore is true across multiple pages', () async {
      int getCount = 0;
      final mockHttp = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/sync/reports') {
          getCount++;
          if (getCount == 1) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [
                  {
                    'id': 'syn-p1',
                    'clientReportId': 'rep-page-1',
                    'snapshotId': 'snap-page-1',
                    'schemaVersion': 1,
                    'revision': 1,
                    'syncGeneration': 1,
                    'reportPayload': {
                      'formatVersion': 1,
                      'outcomeState': 'noIndicatorsMatched',
                      'hasAiAnalysis': false,
                      'indicatorCount': 0,
                      'categories': [],
                      'source': 'messageText',
                    },
                    'isDeleted': false,
                    'clientUpdatedAt': '2026-11-03T10:00:00Z',
                    'createdAt': '2026-11-03T10:00:00Z',
                    'updatedAt': '2026-11-03T10:00:00Z',
                  },
                ],
                'nextCursor': 'cursor-page-2',
                'hasMore': true,
                'serverTimestamp': '2026-11-03T10:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          } else {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [
                  {
                    'id': 'syn-p2',
                    'clientReportId': 'rep-page-2',
                    'snapshotId': 'snap-page-2',
                    'schemaVersion': 1,
                    'revision': 1,
                    'syncGeneration': 1,
                    'reportPayload': {
                      'formatVersion': 1,
                      'outcomeState': 'noIndicatorsMatched',
                      'hasAiAnalysis': false,
                      'indicatorCount': 0,
                      'categories': [],
                      'source': 'messageText',
                    },
                    'isDeleted': false,
                    'clientUpdatedAt': '2026-11-03T10:05:00Z',
                    'createdAt': '2026-11-03T10:05:00Z',
                    'updatedAt': '2026-11-03T10:05:00Z',
                  },
                ],
                'nextCursor': null,
                'hasMore': false,
                'serverTimestamp': '2026-11-03T10:05:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
        }
        return http.Response('Not found', 404);
      });

      final syncClient = SyncApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );
      final accountClient = AccountApiClient(
        baseUrl: 'http://localhost:8000',
        httpClient: mockHttp,
        tokenProvider: () async => 'token-123',
      );

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: syncClient,
        accountApiClient: accountClient,
      );

      final syncResult = await service.synchronize(
        accountId: 'usr-paginate',
        syncEnabled: true,
      );

      expect(syncResult.isSuccess, isTrue);
      expect(getCount, equals(2));
      expect(syncResult.valueOrNull?.pulledCount, equals(2));
      expect(
        (await repository.getReportById(
          'rep-page-1',
          accountId: 'usr-paginate',
        )).valueOrNull,
        isNotNull,
      );
      expect(
        (await repository.getReportById(
          'rep-page-2',
          accountId: 'usr-paginate',
        )).valueOrNull,
        isNotNull,
      );
    });

    test('setCloudSyncEnabled(false, purgeCloud: true) aborts and fails when purge fails', () async {
      bool patchCalled = false;
      final mockHttp = MockClient((request) async {
        if (request.method == 'DELETE' &&
            request.url.path == '/api/v1/sync/reports') {
          return http.Response(
            jsonEncode({
              'error': {'code': 'database_error'},
            }),
            503,
          );
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/v1/account/profile') {
          patchCalled = true;
          return http.Response('{}', 200);
        }
        return http.Response('Not found', 404);
      });

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: SyncApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
        accountApiClient: AccountApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
      );

      final res = await service.setCloudSyncEnabled(
        enabled: false,
        purgeCloud: true,
        accountId: 'usr-purge-fail',
      );

      expect(res.isFailure, isTrue);
      expect(patchCalled, isFalse);
    });

    test('setCloudSyncEnabled(true) passes bumped server syncGeneration to initial synchronize', () async {
      await repository.saveReport(
        makeReport(
          id: 'rep-gen2',
          accountId: 'usr-gen2',
          text: 'Suspicious bank text',
        ),
      );

      int? pushedGeneration;
      final mockHttp = MockClient((request) async {
        if (request.method == 'PATCH' &&
            request.url.path == '/api/v1/account/profile') {
          return http.Response(
            jsonEncode({
              'userId': 'usr-gen2',
              'email': 'gen2@test.com',
              'emailVerified': true,
              'createdAt': '2026-11-01T00:00:00Z',
              'syncEnabled': true,
              'syncGeneration': 2,
              'quotaRemainingToday': 15,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/sync/reports') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final items = body['reports'] as List;
          pushedGeneration =
              (items.first as Map<String, dynamic>)['syncGeneration'] as int?;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'acceptedCount': items.length,
              'syncedReportIds': ['rep-gen2'],
              'serverTimestamp': '2026-12-01T00:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/sync/reports') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'reports': [],
              'hasMore': false,
              'serverTimestamp': '2026-12-01T00:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: SyncApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
        accountApiClient: AccountApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
      );

      final res = await service.setCloudSyncEnabled(
        enabled: true,
        accountId: 'usr-gen2',
      );

      expect(res.isSuccess, isTrue);
      expect(pushedGeneration, equals(2));
    });

    test('account switch or resetSessionState clears pull cursor so account B gets full history', () async {
      final seenSinceParams = <String?>[];
      final mockHttp = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/sync/reports') {
          seenSinceParams.add(request.url.queryParameters['since']);
          return http.Response(
            jsonEncode({
              'status': 'success',
              'reports': [],
              'hasMore': false,
              'serverTimestamp': '2026-12-01T01:00:00Z',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final service = ReportSyncService(
        repository: repository,
        syncApiClient: SyncApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
        accountApiClient: AccountApiClient(
          baseUrl: 'http://localhost:8000',
          httpClient: mockHttp,
          tokenProvider: () async => 'token-123',
        ),
      );

      await service.synchronize(accountId: 'usr-A', syncEnabled: true);
      expect(service.lastSyncTime, isNotNull);

      await service.synchronize(accountId: 'usr-B', syncEnabled: true);
      expect(seenSinceParams.length, equals(2));
      expect(seenSinceParams[0], isNull);
      expect(seenSinceParams[1], isNull);

      service.resetSessionState();
      expect(service.lastSyncTime, isNull);
    });

    test(
      'setCloudSyncEnabled(false, purgeCloud: true) aborts and fails when purge fails',
      () async {
        bool patchCalled = false;
        final mockHttp = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/v1/sync/reports') {
            return http.Response(
              jsonEncode({'error': {'code': 'database_error'}}),
              503,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path == '/api/v1/account/profile') {
            patchCalled = true;
            return http.Response('{}', 200);
          }
          return http.Response('Not found', 404);
        });

        final service = ReportSyncService(
          repository: repository,
          syncApiClient: SyncApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
          accountApiClient: AccountApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
        );

        final res = await service.setCloudSyncEnabled(
          enabled: false,
          purgeCloud: true,
          accountId: 'usr-purge-fail',
        );

        expect(res.isFailure, isTrue);
        expect(patchCalled, isFalse);
      },
    );

    test(
      'setCloudSyncEnabled(true) passes bumped server syncGeneration to initial synchronize',
      () async {
        await repository.saveReport(
          makeReport(
            id: 'rep-gen2',
            accountId: 'usr-gen2',
            text: 'Suspicious bank text',
          ),
        );

        int? pushedGeneration;
        final mockHttp = MockClient((request) async {
          if (request.method == 'PATCH' &&
              request.url.path == '/api/v1/account/profile') {
            return http.Response(
              jsonEncode({
                'userId': 'usr-gen2',
                'email': 'gen2@test.com',
                'emailVerified': true,
                'createdAt': '2026-11-01T00:00:00Z',
                'syncEnabled': true,
                'syncGeneration': 2,
                'quotaRemainingToday': 15,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/sync/reports') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final items = body['reports'] as List;
            pushedGeneration =
                (items.first as Map<String, dynamic>)['syncGeneration'] as int?;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'acceptedCount': items.length,
                'syncedReportIds': ['rep-gen2'],
                'serverTimestamp': '2026-12-01T00:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/sync/reports') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [],
                'hasMore': false,
                'serverTimestamp': '2026-12-01T00:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('Not found', 404);
        });

        final service = ReportSyncService(
          repository: repository,
          syncApiClient: SyncApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
          accountApiClient: AccountApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
        );

        final res = await service.setCloudSyncEnabled(
          enabled: true,
          accountId: 'usr-gen2',
        );

        expect(res.isSuccess, isTrue);
        expect(pushedGeneration, equals(2));
      },
    );

    test(
      'account switch or resetSessionState clears pull cursor so account B gets full history',
      () async {
        final seenSinceParams = <String?>[];
        final mockHttp = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/sync/reports') {
            seenSinceParams.add(request.url.queryParameters['since']);
            return http.Response(
              jsonEncode({
                'status': 'success',
                'reports': [],
                'hasMore': false,
                'serverTimestamp': '2026-12-01T01:00:00Z',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('Not found', 404);
        });

        final service = ReportSyncService(
          repository: repository,
          syncApiClient: SyncApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
          accountApiClient: AccountApiClient(
            baseUrl: 'http://localhost:8000',
            httpClient: mockHttp,
            tokenProvider: () async => 'token-123',
          ),
        );

        await service.synchronize(accountId: 'usr-A', syncEnabled: true);
        expect(service.lastSyncTime, isNotNull);

        await service.synchronize(accountId: 'usr-B', syncEnabled: true);
        expect(seenSinceParams.length, equals(2));
        expect(seenSinceParams[0], isNull);
        expect(seenSinceParams[1], isNull);

        service.resetSessionState();
        expect(service.lastSyncTime, isNull);
      },
    );
  });
}
