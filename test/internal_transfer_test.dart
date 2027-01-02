import 'package:flutter_test/flutter_test.dart';
import 'package:cash_flow/core/utils/cash_entry_csv.dart';
import 'package:cash_flow/data/models/cash_entry_dto.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:flutter/material.dart';

void main() {
  group('Internal Transfer (CashEntryType.transfer)', () {
    final transfer = CashEntry(
      id: 'tx-transfer-1',
      title: 'Rút tiền ATM',
      amount: 500000,
      type: CashEntryType.transfer,
      category: 'Khác',
      occurredAt: DateTime(2026, 4, 15, 10, 30),
      walletName: 'Vietcombank',
      toWalletName: 'Tiền mặt',
    );

    test('signedAmount is 0 so transfers do not inflate income/expense', () {
      expect(transfer.signedAmount, 0);
    });

    test('CashEntryDto round-trips transfer & toWalletName', () {
      final dto = CashEntryDto.fromDomain(transfer);
      final json = dto.toJson();
      final decoded = CashEntryDto.fromJson(json).toDomain();
      expect(decoded.type, CashEntryType.transfer);
      expect(decoded.walletName, 'Vietcombank');
      expect(decoded.toWalletName, 'Tiền mặt');
      expect(decoded, transfer);
    });

    test('CashEntryCsv export & parse preserves transfer & to_wallet', () {
      final csv = CashEntryCsv.export([transfer]);
      final parsed = CashEntryCsv.parse(csv).entries;
      expect(parsed, hasLength(1));
      expect(parsed.first.type, CashEntryType.transfer);
      expect(parsed.first.walletName, 'Vietcombank');
      expect(parsed.first.toWalletName, 'Tiền mặt');
    });

    test('SettingsState.walletBalances moves funds from source to dest', () {
      final income = CashEntry(
        id: 'tx-inc',
        title: 'Lương',
        amount: 2000000,
        type: CashEntryType.income,
        category: 'Lương',
        occurredAt: DateTime(2026, 4, 1),
        walletName: 'Vietcombank',
      );
      final state = SettingsState(
        entries: [income, transfer],
        biometricLockEnabled: false,
        hideAmountOnLaunch: false,
        hideAmountInNotifications: false,
        themeMode: ThemeMode.system,
      );
      final balances = state.walletBalances;
      expect(balances['Vietcombank'], 1500000);
      expect(balances['Tiền mặt'], 500000);
    });

    test('TransactionFilter matches CashEntryType.transfer', () {
      const filter = TransactionFilter(type: CashEntryType.transfer);
      expect(filter.matches(transfer), isTrue);
    });
  });
}
