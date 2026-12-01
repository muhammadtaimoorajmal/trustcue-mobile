import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:trustcue_mobile/core/errors/analysis_failure.dart';
import 'package:trustcue_mobile/core/types/result.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/analysis_report.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/local_assessment.dart';
import 'package:trustcue_mobile/features/reports/domain/models/cloud_sync_models.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';
import 'package:trustcue_mobile/features/input/domain/models/text_snapshot.dart';
import 'package:trustcue_mobile/features/reports/data/database/database_constants.dart';
import 'package:trustcue_mobile/features/reports/data/database/local_database_migrator.dart';
import 'package:trustcue_mobile/features/reports/data/serialization/saved_report_codec.dart';
import 'package:trustcue_mobile/features/reports/domain/contracts/local_report_repository.dart';
import 'package:trustcue_mobile/features/reports/domain/models/saved_report.dart';
import 'package:trustcue_mobile/features/reports/domain/models/saved_report_summary.dart';

/// Pure-local SQLite implementation of [LocalReportRepository].
///
/// Invariants & Guarantees:
/// - 100% offline; zero network requests or cloud telemetry during all operations.
/// - Atomic ACID transactions: report record and snapshot text are committed together or rolled back.
/// - Duplicate protection: repeated save of identical report and snapshot is safe and idempotent.
///   Attempting to overwrite an existing report with a different snapshot returns an error.
/// - Bounded summary queries: [getReportSummaries] queries only indexed summary columns without
///   buffering full report payloads or large text bodies into memory.
/// - Invariant verification: reports are strictly validated against their snapshot before saving
///   and after deserializing from SQLite.
/// - Account isolation: queries filter strictly by account UUID or guest (null) status.
class SqliteReportRepository implements LocalReportRepository {
  final Database? _injectedDatabase;
  final DatabaseFactory? _injectedFactory;
  final String? customDatabasePath;
  final SavedReportCodec codec;
  final LocalDatabaseMigrator migrator;

  Database? _db;

  SqliteReportRepository({
    Database? database,
    DatabaseFactory? databaseFactory,
    this.customDatabasePath,
    this.codec = const SavedReportCodec(),
    this.migrator = const LocalDatabaseMigrator(),
  }) : _injectedDatabase = database,
       _injectedFactory = databaseFactory;

  /// Visible for testing to check current connection state.
  bool get isOpen => _db != null && _db!.isOpen;

  /// Visible for testing to inspect underlying database directly in benchmarks.
  Database? get testDatabase => _db;

  @override
  Future<Result<void>> initialize() async {
    if (_db != null && _db!.isOpen) {
      return const Result.success(null);
    }

    if (_injectedDatabase != null) {
      _db = _injectedDatabase;
      return const Result.success(null);
    }

    try {
      final factory = _injectedFactory ?? databaseFactory;
      final String dbPath;
      final customPath = customDatabasePath;
      if (customPath != null) {
        dbPath = customPath;
      } else {
        final databasesDir = await factory.getDatabasesPath();
        dbPath = p.join(databasesDir, DatabaseConstants.databaseName);
      }

      _db = await factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: DatabaseConstants.currentDatabaseVersion,
          onConfigure: migrator.onConfigure,
          onCreate: migrator.onCreate,
          onUpgrade: migrator.onUpgrade,
          onDowngrade: migrator.onDowngrade,
        ),
      );

