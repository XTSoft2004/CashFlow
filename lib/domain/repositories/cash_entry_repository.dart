import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Repository contract isolating presentation/domain from storage details.
abstract interface class CashEntryRepository {
  Future<Result<List<CashEntry>, Exception>> fetchEntries();
  Future<Result<void, Exception>> addEntry(CashEntry entry);
  Future<Result<void, Exception>> updateEntry(CashEntry entry);
  Future<Result<void, Exception>> deleteEntry(String id);
}
