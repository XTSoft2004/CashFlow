import 'package:cash_flow/domain/models/cash_entry.dart';

/// Data-transfer representation isolating JSON/storage schema from domain models.
class CashEntryDto {
  const CashEntryDto({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.occurredAtIso,
    this.note,
    this.photoPaths = const [],
    this.latitude,
    this.longitude,
    this.locationName,
    this.walletName = 'Tiền mặt',
    this.toWalletName,
    this.tags = const [],
    this.source = 'manual',
    this.isPending = false,
  });

  factory CashEntryDto.fromJson(Map<String, Object?> json) {
    return CashEntryDto(
      id: json['id']! as String,
      title: json['title']! as String,
      amount: json['amount']! as int,
      type: json['type']! as String,
      category: json['category']! as String,
      occurredAtIso: json['occurred_at']! as String,
      note: json['note'] as String?,
      photoPaths:
          (json['photo_paths'] as List<Object?>?)?.cast<String>() ?? const [],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationName: json['location_name'] as String?,
      walletName: (json['wallet_name'] as String?) ?? 'Tiền mặt',
      toWalletName: json['to_wallet_name'] as String?,
      tags: (json['tags'] as List<Object?>?)?.cast<String>() ?? const [],
      source: (json['source'] as String?) ?? 'manual',
      isPending: (json['is_pending'] as bool?) ?? false,
    );
  }

  factory CashEntryDto.fromDomain(CashEntry entry) {
    return CashEntryDto(
      id: entry.id,
      title: entry.title,
      amount: entry.amount,
      type: entry.type.name,
      category: entry.category,
      occurredAtIso: entry.occurredAt.toIso8601String(),
      note: entry.note,
      photoPaths: entry.photoPaths,
      latitude: entry.latitude,
      longitude: entry.longitude,
      locationName: entry.locationName,
      walletName: entry.walletName,
      toWalletName: entry.toWalletName,
      tags: entry.tags,
      source: entry.source.name,
      isPending: entry.isPending,
    );
  }

  final String id;
  final String title;
  final int amount;
  final String type;
  final String category;
  final String occurredAtIso;
  final String? note;
  final List<String> photoPaths;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final String walletName;
  final String? toWalletName;
  final List<String> tags;
  final String source;
  final bool isPending;

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type,
      'category': category,
      'occurred_at': occurredAtIso,
      'note': note,
      'photo_paths': photoPaths,
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'wallet_name': walletName,
      'to_wallet_name': toWalletName,
      'tags': tags,
      'source': source,
      'is_pending': isPending,
    };
  }

  CashEntry toDomain() {
    return CashEntry(
      id: id,
      title: title,
      amount: amount,
      type: CashEntryType.values.byName(type),
      category: category,
      occurredAt: DateTime.parse(occurredAtIso),
      note: note,
      photoPaths: photoPaths,
      latitude: latitude,
      longitude: longitude,
      locationName: locationName,
      walletName: walletName,
      toWalletName: toWalletName,
      tags: tags,
      source: CashEntrySource.values.firstWhere(
        (s) => s.name == source,
        orElse: () => CashEntrySource.manual,
      ),
      isPending: isPending,
    );
  }
}
