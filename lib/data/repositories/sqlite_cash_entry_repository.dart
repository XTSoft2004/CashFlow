import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/models/cash_entry_dto.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

class SqliteCashEntryRepository
    implements
        CashEntryRepository,
        AutoImportRepository,
        CashPeriodSummaryRepository {
  SqliteCashEntryRepository({required this._database});

  final AppDatabase _database;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  List<CashEntry>? _snapshot;
  int _snapshotRevision = -1;
  Future<Result<List<CashEntry>, Exception>>? _pendingRead;

  void _publishWrite() {
    _database.notifyLedgerWrite();
    _snapshot = null;
    _changes.add(null);
  }

  @override
  Stream<void> get onChanged => _changes.stream;

  @override
  Future<Result<List<CashEntry>, Exception>> fetchEntries() {
    final cached = _snapshot;
    if (cached != null && _snapshotRevision == _database.ledgerRevision) {
      return Future.value(Ok(cached));
    }
    return _pendingRead ??= _readLatest().whenComplete(
      () => _pendingRead = null,
    );
  }

  Future<Result<List<CashEntry>, Exception>> _readLatest() async {
    try {
      final db = await _database.database;
      while (true) {
        final revision = _database.ledgerRevision;
        final rows = await db.query(
          'cash_entries',
          orderBy: 'occurred_at DESC, id DESC',
        );
        final entries = rows.length > 512
            ? await _decodeInBackground(rows)
            : _decodeRows(rows);
        if (revision != _database.ledgerRevision) continue;
        _snapshot = entries;
        _snapshotRevision = revision;
        return Ok(entries);
      }
    } on Exception catch (e) {
      return Err(e);
    }
  }

  static List<CashEntry> _decodeRows(List<Map<String, Object?>> rows) =>
      List.unmodifiable(rows.map(_rowToDomain));

  static Future<List<CashEntry>> _decodeInBackground(
    List<Map<String, Object?>> rows,
  ) {
    final transferable = rows
        .map(Map<String, Object?>.of)
        .toList(growable: false);
    return Isolate.run(() => _decodeRows(transferable));
  }

  @override
  Future<Result<void, Exception>> addEntry(CashEntry entry) async {
    try {
      final db = await _database.database;
      await db.insert(
        'cash_entries',
        _domainToRow(entry),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _publishWrite();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> updateEntry(CashEntry entry) async {
    try {
      final db = await _database.database;
      await db.update(
        'cash_entries',
        _domainToRow(entry),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      _publishWrite();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteEntry(String id) async {
    try {
      final db = await _database.database;
      await db.delete('cash_entries', where: 'id = ?', whereArgs: [id]);
      _publishWrite();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<CashPeriodTotals, Exception>> fetchPeriodTotals(
    DateTime day,
  ) async {
    try {
      final db = await _database.database;
      String boundary(int year, int month, [int date = 1]) =>
          DateTime.utc(year, month, date).toIso8601String().split('T').first;
      final today = boundary(day.year, day.month, day.day);
      final tomorrow = boundary(day.year, day.month, day.day + 1);
      final thisMonth = boundary(day.year, day.month);
      final nextMonth = boundary(day.year, day.month + 1);
      final rows = await db.rawQuery(
        """
        SELECT
          COALESCE(SUM(CASE WHEN occurred_at >= ?1 AND occurred_at < ?2 AND type = 'expense'
            THEN amount ELSE 0 END), 0) AS today_expense,
          COALESCE(SUM(CASE WHEN occurred_at >= ?1 AND occurred_at < ?2
            THEN 1 ELSE 0 END), 0) AS today_count,
          COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS month_expense,
          COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS month_income
        FROM cash_entries
        WHERE occurred_at >= ?3 AND occurred_at < ?4 AND is_pending = 0
      """,
        [today, tomorrow, thisMonth, nextMonth],
      );
      final totals = rows.single;
      return Ok((
        todayExpense: totals['today_expense'] as int,
        todayCount: totals['today_count'] as int,
        monthExpense: totals['month_expense'] as int,
        monthIncome: totals['month_income'] as int,
      ));
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<List<CashEntry>, Exception>> fetchAutoImportCandidates({
    required String walletName,
    required DateTime occurredAt,
  }) async {
    try {
      final db = await _database.database;
      // Legacy rows can contain either local or UTC ISO dates.
      final start = occurredAt
          .subtract(const Duration(days: 2))
          .toIso8601String();
      final end = occurredAt.add(const Duration(days: 2)).toIso8601String();
      final rows = await db.query(
        'cash_entries',
        where: 'wallet_name = ? COLLATE NOCASE AND occurred_at BETWEEN ? AND ?',
        whereArgs: [walletName, start, end],
      );
      return Ok(rows.map(_rowToDomain).toList(growable: false));
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<AutoImportResult, Exception>> commitAutoImport({
    required CashEntry entry,
    required List<String> eventKeys,
    CashEntry? duplicate,
    bool completesDraft = false,
  }) async {
    try {
      final db = await _database.database;
      final result = await db.transaction<AutoImportResult>((txn) async {
        String? existingId;
        for (final key in eventKeys) {
          final matching = await txn.query(
            'bank_import_events',
            columns: ['entry_id'],
            where: 'event_key = ?',
            whereArgs: [key],
          );
          if (matching.isEmpty) continue;
          final id = matching.single['entry_id']! as String;
          if (existingId != null && existingId != id) {
            throw Exception(
              'Bank import identities refer to different entries',
            );
          }
          existingId = id;
        }
        CashEntry? existing = duplicate;
        if (existingId != null) {
          final rows = await txn.query(
            'cash_entries',
            where: 'id = ?',
            whereArgs: [existingId],
          );
          existing = rows.isEmpty ? entry : _rowToDomain(rows.single);
        } else if (existing == null) {
          if (completesDraft) {
            final count = await txn.update(
              'cash_entries',
              _domainToRow(entry),
              where: 'id = ? AND is_pending = 1 AND source = ?',
              whereArgs: [entry.id, CashEntrySource.vietQr.name],
            );
            if (count != 1) {
              throw Exception('VietQR draft changed during import');
            }
          } else {
            await txn.insert('cash_entries', _domainToRow(entry));
          }
        }
        for (final key in eventKeys) {
          await txn.insert('bank_import_events', {
            'event_key': key,
            'entry_id': existingId ?? existing?.id ?? entry.id,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        return (entry: existing ?? entry, wasDuplicate: existing != null);
      });
      if (!result.wasDuplicate) _publishWrite();
      return Ok(result);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  Map<String, Object?> _domainToRow(CashEntry entry) {
    final dto = CashEntryDto.fromDomain(entry);
    return {
      'id': dto.id,
      'title': dto.title,
      'amount': dto.amount,
      'type': dto.type,
      'category': dto.category,
      'occurred_at': dto.occurredAtIso,
      'note': dto.note,
      'photo_paths': jsonEncode(dto.photoPaths),
      'latitude': dto.latitude,
      'longitude': dto.longitude,
      'location_name': dto.locationName,
      'wallet_name': dto.walletName,
      'to_wallet_name': dto.toWalletName,
      'tags': jsonEncode(dto.tags),
      'source': dto.source,
      'is_pending': dto.isPending ? 1 : 0,
    };
  }

  static CashEntry _rowToDomain(Map<String, Object?> row) {
    final photoRaw = row['photo_paths'] as String?;
    final tagsRaw = row['tags'] as String?;
    final dto = CashEntryDto(
      id: row['id']! as String,
      title: row['title']! as String,
      amount: row['amount']! as int,
      type: row['type']! as String,
      category: row['category']! as String,
      occurredAtIso: row['occurred_at']! as String,
      note: row['note'] as String?,
      photoPaths: photoRaw != null
          ? (jsonDecode(photoRaw) as List<dynamic>).cast<String>()
          : const [],
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      locationName: row['location_name'] as String?,
      walletName: (row['wallet_name'] as String?) ?? 'Tiền mặt',
      toWalletName: row['to_wallet_name'] as String?,
      tags: tagsRaw != null
          ? (jsonDecode(tagsRaw) as List<dynamic>).cast<String>()
          : const [],
      source: (row['source'] as String?) ?? 'manual',
      isPending: ((row['is_pending'] as int?) ?? 0) == 1,
    );
    return dto.toDomain();
  }
}
