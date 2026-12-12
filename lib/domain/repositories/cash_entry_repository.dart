import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Repository contract isolating presentation/domain from storage details.
abstract interface class CashEntryRepository {
  Stream<void> get onChanged;
  Future<Result<List<CashEntry>, Exception>> fetchEntries();
  Future<Result<void, Exception>> addEntry(CashEntry entry);
  Future<Result<void, Exception>> updateEntry(CashEntry entry);
  Future<Result<void, Exception>> deleteEntry(String id);
}

typedef AutoImportResult = ({CashEntry entry, bool wasDuplicate});

/// Persistence for bank notifications and email. Source keys are retained
/// after ledger deletion so replay cannot recreate a deleted entry.
abstract interface class AutoImportRepository {
  Future<Result<List<CashEntry>, Exception>> fetchAutoImportCandidates({
    required String walletName,
    required DateTime occurredAt,
  });

  Future<Result<AutoImportResult, Exception>> commitAutoImport({
    required CashEntry entry,
    required List<String> eventKeys,
    CashEntry? duplicate,
    bool completesDraft = false,
  });
}

typedef CashPeriodTotals = ({
  int todayExpense,
  int todayCount,
  int monthExpense,
  int monthIncome,
});

abstract interface class CashPeriodSummaryRepository {
  Future<Result<CashPeriodTotals, Exception>> fetchPeriodTotals(DateTime day);
}