      return const Result.success(null);
    } on UnsupportedDatabaseVersionException catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Unsupported database version: ${e.message}'),
      );
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database initialization error: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error initializing database: ${e.toString()}',
        ),
      );
    }
  }

  /// Ensures the database is opened, automatically calling [initialize] if not yet initialized.
  Future<Result<Database>> _getOpenDatabase() async {
    if (_db != null && _db!.isOpen) {
      return Result.success(_db!);
    }
    final initResult = await initialize();
    if (initResult.isFailure) {
      return Result.failure(initResult.failureOrNull!);
    }
    if (_db == null || !_db!.isOpen) {
      return const Result.failure(
        AnalysisFailure.storage(
          'Database failed to open during initialization.',
        ),
      );
    }
    return Result.success(_db!);
  }

  @override
  Future<Result<SavedReport>> saveReport(SavedReport report) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    // Verify invariants defensively before touching database
    try {
      report.localReport.validateAgainst(report.snapshot);
      if (report.aiReport != null) {
        report.aiReport!.validateAgainst(report.snapshot);
      }
    } on ArgumentError catch (e) {
      return Result.failure(
        AnalysisFailure.corruptData(
          'Report invariant validation failed: ${e.message}',
        ),
      );
    }

    try {
      return await db.transaction<Result<SavedReport>>((txn) async {
        // Check for existing report
        final existing = await txn.query(
          DatabaseConstants.tableReports,
          columns: [
            DatabaseConstants.colReportId,
            DatabaseConstants.colReportSnapshotId,
          ],
          where: '${DatabaseConstants.colReportId} = ?',
          whereArgs: [report.id],
        );

        if (existing.isNotEmpty) {
          final existingSnapshotId =
              existing.first[DatabaseConstants.colReportSnapshotId] as String?;
          if (existingSnapshotId == report.snapshot.id) {
            // Idempotent duplicate or enrichment update: update report row
            final payloadJson = codec.encodeJson(report);
            await txn.update(
              DatabaseConstants.tableReports,
              {
                DatabaseConstants.colReportSchemaVersion: report.schemaVersion,
                DatabaseConstants.colReportAccountId: report.accountId,
                DatabaseConstants.colReportAnalyzedAt: report.analyzedAt
                    .toIso8601String(),
                DatabaseConstants.colReportSavedAt: report.savedAt
                    .toIso8601String(),
                DatabaseConstants.colReportHasAiAnalysis: report.hasAiAnalysis
                    ? 1
                    : 0,
                DatabaseConstants.colReportAiProvider:
                    report.aiReport?.provider,
                DatabaseConstants.colReportAiModel: report.aiReport?.model,
                DatabaseConstants.colReportFindingsCount:
                    report.totalFindingsCount,
                DatabaseConstants.colReportOutcomeState:
                    report.outcomeState.name,
                DatabaseConstants.colReportPreviewText: report.previewText,
                DatabaseConstants.colReportPayload: payloadJson,
              },
              where: '${DatabaseConstants.colReportId} = ?',
              whereArgs: [report.id],
            );

            if (report.accountId != null) {
              await txn.insert(DatabaseConstants.tableSyncMetadata, {
                DatabaseConstants.colSyncReportId: report.id,
                DatabaseConstants.colSyncAccountId: report.accountId!,
                DatabaseConstants.colSyncStatus: 'pending_upload',
                DatabaseConstants.colSyncClientUpdatedAt: DateTime.now()
                    .toUtc()
                    .toIso8601String(),
              }, conflictAlgorithm: ConflictAlgorithm.replace);
            }
            return Result.success(report);
          } else {
            return Result.failure(
              AnalysisFailure.storage(
                'A report with ID "${report.id}" already exists with a different snapshot.',
              ),
            );
          }
        }

        // Compute sha256 for snapshot integrity verification
        final snapshotSha256 = sha256
            .convert(utf8.encode(report.snapshot.text))
            .toString();

        // 1. Insert snapshot if not already present
        await txn.insert(DatabaseConstants.tableSnapshots, {
          DatabaseConstants.colSnapshotId: report.snapshot.id,
          DatabaseConstants.colSnapshotText: report.snapshot.text,
          DatabaseConstants.colSnapshotInputSource: report.snapshot.source.name,
          DatabaseConstants.colSnapshotCreatedAt: report.snapshot.createdAt
              .toIso8601String(),
          DatabaseConstants.colSnapshotSha256: snapshotSha256,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);

        // 2. Insert report with payload
        final payloadJson = codec.encodeJson(report);

        await txn.insert(DatabaseConstants.tableReports, {
          DatabaseConstants.colReportId: report.id,
          DatabaseConstants.colReportSchemaVersion: report.schemaVersion,
          DatabaseConstants.colReportSnapshotId: report.snapshot.id,
          DatabaseConstants.colReportAccountId: report.accountId,
          DatabaseConstants.colReportAnalyzedAt: report.analyzedAt
              .toIso8601String(),
          DatabaseConstants.colReportSavedAt: report.savedAt.toIso8601String(),
          DatabaseConstants.colReportHasAiAnalysis: report.hasAiAnalysis
              ? 1
              : 0,
          DatabaseConstants.colReportAiProvider: report.aiReport?.provider,
          DatabaseConstants.colReportAiModel: report.aiReport?.model,
          DatabaseConstants.colReportFindingsCount: report.totalFindingsCount,
          DatabaseConstants.colReportOutcomeState: report.outcomeState.name,
          DatabaseConstants.colReportPreviewText: report.previewText,
          DatabaseConstants.colReportPayload: payloadJson,
        }, conflictAlgorithm: ConflictAlgorithm.abort);

        if (report.accountId != null) {
          await txn.insert(DatabaseConstants.tableSyncMetadata, {
            DatabaseConstants.colSyncReportId: report.id,
            DatabaseConstants.colSyncAccountId: report.accountId!,
            DatabaseConstants.colSyncStatus: 'pending_upload',
            DatabaseConstants.colSyncClientUpdatedAt: DateTime.now()
                .toUtc()
                .toIso8601String(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        return Result.success(report);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while saving report: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while saving report: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<SavedReport?>> getReportById(
    String id, {
    String? accountId,
    bool enforceAccountScope = false,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      final String whereClause;
      final List<dynamic> whereArgs;

      if (enforceAccountScope) {
        if (accountId == null) {
          whereClause =
              '${DatabaseConstants.colReportId} = ? AND ${DatabaseConstants.colReportAccountId} IS NULL';
          whereArgs = [id];
        } else {
          whereClause =
              '${DatabaseConstants.colReportId} = ? AND ${DatabaseConstants.colReportAccountId} = ?';
          whereArgs = [id, accountId];
        }
      } else {
        whereClause = '${DatabaseConstants.colReportId} = ?';
        whereArgs = [id];
      }

      final reportRows = await db.query(
        DatabaseConstants.tableReports,
        where: whereClause,
        whereArgs: whereArgs,
      );

      if (reportRows.isEmpty) {
        return const Result.success(null);
      }

      final reportRow = reportRows.first;
      final snapshotId =
          reportRow[DatabaseConstants.colReportSnapshotId] as String;
      final payloadJson =
          reportRow[DatabaseConstants.colReportPayload] as String;

      final snapshotRows = await db.query(
        DatabaseConstants.tableSnapshots,
        where: '${DatabaseConstants.colSnapshotId} = ?',
        whereArgs: [snapshotId],
      );

      if (snapshotRows.isEmpty) {
        return Result.failure(
          AnalysisFailure.storage(
            'Data integrity error: Snapshot "$snapshotId" missing for report "$id".',
          ),
        );
      }

      final snapshotRow = snapshotRows.first;
      final snapshot = TextSnapshot(
        id: snapshotRow[DatabaseConstants.colSnapshotId] as String,
        text: snapshotRow[DatabaseConstants.colSnapshotText] as String,
        source: InputSource.values.byName(
          snapshotRow[DatabaseConstants.colSnapshotInputSource] as String,
        ),
        createdAt: DateTime.parse(
          snapshotRow[DatabaseConstants.colSnapshotCreatedAt] as String,
        ).toUtc(),
      );

      final report = codec.decodeJson(payloadJson, snapshot);
      return Result.success(report);
    } on FormatException catch (e) {
      return Result.failure(
        AnalysisFailure.corruptData(
          'Corrupt report record "$id": ${e.message}',
        ),
      );
    } on ArgumentError catch (e) {
      return Result.failure(
        AnalysisFailure.corruptData(
          'Report invariant violation "$id": ${e.message}',
        ),
      );
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while retrieving report: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while retrieving report: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<List<SavedReportSummary>>> getReportSummaries({
    String? accountId,
    int limit = 50,
    int offset = 0,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      final String whereClause;
      final List<dynamic> whereArgs;

      if (accountId == null) {
        whereClause = 'r.${DatabaseConstants.colReportAccountId} IS NULL';
        whereArgs = [];
      } else {
        whereClause = 'r.${DatabaseConstants.colReportAccountId} = ?';
        whereArgs = [accountId];
      }

      final sql =
          '''
        SELECT r.${DatabaseConstants.colReportId},
               r.${DatabaseConstants.colReportSchemaVersion},
               r.${DatabaseConstants.colReportSnapshotId},
               r.${DatabaseConstants.colReportAccountId},
               r.${DatabaseConstants.colReportAnalyzedAt},
               r.${DatabaseConstants.colReportSavedAt},
               r.${DatabaseConstants.colReportHasAiAnalysis},
               r.${DatabaseConstants.colReportAiProvider},
               r.${DatabaseConstants.colReportAiModel},
               r.${DatabaseConstants.colReportFindingsCount},
               r.${DatabaseConstants.colReportOutcomeState},
               r.${DatabaseConstants.colReportPreviewText},
               s.${DatabaseConstants.colSnapshotInputSource}
        FROM ${DatabaseConstants.tableReports} r
        JOIN ${DatabaseConstants.tableSnapshots} s
          ON r.${DatabaseConstants.colReportSnapshotId} = s.${DatabaseConstants.colSnapshotId}
        WHERE $whereClause
        ORDER BY r.${DatabaseConstants.colReportSavedAt} DESC
        LIMIT ? OFFSET ?
      ''';

      final rows = await db.rawQuery(sql, [...whereArgs, limit, offset]);

      final summaries = rows.map((row) {
        return SavedReportSummary(
          id: row[DatabaseConstants.colReportId] as String,
          schemaVersion: row[DatabaseConstants.colReportSchemaVersion] as int,
          snapshotId: row[DatabaseConstants.colReportSnapshotId] as String,
          accountId: row[DatabaseConstants.colReportAccountId] as String?,
          inputSource: InputSource.values.byName(
            row[DatabaseConstants.colSnapshotInputSource] as String,
          ),
          analyzedAt: DateTime.parse(
            row[DatabaseConstants.colReportAnalyzedAt] as String,
          ).toUtc(),
          savedAt: DateTime.parse(
            row[DatabaseConstants.colReportSavedAt] as String,
          ).toUtc(),
          hasAiAnalysis:
              (row[DatabaseConstants.colReportHasAiAnalysis] as int) == 1,
          aiProvider: row[DatabaseConstants.colReportAiProvider] as String?,
          aiModel: row[DatabaseConstants.colReportAiModel] as String?,
          findingsCount: row[DatabaseConstants.colReportFindingsCount] as int,
          outcomeState: AssessmentOutcomeState.values.byName(
            row[DatabaseConstants.colReportOutcomeState] as String,
          ),
          previewText: row[DatabaseConstants.colReportPreviewText] as String,
        );
      }).toList();

      return Result.success(summaries);
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while retrieving summaries: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while retrieving summaries: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<bool>> deleteReport(
    String id, {
    String? accountId,
    bool enforceAccountScope = false,
    bool tombstoneForCloud = false,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      return await db.transaction<Result<bool>>((txn) async {
        final String whereClause;
        final List<dynamic> whereArgs;

        if (enforceAccountScope) {
          if (accountId == null) {
            whereClause =
                '${DatabaseConstants.colReportId} = ? AND ${DatabaseConstants.colReportAccountId} IS NULL';
            whereArgs = [id];
          } else {
            whereClause =
                '${DatabaseConstants.colReportId} = ? AND ${DatabaseConstants.colReportAccountId} = ?';
            whereArgs = [id, accountId];
          }
        } else {
          whereClause = '${DatabaseConstants.colReportId} = ?';
          whereArgs = [id];
        }

        final existing = await txn.query(
          DatabaseConstants.tableReports,
          columns: [
            DatabaseConstants.colReportSnapshotId,
            DatabaseConstants.colReportAccountId,
          ],
          where: whereClause,
          whereArgs: whereArgs,
        );

        if (existing.isEmpty) {
          return const Result.success(false);
        }

        final row = existing.first;
        final snapshotId = row[DatabaseConstants.colReportSnapshotId] as String;
        final effectiveAccountId =
            accountId ?? (row[DatabaseConstants.colReportAccountId] as String?);

        // 1. Delete the report record
        await txn.delete(
          DatabaseConstants.tableReports,
          where: '${DatabaseConstants.colReportId} = ?',
          whereArgs: [id],
        );

        // 2. Check if the snapshot is referenced by any remaining reports
        final remaining = await txn.query(
          DatabaseConstants.tableReports,
          columns: [DatabaseConstants.colReportId],
          where: '${DatabaseConstants.colReportSnapshotId} = ?',
          whereArgs: [snapshotId],
          limit: 1,
        );

        // 3. Prune orphan snapshot if no longer referenced
        if (remaining.isEmpty) {
          await txn.delete(
            DatabaseConstants.tableSnapshots,
            where: '${DatabaseConstants.colSnapshotId} = ?',
            whereArgs: [snapshotId],
          );
        }

        // 4. Update sync metadata for tombstone if requested for account
        if (tombstoneForCloud && effectiveAccountId != null) {
          await txn.insert(DatabaseConstants.tableSyncMetadata, {
            DatabaseConstants.colSyncReportId: id,
            DatabaseConstants.colSyncAccountId: effectiveAccountId,
            DatabaseConstants.colSyncStatus: 'pending_delete',
            DatabaseConstants.colSyncClientUpdatedAt: DateTime.now()
                .toUtc()
                .toIso8601String(),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          await txn.delete(
            DatabaseConstants.tableSyncMetadata,
            where: '${DatabaseConstants.colSyncReportId} = ?',
            whereArgs: [id],
          );
        }

        return const Result.success(true);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while deleting report: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while deleting report: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<int>> deleteReports(
    List<String> ids, {
    String? accountId,
    bool enforceAccountScope = false,
    bool tombstoneForCloud = false,
  }) async {
    final cleanIds = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (cleanIds.isEmpty) {
      return const Result.success(0);
    }

    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      return await db.transaction<Result<int>>((txn) async {
        int totalDeleted = 0;
        final deletedRecords = <Map<String, Object?>>[];
        const chunkSize = 400;

        for (var i = 0; i < cleanIds.length; i += chunkSize) {
          final chunk = cleanIds.sublist(
            i,
            i + chunkSize > cleanIds.length ? cleanIds.length : i + chunkSize,
          );
          final placeholders = List.filled(chunk.length, '?').join(', ');
          final String whereClause;
          final List<dynamic> whereArgs;

          if (enforceAccountScope) {
            if (accountId == null) {
              whereClause =
                  '${DatabaseConstants.colReportId} IN ($placeholders) AND ${DatabaseConstants.colReportAccountId} IS NULL';
              whereArgs = [...chunk];
            } else {
              whereClause =
                  '${DatabaseConstants.colReportId} IN ($placeholders) AND ${DatabaseConstants.colReportAccountId} = ?';
              whereArgs = [...chunk, accountId];
            }
          } else {
            whereClause = '${DatabaseConstants.colReportId} IN ($placeholders)';
            whereArgs = [...chunk];
          }

          final matched = await txn.query(
            DatabaseConstants.tableReports,
            columns: [
              DatabaseConstants.colReportId,
              DatabaseConstants.colReportAccountId,
            ],
            where: whereClause,
            whereArgs: whereArgs,
          );
          if (matched.isEmpty) continue;

          deletedRecords.addAll(matched);
          final deletedCount = await txn.delete(
            DatabaseConstants.tableReports,
            where: whereClause,
            whereArgs: whereArgs,
          );
          totalDeleted += deletedCount;
        }

        if (totalDeleted == 0) {
          return const Result.success(0);
        }

        // Prune all unreferenced orphan snapshots cleanly
        await txn.rawDelete('''
          DELETE FROM ${DatabaseConstants.tableSnapshots}
          WHERE ${DatabaseConstants.colSnapshotId} NOT IN (
            SELECT DISTINCT ${DatabaseConstants.colReportSnapshotId}
            FROM ${DatabaseConstants.tableReports}
          )
        ''');

        final nowIso = DateTime.now().toUtc().toIso8601String();
        for (final row in deletedRecords) {
          final repId = row[DatabaseConstants.colReportId] as String;
          final effectiveAccountId =
              accountId ??
              (row[DatabaseConstants.colReportAccountId] as String?);
          if (tombstoneForCloud && effectiveAccountId != null) {
            await txn.insert(DatabaseConstants.tableSyncMetadata, {
              DatabaseConstants.colSyncReportId: repId,
              DatabaseConstants.colSyncAccountId: effectiveAccountId,
              DatabaseConstants.colSyncStatus: 'pending_delete',
              DatabaseConstants.colSyncClientUpdatedAt: nowIso,
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          } else {
            await txn.delete(
              DatabaseConstants.tableSyncMetadata,
              where: '${DatabaseConstants.colSyncReportId} = ?',
              whereArgs: [repId],
            );
          }
        }

        return Result.success(totalDeleted);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while deleting reports: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while deleting reports: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<int>> deleteReportsForAccount(String accountId) async {
    final cleanId = accountId.trim();
    if (cleanId.isEmpty) {
      return Result.failure(
        const AnalysisFailure.storage(
          'Cannot purge reports: invalid or empty account ID.',
        ),
      );
    }

    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      return await db.transaction<Result<int>>((txn) async {
        // 1. Delete all report rows for this account
        final deletedCount = await txn.delete(
          DatabaseConstants.tableReports,
          where: '${DatabaseConstants.colReportAccountId} = ?',
          whereArgs: [cleanId],
        );

        if (deletedCount == 0) {
          return const Result.success(0);
        }

        // 2. Atomically prune orphan snapshots no longer referenced by any report
        await txn.rawDelete('''
          DELETE FROM ${DatabaseConstants.tableSnapshots}
          WHERE ${DatabaseConstants.colSnapshotId} NOT IN (
            SELECT DISTINCT ${DatabaseConstants.colReportSnapshotId}
            FROM ${DatabaseConstants.tableReports}
          )
        ''');

        // 4. Delete sync metadata for this account
        await txn.delete(
          DatabaseConstants.tableSyncMetadata,
          where: '${DatabaseConstants.colSyncAccountId} = ?',
          whereArgs: [cleanId],
        );

        return Result.success(deletedCount);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error deleting account reports: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error deleting account reports: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<int>> deleteGuestReports() async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      return await db.transaction<Result<int>>((txn) async {
        final deletedCount = await txn.delete(
          DatabaseConstants.tableReports,
          where: '${DatabaseConstants.colReportAccountId} IS NULL',
        );

        if (deletedCount == 0) {
          return const Result.success(0);
        }

        // Atomically prune orphan snapshots no longer referenced by any report
        await txn.rawDelete('''
          DELETE FROM ${DatabaseConstants.tableSnapshots}
          WHERE ${DatabaseConstants.colSnapshotId} NOT IN (
            SELECT DISTINCT ${DatabaseConstants.colReportSnapshotId}
            FROM ${DatabaseConstants.tableReports}
          )
        ''');

        return Result.success(deletedCount);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error deleting guest reports: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error deleting guest reports: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<int>> pruneReportsOlderThan(
    DateTime cutoff, {
    String? accountId,
    bool includeGuest = false,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      return await db.transaction<Result<int>>((txn) async {
        final cutoffStr = cutoff.toUtc().toIso8601String();
        String whereClause;
        List<dynamic> whereArgs;

        if (accountId != null && includeGuest) {
          whereClause =
              '${DatabaseConstants.colReportSavedAt} < ? AND (${DatabaseConstants.colReportAccountId} = ? OR ${DatabaseConstants.colReportAccountId} IS NULL)';
          whereArgs = [cutoffStr, accountId];
        } else if (accountId != null) {
          whereClause =
              '${DatabaseConstants.colReportSavedAt} < ? AND ${DatabaseConstants.colReportAccountId} = ?';
          whereArgs = [cutoffStr, accountId];
        } else if (includeGuest) {
          whereClause =
              '${DatabaseConstants.colReportSavedAt} < ? AND ${DatabaseConstants.colReportAccountId} IS NULL';
          whereArgs = [cutoffStr];
        } else {
          return const Result.success(0);
        }

        final deletedCount = await txn.delete(
          DatabaseConstants.tableReports,
          where: whereClause,
          whereArgs: whereArgs,
        );

        if (deletedCount == 0) {
          return const Result.success(0);
        }

        // Atomically prune orphan snapshots no longer referenced by any report
        await txn.rawDelete('''
          DELETE FROM ${DatabaseConstants.tableSnapshots}
          WHERE ${DatabaseConstants.colSnapshotId} NOT IN (
            SELECT DISTINCT ${DatabaseConstants.colReportSnapshotId}
            FROM ${DatabaseConstants.tableReports}
          )
        ''');

        // Clean up sync metadata for pruned reports without issuing tombstones
        await txn.rawDelete('''
          DELETE FROM ${DatabaseConstants.tableSyncMetadata}
          WHERE ${DatabaseConstants.colSyncReportId} NOT IN (
            SELECT ${DatabaseConstants.colReportId}
            FROM ${DatabaseConstants.tableReports}
          )
        ''');

        return Result.success(deletedCount);
      });
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error during retention pruning: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error during retention pruning: ${e.toString()}',
        ),
      );
    }
  }

  /// Sanitizes SQL LIKE wildcards (% and _) and backslash escape characters.
  ///
  /// Note on SQLite collation: SQLite `LIKE` operator is case-insensitive only
  /// for 7-bit ASCII characters. Non-ASCII script matching (e.g. Urdu, accented characters)
  /// is exact/case-preserving unless an external unicode ICU collation extension is loaded.
  static String escapeLikePattern(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  @override
  Future<Result<List<SavedReportSummary>>> searchReportSummaries({
    required String query,
    String? accountId,
    InputSource? inputSource,
    bool? hasAiAnalysis,
    int limit = 50,
    int offset = 0,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      final conditions = <String>[];
      final whereArgs = <dynamic>[];

      // Account scope
      if (accountId == null) {
        conditions.add('r.${DatabaseConstants.colReportAccountId} IS NULL');
      } else {
        conditions.add('r.${DatabaseConstants.colReportAccountId} = ?');
        whereArgs.add(accountId);
      }

      // Input source filter
      if (inputSource != null) {
        conditions.add('s.${DatabaseConstants.colSnapshotInputSource} = ?');
        whereArgs.add(inputSource.name);
      }

      // Provenance / AI filter
      if (hasAiAnalysis != null) {
        conditions.add('r.${DatabaseConstants.colReportHasAiAnalysis} = ?');
        whereArgs.add(hasAiAnalysis ? 1 : 0);
      }

      // Search query over text and preview
      final trimmed = query.trim();
      if (trimmed.isNotEmpty) {
        final escaped = escapeLikePattern(trimmed);
        final pattern = '%$escaped%';
        conditions.add(
          '(s.${DatabaseConstants.colSnapshotText} LIKE ? ESCAPE \'\\\' OR r.${DatabaseConstants.colReportPreviewText} LIKE ? ESCAPE \'\\\')',
        );
        whereArgs.add(pattern);
        whereArgs.add(pattern);
      }

      final whereClause = conditions.join(' AND ');

      final sql =
          '''
        SELECT r.${DatabaseConstants.colReportId},
               r.${DatabaseConstants.colReportSchemaVersion},
               r.${DatabaseConstants.colReportSnapshotId},
               r.${DatabaseConstants.colReportAccountId},
               r.${DatabaseConstants.colReportAnalyzedAt},
               r.${DatabaseConstants.colReportSavedAt},
               r.${DatabaseConstants.colReportHasAiAnalysis},
               r.${DatabaseConstants.colReportAiProvider},
               r.${DatabaseConstants.colReportAiModel},
               r.${DatabaseConstants.colReportFindingsCount},
               r.${DatabaseConstants.colReportOutcomeState},
               r.${DatabaseConstants.colReportPreviewText},
               s.${DatabaseConstants.colSnapshotInputSource}
        FROM ${DatabaseConstants.tableReports} r
        JOIN ${DatabaseConstants.tableSnapshots} s
          ON r.${DatabaseConstants.colReportSnapshotId} = s.${DatabaseConstants.colSnapshotId}
        WHERE $whereClause
        ORDER BY r.${DatabaseConstants.colReportSavedAt} DESC
        LIMIT ? OFFSET ?
      ''';

      final rows = await db.rawQuery(sql, [...whereArgs, limit, offset]);

      final summaries = rows.map((row) {
        return SavedReportSummary(
          id: row[DatabaseConstants.colReportId] as String,
          schemaVersion: row[DatabaseConstants.colReportSchemaVersion] as int,
          snapshotId: row[DatabaseConstants.colReportSnapshotId] as String,
          accountId: row[DatabaseConstants.colReportAccountId] as String?,
          inputSource: InputSource.values.byName(
            row[DatabaseConstants.colSnapshotInputSource] as String,
          ),
          analyzedAt: DateTime.parse(
            row[DatabaseConstants.colReportAnalyzedAt] as String,
          ).toUtc(),
          savedAt: DateTime.parse(
            row[DatabaseConstants.colReportSavedAt] as String,
          ).toUtc(),
          hasAiAnalysis:
              (row[DatabaseConstants.colReportHasAiAnalysis] as int) == 1,
          aiProvider: row[DatabaseConstants.colReportAiProvider] as String?,
          aiModel: row[DatabaseConstants.colReportAiModel] as String?,
          findingsCount: row[DatabaseConstants.colReportFindingsCount] as int,
          outcomeState: AssessmentOutcomeState.values.byName(
            row[DatabaseConstants.colReportOutcomeState] as String,
          ),
          previewText: row[DatabaseConstants.colReportPreviewText] as String,
        );
      }).toList();

      return Result.success(summaries);
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while searching report summaries: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while searching report summaries: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<int>> getReportCount({
    String? accountId,
    String? query,
    InputSource? inputSource,
    bool? hasAiAnalysis,
  }) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) {
      return Result.failure(dbResult.failureOrNull!);
    }
    final db = dbResult.valueOrNull!;

    try {
      final conditions = <String>[];
      final whereArgs = <dynamic>[];

      if (accountId == null) {
        conditions.add('r.${DatabaseConstants.colReportAccountId} IS NULL');
      } else {
        conditions.add('r.${DatabaseConstants.colReportAccountId} = ?');
        whereArgs.add(accountId);
      }

      if (inputSource != null) {
        conditions.add('s.${DatabaseConstants.colSnapshotInputSource} = ?');
        whereArgs.add(inputSource.name);
      }

      if (hasAiAnalysis != null) {
        conditions.add('r.${DatabaseConstants.colReportHasAiAnalysis} = ?');
        whereArgs.add(hasAiAnalysis ? 1 : 0);
      }

      final trimmed = query?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        final escaped = escapeLikePattern(trimmed);
        final pattern = '%$escaped%';
        conditions.add(
          '(s.${DatabaseConstants.colSnapshotText} LIKE ? ESCAPE \'\\\' OR r.${DatabaseConstants.colReportPreviewText} LIKE ? ESCAPE \'\\\')',
        );
        whereArgs.add(pattern);
        whereArgs.add(pattern);
      }

      final whereClause = conditions.join(' AND ');

      final sql =
          '''
        SELECT COUNT(*)
        FROM ${DatabaseConstants.tableReports} r
        JOIN ${DatabaseConstants.tableSnapshots} s
          ON r.${DatabaseConstants.colReportSnapshotId} = s.${DatabaseConstants.colSnapshotId}
        WHERE $whereClause
      ''';

      final rows = await db.rawQuery(sql, whereArgs);
      final count = Sqflite.firstIntValue(rows);

      return Result.success(count ?? 0);
    } on DatabaseException catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Database error while counting reports: ${e.toString()}',
        ),
      );
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage(
          'Unexpected error while counting reports: ${e.toString()}',
        ),
      );
    }
  }

  @override
  Future<Result<List<SavedReportSummary>>> getPendingUploadReportSummaries(
    String accountId,
  ) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      final rows = await db.rawQuery(
        '''
        SELECT r.${DatabaseConstants.colReportId},
               r.${DatabaseConstants.colReportSchemaVersion},
               r.${DatabaseConstants.colReportSnapshotId},
               r.${DatabaseConstants.colReportAccountId},
               r.${DatabaseConstants.colReportAnalyzedAt},
               r.${DatabaseConstants.colReportSavedAt},
               r.${DatabaseConstants.colReportHasAiAnalysis},
               r.${DatabaseConstants.colReportAiProvider},
               r.${DatabaseConstants.colReportAiModel},
               r.${DatabaseConstants.colReportFindingsCount},
               r.${DatabaseConstants.colReportOutcomeState},
               r.${DatabaseConstants.colReportPreviewText},
               s.${DatabaseConstants.colSnapshotInputSource}
        FROM ${DatabaseConstants.tableReports} r
        JOIN ${DatabaseConstants.tableSnapshots} s
          ON r.${DatabaseConstants.colReportSnapshotId} = s.${DatabaseConstants.colSnapshotId}
        JOIN ${DatabaseConstants.tableSyncMetadata} m
          ON r.${DatabaseConstants.colReportId} = m.${DatabaseConstants.colSyncReportId}
        WHERE m.${DatabaseConstants.colSyncAccountId} = ?
          AND m.${DatabaseConstants.colSyncStatus} = 'pending_upload'
        ORDER BY r.${DatabaseConstants.colReportAnalyzedAt} DESC
      ''',
        [accountId],
      );

      final summaries = rows.map((row) {
        return SavedReportSummary(
          id: row[DatabaseConstants.colReportId] as String,
          schemaVersion: row[DatabaseConstants.colReportSchemaVersion] as int,
          snapshotId: row[DatabaseConstants.colReportSnapshotId] as String,
          accountId: row[DatabaseConstants.colReportAccountId] as String?,
          inputSource: InputSource.values.byName(
            row[DatabaseConstants.colSnapshotInputSource] as String,
          ),
          analyzedAt: DateTime.parse(
            row[DatabaseConstants.colReportAnalyzedAt] as String,
          ).toUtc(),
          savedAt: DateTime.parse(
            row[DatabaseConstants.colReportSavedAt] as String,
          ).toUtc(),
          hasAiAnalysis:
              (row[DatabaseConstants.colReportHasAiAnalysis] as int) == 1,
          aiProvider: row[DatabaseConstants.colReportAiProvider] as String?,
          aiModel: row[DatabaseConstants.colReportAiModel] as String?,
          findingsCount: row[DatabaseConstants.colReportFindingsCount] as int,
          outcomeState: AssessmentOutcomeState.values.byName(
            row[DatabaseConstants.colReportOutcomeState] as String,
          ),
          previewText: row[DatabaseConstants.colReportPreviewText] as String,
        );
      }).toList();

      return Result.success(summaries);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error fetching pending upload reports: $e'),
      );
    }
  }

  @override
  Future<Result<List<String>>> getPendingTombstones(String accountId) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      final rows = await db.query(
        DatabaseConstants.tableSyncMetadata,
        columns: [DatabaseConstants.colSyncReportId],
        where:
            '${DatabaseConstants.colSyncAccountId} = ? AND ${DatabaseConstants.colSyncStatus} = ?',
        whereArgs: [accountId, 'pending_delete'],
      );

      final ids = rows
          .map((r) => r[DatabaseConstants.colSyncReportId] as String)
          .toList();
      return Result.success(ids);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error fetching pending tombstones: $e'),
      );
    }
  }

  @override
  Future<Result<void>> markReportsSynced(
    String accountId,
    List<String> reportIds,
    DateTime syncedAt,
  ) async {
    if (reportIds.isEmpty) return const Result.success(null);
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      await db.transaction((txn) async {
        final nowIso = syncedAt.toUtc().toIso8601String();
        for (final id in reportIds) {
          await txn.update(
            DatabaseConstants.tableSyncMetadata,
            {
              DatabaseConstants.colSyncStatus: 'synced',
              DatabaseConstants.colSyncLastSyncedAt: nowIso,
            },
            where:
                '${DatabaseConstants.colSyncReportId} = ? AND ${DatabaseConstants.colSyncAccountId} = ?',
            whereArgs: [id, accountId],
          );
        }
      });
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error marking reports synced: $e'),
      );
    }
  }

  @override
  Future<Result<void>> clearTombstones(
    String accountId,
    List<String> reportIds,
  ) async {
    if (reportIds.isEmpty) return const Result.success(null);
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      await db.transaction((txn) async {
        for (final id in reportIds) {
          await txn.delete(
            DatabaseConstants.tableSyncMetadata,
            where:
                '${DatabaseConstants.colSyncReportId} = ? AND ${DatabaseConstants.colSyncAccountId} = ? AND ${DatabaseConstants.colSyncStatus} = ?',
            whereArgs: [id, accountId, 'pending_delete'],
          );
        }
      });
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error clearing tombstones: $e'),
      );
    }
  }

  @override
  Future<Result<void>> applyRemoteTombstone(
    String accountId,
    String reportId,
  ) async {
    final delResult = await deleteReport(
      reportId,
      accountId: accountId,
      enforceAccountScope: true,
      tombstoneForCloud: false,
    );
    if (delResult.isFailure) return Result.failure(delResult.failureOrNull!);
    return const Result.success(null);
  }

  @override
  Future<Result<void>> applyRemoteReport(
    String accountId,
    CloudReportRecord remoteRecord,
  ) async {
    final cleanAccountId = accountId.trim();
    if (cleanAccountId.isEmpty) {
      return Result.failure(
        const AnalysisFailure.storage(
          'Cannot apply remote report: invalid account ID.',
        ),
      );
    }

    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      await db.transaction((txn) async {
        final reportId = remoteRecord.clientReportId;

        // 1. Check if report already exists locally
        final existingReports = await txn.query(
          DatabaseConstants.tableReports,
          columns: [
            DatabaseConstants.colReportId,
            DatabaseConstants.colReportSnapshotId,
            DatabaseConstants.colReportAccountId,
          ],
          where: '${DatabaseConstants.colReportId} = ?',
          whereArgs: [reportId],
        );

        if (existingReports.isNotEmpty) {
          final existingRow = existingReports.first;
          final existingSnapshotId =
              existingRow[DatabaseConstants.colReportSnapshotId] as String;

          final existingSnapshots = await txn.query(
            DatabaseConstants.tableSnapshots,
            columns: [DatabaseConstants.colSnapshotText],
            where: '${DatabaseConstants.colSnapshotId} = ?',
            whereArgs: [existingSnapshotId],
          );

          final existingText = existingSnapshots.isNotEmpty
              ? (existingSnapshots.first[DatabaseConstants.colSnapshotText]
                        as String?) ??
                    ''
              : '';

          // If local report already has rich text, NEVER overwrite local content!
          if (existingText.trim().isNotEmpty) {
            // Only update sync metadata to mark as synced
            await txn.insert(DatabaseConstants.tableSyncMetadata, {
              DatabaseConstants.colSyncReportId: reportId,
              DatabaseConstants.colSyncAccountId: cleanAccountId,
              DatabaseConstants.colSyncStatus: 'synced',
              DatabaseConstants.colSyncClientUpdatedAt: remoteRecord
                  .clientUpdatedAt
                  .toUtc()
                  .toIso8601String(),
              DatabaseConstants.colSyncLastSyncedAt: remoteRecord.updatedAt
                  .toUtc()
                  .toIso8601String(),
            }, conflictAlgorithm: ConflictAlgorithm.replace);
            return;
          }
        }

        // 2. Report does not exist locally or was an empty cloud stub.
        // Reconstruct metadata-only record and empty snapshot safely.
        final payload = remoteRecord.reportPayload;
        final rawSource = payload['source'] as String? ?? 'messageText';
        final source = InputSource.values.firstWhere(
          (s) => s.name == rawSource,
          orElse: () => InputSource.messageText,
        );
        final rawOutcome =
            payload['outcomeState'] as String? ??
            AssessmentOutcomeState.noIndicatorsMatched.name;
        final outcome = AssessmentOutcomeState.values.firstWhere(
          (o) => o.name == rawOutcome,
          orElse: () => AssessmentOutcomeState.noIndicatorsMatched,
        );
        final hasAi = payload['hasAiAnalysis'] as bool? ?? false;
        final indicatorCount =
            (payload['indicatorCount'] as num?)?.toInt() ?? 0;

        const emptyText = '';
        const emptySha256 =
            'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

        // Insert snapshot if not exists
        await txn.insert(DatabaseConstants.tableSnapshots, {
          DatabaseConstants.colSnapshotId: remoteRecord.snapshotId,
          DatabaseConstants.colSnapshotText: emptyText,
          DatabaseConstants.colSnapshotInputSource: source.name,
          DatabaseConstants.colSnapshotCreatedAt: remoteRecord.clientUpdatedAt
              .toUtc()
              .toIso8601String(),
          DatabaseConstants.colSnapshotSha256: emptySha256,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);

        // Build minimal valid AnalysisReport payload so getReportById can decode it
        final snapshotObj = TextSnapshot(
          id: remoteRecord.snapshotId,
          text: emptyText,
          source: source,
          createdAt: remoteRecord.clientUpdatedAt.toUtc(),
        );

        final localReport = AnalysisReport(
          id: 'rep_local_$reportId',
          schemaVersion: 1,
          snapshot: snapshotObj,
          analyzedAt: remoteRecord.clientUpdatedAt.toUtc(),
          findings: const [],
          limitations: const [
            'Cloud backup summary: original message text is preserved only on the originating device.',
          ],
          suggestedActions: const [],
        );

        final restoredSavedReport = SavedReport(
          id: reportId,
          schemaVersion: remoteRecord.schemaVersion,
          snapshot: snapshotObj,
          accountId: cleanAccountId,
          analyzedAt: remoteRecord.clientUpdatedAt.toUtc(),
          savedAt: remoteRecord.clientUpdatedAt.toUtc(),
          localReport: localReport,
        );

        final payloadJson = codec.encodeJson(restoredSavedReport);

        await txn.insert(DatabaseConstants.tableReports, {
          DatabaseConstants.colReportId: reportId,
          DatabaseConstants.colReportSchemaVersion: remoteRecord.schemaVersion,
          DatabaseConstants.colReportSnapshotId: remoteRecord.snapshotId,
          DatabaseConstants.colReportAccountId: cleanAccountId,
          DatabaseConstants.colReportAnalyzedAt: remoteRecord.clientUpdatedAt
              .toUtc()
              .toIso8601String(),
          DatabaseConstants.colReportSavedAt: remoteRecord.clientUpdatedAt
              .toUtc()
              .toIso8601String(),
          DatabaseConstants.colReportHasAiAnalysis: hasAi ? 1 : 0,
          DatabaseConstants.colReportAiProvider: hasAi ? 'Cloud AI' : null,
          DatabaseConstants.colReportAiModel: null,
          DatabaseConstants.colReportFindingsCount: indicatorCount,
          DatabaseConstants.colReportOutcomeState: outcome.name,
          DatabaseConstants.colReportPreviewText: '[Cloud Backup Summary]',
          DatabaseConstants.colReportPayload: payloadJson,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        // Mark as synced
        await txn.insert(DatabaseConstants.tableSyncMetadata, {
          DatabaseConstants.colSyncReportId: reportId,
          DatabaseConstants.colSyncAccountId: cleanAccountId,
          DatabaseConstants.colSyncStatus: 'synced',
          DatabaseConstants.colSyncClientUpdatedAt: remoteRecord.clientUpdatedAt
              .toUtc()
              .toIso8601String(),
          DatabaseConstants.colSyncLastSyncedAt: remoteRecord.updatedAt
              .toUtc()
              .toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error applying remote report: $e'),
      );
    }
  }

  @override
  Future<Result<void>> clearSyncMetadata(String accountId) async {
    final dbResult = await _getOpenDatabase();
    if (dbResult.isFailure) return Result.failure(dbResult.failureOrNull!);
    final db = dbResult.valueOrNull!;

    try {
      await db.delete(
        DatabaseConstants.tableSyncMetadata,
        where: '${DatabaseConstants.colSyncAccountId} = ?',
        whereArgs: [accountId],
      );
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AnalysisFailure.storage('Error clearing sync metadata: $e'),
      );
    }
  }

  @override
  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
