import 'dart:async';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/models/cash_entry_dto.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

class InMemoryCashEntryRepository implements CashEntryRepository {
  InMemoryCashEntryRepository({required this._storage});

  final LocalCashStorageService _storage;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get onChanged => _changes.stream;

  @override
  Future<Result<List<CashEntry>, Exception>> fetchEntries() async {
    try {
      final dtos = await _storage.readAll();
      return Ok(dtos.map((dto) => dto.toDomain()).toList(growable: false));
    } on Exception catch (error) {
      return Err(error);
    }
  }

  @override
  Future<Result<void, Exception>> addEntry(CashEntry entry) async {
    try {
      await _storage.insert(CashEntryDto.fromDomain(entry));
      _changes.add(null);
      return const Ok(null);
    } on Exception catch (error) {
      return Err(error);
    }
  }

  @override
  Future<Result<void, Exception>> updateEntry(CashEntry entry) async {
    try {
      await _storage.update(CashEntryDto.fromDomain(entry));
      _changes.add(null);
      return const Ok(null);
    } on Exception catch (error) {
      return Err(error);
    }
  }

  @override
  Future<Result<void, Exception>> deleteEntry(String id) async {
    try {
      await _storage.removeById(id);
      _changes.add(null);
      return const Ok(null);
    } on Exception catch (error) {
      return Err(error);
    }
  }
}
