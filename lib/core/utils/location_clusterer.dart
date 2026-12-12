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
  int get totalIncome => entries
      .where((e) => e.type == CashEntryType.income)
      .fold(0, (sum, e) => sum + e.amount);
  int get totalExpense => entries
      .where((e) => e.type == CashEntryType.expense)
      .fold(0, (sum, e) => sum + e.amount);
  int get netAmount => totalIncome - totalExpense;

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
    final groups = groupNearby(
      geoEntries,
      (entry) => (entry.latitude!, entry.longitude!),
      radiusKm: radiusKm,
    );
    final clusters = <LocationCluster>[];
    for (final group in groups) {
      final avgLat =
          group.fold<double>(0, (s, e) => s + e.latitude!) / group.length;
      final avgLng = meanLongitude(group.map((entry) => entry.longitude!));

      clusters.add(
        LocationCluster(latitude: avgLat, longitude: avgLng, entries: group),
      );
    }

    return clusters;
  }

  static const _earthRadiusKm = 6371.0;

  /// Unit-sphere cells find candidates without scanning every other marker.
  /// Haversine still decides inclusion and groups retain original order.
  static List<List<T>> groupNearby<T>(
    List<T> items,
    (double, double) Function(T) coordinates, {
    required double radiusKm,
  }) {
    if (items.length < 2 || radiusKm < 0 || !radiusKm.isFinite) {
      return [
        for (final item in items) [item],
      ];
    }
    final width = math.max(
      1e-10,
      2 * math.sin(math.min(math.pi, radiusKm / _earthRadiusKm) / 2),
    );
    final points = items.map(coordinates).toList(growable: false);
    final cells = <(int, int, int), List<int>>{};
    final keys = <(int, int, int)?>[];
    for (final (index, point) in points.indexed) {
      final (latitude, longitude) = point;
      if (!latitude.isFinite || !longitude.isFinite) {
        keys.add(null);
        continue;
      }
      final lat = _toRad(latitude);
      final lon = _toRad(longitude);
      final key = (
        (math.cos(lat) * math.cos(lon) / width).floor(),
        (math.cos(lat) * math.sin(lon) / width).floor(),
        (math.sin(lat) / width).floor(),
      );
      keys.add(key);
      cells.putIfAbsent(key, () => []).add(index);
    }

    final visited = List<bool>.filled(items.length, false);
    final groups = <List<T>>[];
    for (var i = 0; i < items.length; i++) {
      if (visited[i]) continue;
      visited[i] = true;
      final key = keys[i];
      final members = <int>[i];
      if (key != null) {
        final (x, y, z) = key;
        final (lat, lon) = points[i];
        for (var dx = -1; dx <= 1; dx++) {
          for (var dy = -1; dy <= 1; dy++) {
            for (var dz = -1; dz <= 1; dz++) {
              final candidates = cells[(x + dx, y + dy, z + dz)];
              if (candidates == null) continue;
              for (final j in candidates) {
                if (visited[j]) continue;
                final (otherLat, otherLon) = points[j];
                if (haversineKm(lat, lon, otherLat, otherLon) <= radiusKm) {
                  visited[j] = true;
                  members.add(j);
                }
              }
            }
          }
        }
        members.sort();
      }
      groups.add([for (final index in members) items[index]]);
    }
    return groups;
  }

  static double meanLongitude(Iterable<double> longitudes) {
    var x = 0.0;
    var y = 0.0;
    for (final longitude in longitudes) {
      x += math.cos(_toRad(longitude));
      y += math.sin(_toRad(longitude));
    }
    return math.atan2(y, x) * 180 / math.pi;
  }

  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c =
        2 *
        math.atan2(
          math.sqrt(a.clamp(0.0, 1.0)),
          math.sqrt((1 - a).clamp(0.0, 1.0)),
        );
    return _earthRadiusKm * c;
  }

  static double _toRad(double deg) => deg * (math.pi / 180.0);
}
