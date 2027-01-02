import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';

enum DateFilterPreset {
  all,
  today,
  yesterday,
  last7Days,
  last30Days,
  thisWeek,
  thisMonth,
  lastMonth,
  thisYear,
}

extension DateFilterPresetLabel on DateFilterPreset {
  String get label => switch (this) {
    DateFilterPreset.all => 'Tất cả',
    DateFilterPreset.today => 'Hôm nay',
    DateFilterPreset.yesterday => 'Hôm qua',
    DateFilterPreset.last7Days => '7 ngày qua',
    DateFilterPreset.last30Days => '30 ngày qua',
    DateFilterPreset.thisWeek => 'Tuần này',
    DateFilterPreset.thisMonth => 'Tháng này',
    DateFilterPreset.lastMonth => 'Tháng trước',
    DateFilterPreset.thisYear => 'Năm nay',
  };
}

/// Multi-criteria filter applied across Transaction List, Calendar, Map, and Stats.
@immutable
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.category,
    this.walletName,
    this.source,
    this.datePreset = DateFilterPreset.all,
    this.startDate,
    this.endDate,
    this.selectedYear,
    this.selectedMonth,
    this.onlyWithPhotos = false,
    this.onlyWithLocation = false,
    this.minAmount,
    this.maxAmount,
    this.searchQuery = '',
  });

  final CashEntryType? type;
  final String? category;
  final String? walletName;
  final CashEntrySource? source;
  final DateFilterPreset datePreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? selectedYear;
  final int? selectedMonth;
  final bool onlyWithPhotos;
  final bool onlyWithLocation;
  final int? minAmount;
  final int? maxAmount;
  final String searchQuery;

  bool get isDefault =>
      type == null &&
      category == null &&
      walletName == null &&
      source == null &&
      datePreset == DateFilterPreset.all &&
      startDate == null &&
      endDate == null &&
      selectedYear == null &&
      selectedMonth == null &&
      !onlyWithPhotos &&
      !onlyWithLocation &&
      minAmount == null &&
      maxAmount == null &&
      searchQuery.trim().isEmpty;

  int get activeCount {
    var count = 0;
    if (type != null) count++;
    if (category != null) count++;
    if (walletName != null) count++;
    if (source != null) count++;
    if (datePreset != DateFilterPreset.all) count++;
    if (startDate != null || endDate != null) count++;
    if (selectedYear != null) count++;
    if (selectedMonth != null) count++;
    if (onlyWithPhotos) count++;
    if (onlyWithLocation) count++;
    if (minAmount != null || maxAmount != null) count++;
    if (searchQuery.trim().isNotEmpty) count++;
    return count;
  }

  bool matches(CashEntry entry, {DateTime? now}) {
    if (type != null && entry.type != type) return false;
    if (category != null && entry.category != category) return false;
    if (walletName != null &&
        entry.walletName != walletName &&
        entry.toWalletName != walletName) {
      return false;
    }
    if (source != null && entry.source != source) return false;
    if (onlyWithPhotos && !entry.hasPhotos) return false;
    if (onlyWithLocation && !entry.hasLocation) return false;
    if (minAmount != null && entry.amount < minAmount!) return false;
    if (maxAmount != null && entry.amount > maxAmount!) return false;

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final inTitle = entry.title.toLowerCase().contains(query);
      final inNote = entry.note?.toLowerCase().contains(query) ?? false;
      final inLocation =
          entry.locationName?.toLowerCase().contains(query) ?? false;
      final inTags = entry.tags.any((t) => t.toLowerCase().contains(query));
      if (!inTitle && !inNote && !inLocation && !inTags) return false;
    }
    return _matchesDate(entry.occurredAt, now);
  }

  bool matchesTransfer(WalletTransfer transfer, {DateTime? now}) =>
      _matchesMove(
        kind: CashEntryType.transfer,
        wallets: [transfer.fromWallet, transfer.toWallet],
        amount: transfer.amount,
        text:
            'chuyển khoản ${transfer.fromWallet} ${transfer.toWallet} '
            '${transfer.note ?? ''}',
        at: transfer.occurredAt,
        now: now,
      );

  bool matchesDebt(DebtMove move, {DateTime? now}) {
    final DebtMove(:debt, :walletName, :payment) = move;
    final kind = payment != null
        ? 'trả nợ'
        : debt.direction == DebtDirection.lent
        ? 'cho vay'
        : 'đi vay';
    return _matchesMove(
      wallets: [?walletName],
      amount: move.amount,
      text: 'vay nợ $kind ${debt.person} ${walletName ?? ''} ${debt.note ?? ''}',
      at: move.occurredAt,
      now: now,
    );
  }

  /// Transfers and loans are neither income nor expense and have no category,
  /// source, photo or place, so asking for any of those leaves them out.
  bool _matchesMove({
    CashEntryType? kind,
    required List<String> wallets,
    required int amount,
    required String text,
    required DateTime at,
    DateTime? now,
  }) {
    if ((type != null && type != kind) ||
        category != null ||
        source != null ||
        onlyWithPhotos ||
        onlyWithLocation) {
      return false;
    }
    if (walletName != null && !wallets.contains(walletName)) return false;
    if (minAmount != null && amount < minAmount!) return false;
    if (maxAmount != null && amount > maxAmount!) return false;
    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty && !text.toLowerCase().contains(query)) return false;
    return _matchesDate(at, now);
  }

  bool _matchesDate(DateTime d, DateTime? now) {
    if (startDate != null) {
      final start = DateTime(startDate!.year, startDate!.month, startDate!.day);
      if (d.isBefore(start)) return false;
    }
    if (endDate != null) {
      final endExclusive = DateTime(
        endDate!.year,
        endDate!.month,
        endDate!.day,
      ).add(const Duration(days: 1));
      if (!d.isBefore(endExclusive)) return false;
    }
    if (selectedYear != null && d.year != selectedYear!) {
      return false;
    }
    if (selectedMonth != null && d.month != selectedMonth!) {
      return false;
    }

    if (datePreset != DateFilterPreset.all) {
      final ref = now ?? DateTime.now();
      switch (datePreset) {
        case DateFilterPreset.all:
          break;
        case DateFilterPreset.today:
          if (d.year != ref.year || d.month != ref.month || d.day != ref.day) {
            return false;
          }
        case DateFilterPreset.yesterday:
          final y = DateTime(ref.year, ref.month, ref.day).subtract(
            const Duration(days: 1),
          );
          if (d.year != y.year || d.month != y.month || d.day != y.day) {
            return false;
          }
        case DateFilterPreset.last7Days:
          final start = DateTime(
            ref.year,
            ref.month,
            ref.day,
          ).subtract(const Duration(days: 6));
          if (d.isBefore(start)) return false;
        case DateFilterPreset.last30Days:
          final start = DateTime(
            ref.year,
            ref.month,
            ref.day,
          ).subtract(const Duration(days: 29));
          if (d.isBefore(start)) return false;
        case DateFilterPreset.thisWeek:
          final startOfWeek = DateTime(
            ref.year,
            ref.month,
            ref.day,
          ).subtract(Duration(days: ref.weekday - 1));
          final endOfWeek = startOfWeek.add(const Duration(days: 7));
          if (d.isBefore(startOfWeek) || !d.isBefore(endOfWeek)) return false;
        case DateFilterPreset.thisMonth:
          if (d.year != ref.year || d.month != ref.month) return false;
        case DateFilterPreset.lastMonth:
          final prevMonth = DateTime(ref.year, ref.month - 1);
          if (d.year != prevMonth.year || d.month != prevMonth.month) {
            return false;
          }
        case DateFilterPreset.thisYear:
          if (d.year != ref.year) return false;
      }
    }

    return true;
  }

  TransactionFilter copyWith({
    CashEntryType? type,
    bool clearType = false,
    String? category,
    bool clearCategory = false,
    String? walletName,
    bool clearWallet = false,
    CashEntrySource? source,
    bool clearSource = false,
    DateFilterPreset? datePreset,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDateRange = false,
    int? selectedYear,
    bool clearYear = false,
    int? selectedMonth,
    bool clearMonth = false,
    bool? onlyWithPhotos,
    bool? onlyWithLocation,
    int? minAmount,
    bool clearMinAmount = false,
    int? maxAmount,
    bool clearMaxAmount = false,
    String? searchQuery,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      category: clearCategory ? null : (category ?? this.category),
      walletName: clearWallet ? null : (walletName ?? this.walletName),
      source: clearSource ? null : (source ?? this.source),
      datePreset: datePreset ?? this.datePreset,
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      selectedYear: clearYear ? null : (selectedYear ?? this.selectedYear),
      selectedMonth: clearMonth ? null : (selectedMonth ?? this.selectedMonth),
      onlyWithPhotos: onlyWithPhotos ?? this.onlyWithPhotos,
      onlyWithLocation: onlyWithLocation ?? this.onlyWithLocation,
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}
