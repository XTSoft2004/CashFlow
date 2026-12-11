import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

enum DateFilterPreset { all, today, thisWeek, thisMonth, thisYear }

/// Multi-criteria filter applied across Transaction List, Calendar, Map, and Stats.
@immutable
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.category,
    this.walletName,
    this.source,
    this.datePreset = DateFilterPreset.all,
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
    if (walletName != null && entry.walletName != walletName) return false;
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

    if (selectedYear != null && entry.occurredAt.year != selectedYear!) {
      return false;
    }
    if (selectedMonth != null && entry.occurredAt.month != selectedMonth!) {
      return false;
    }

    if (datePreset != DateFilterPreset.all) {
      final ref = now ?? DateTime.now();
      final d = entry.occurredAt;
      switch (datePreset) {
        case DateFilterPreset.all:
          break;
        case DateFilterPreset.today:
          if (d.year != ref.year || d.month != ref.month || d.day != ref.day) {
            return false;
          }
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
