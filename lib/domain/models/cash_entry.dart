import 'package:flutter/foundation.dart';

enum CashEntryType { income, expense, transfer }

enum CashEntrySource { manual, bankNotification, gmail, vietQr }

/// Immutable domain entity representing a single cash flow transaction.
@immutable
class CashEntry {
  const CashEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.occurredAt,
    this.note,
    this.photoPaths = const [],
    this.latitude,
    this.longitude,
    this.locationName,
    this.walletName = 'Tiền mặt',
    this.toWalletName,
    this.tags = const [],
    this.source = CashEntrySource.manual,
    this.isPending = false,
  }) : assert(amount >= 0, 'Amount must be non-negative');

  final String id;
  final String title;
  final int amount;
  final CashEntryType type;
  final String category;
  final DateTime occurredAt;
  final String? note;
  final List<String> photoPaths;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final String walletName;
  final String? toWalletName;
  final List<String> tags;
  final CashEntrySource source;
  final bool isPending;

  int get signedAmount => switch (type) {
    CashEntryType.income => amount,
    CashEntryType.expense => -amount,
    CashEntryType.transfer => 0,
  };
  bool get hasLocation => latitude != null && longitude != null;
  bool get hasPhotos => photoPaths.isNotEmpty;

  CashEntry copyWith({
    String? id,
    String? title,
    int? amount,
    CashEntryType? type,
    String? category,
    DateTime? occurredAt,
    String? note,
    List<String>? photoPaths,
    double? latitude,
    double? longitude,
    String? locationName,
    String? walletName,
    String? toWalletName,
    List<String>? tags,
    CashEntrySource? source,
    bool? isPending,
  }) {
    return CashEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      photoPaths: photoPaths ?? this.photoPaths,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      walletName: walletName ?? this.walletName,
      toWalletName: toWalletName ?? this.toWalletName,
      tags: tags ?? this.tags,
      source: source ?? this.source,
      isPending: isPending ?? this.isPending,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CashEntry &&
            other.id == id &&
            other.title == title &&
            other.amount == amount &&
            other.type == type &&
            other.category == category &&
            other.occurredAt == occurredAt &&
            other.note == note &&
            listEquals(other.photoPaths, photoPaths) &&
            other.latitude == latitude &&
            other.longitude == longitude &&
            other.locationName == locationName &&
            other.walletName == walletName &&
            other.toWalletName == toWalletName &&
            listEquals(other.tags, tags) &&
            other.source == source &&
            other.isPending == isPending;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    amount,
    type,
    category,
    occurredAt,
    note,
    Object.hashAll(photoPaths),
    latitude,
    longitude,
    locationName,
    walletName,
    toWalletName,
    Object.hashAll(tags),
    source,
    isPending,
  );
}
