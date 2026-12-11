import 'dart:math' as math;
import 'package:cash_flow/domain/models/cash_entry.dart';

/// A geographic cluster of nearby [CashEntry] items for the map view.
class LocationCluster {
  const LocationCluster({
    required this.latitude,
    required this.longitude,
    required this.entries,
  });

  final double latitude;
  final double longitude;
  final List<CashEntry> entries;

  int get count => entries.length;
  bool get isCluster => entries.length > 1;
  int get totalExpense => entries
      .where((e) => e.type == CashEntryType.expense)
      .fold(0, (sum, e) => sum + e.amount);

  String get displayLabel {
    if (entries.length == 1) {
      return entries.first.locationName ?? entries.first.title;
    }
    final firstLoc = entries.first.locationName;
    if (firstLoc != null && firstLoc.isNotEmpty) {
      return '$firstLoc (+${entries.length - 1})';
    }
    return '${entries.length} giao dịch gần nhau';
  }
}

/// Groups nearby geo-tagged transactions within [radiusKm] into clusters.
abstract final class LocationClusterer {
  static List<LocationCluster> cluster(
    List<CashEntry> entries, {
    double radiusKm = 1.5,
  }) {
    final geoEntries = entries.where((e) => e.hasLocation).toList();
    final visited = List<bool>.filled(geoEntries.length, false);
    final clusters = <LocationCluster>[];

    for (var i = 0; i < geoEntries.length; i++) {
      if (visited[i]) continue;
      visited[i] = true;

      final anchor = geoEntries[i];
      final group = <CashEntry>[anchor];

      for (var j = i + 1; j < geoEntries.length; j++) {
        if (visited[j]) continue;
        final candidate = geoEntries[j];
        final distance = _haversineKm(
          anchor.latitude!,
          anchor.longitude!,
          candidate.latitude!,
          candidate.longitude!,
        );
        if (distance <= radiusKm) {
          visited[j] = true;
          group.add(candidate);
        }
      }

      final avgLat =
          group.fold<double>(0, (s, e) => s + e.latitude!) / group.length;
      final avgLng =
          group.fold<double>(0, (s, e) => s + e.longitude!) / group.length;

      clusters.add(
        LocationCluster(latitude: avgLat, longitude: avgLng, entries: group),
      );
    }

    return clusters;
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _toRad(double deg) => deg * (math.pi / 180.0);
}
