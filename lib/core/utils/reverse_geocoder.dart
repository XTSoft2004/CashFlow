import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Reverse-geocodes GPS coordinates into a concise Vietnamese street address
/// using OpenStreetMap Nominatim, with an in-memory cache and coordinate fallback.
abstract final class ReverseGeocoder {
  static final Map<String, String> _cache = {};
  static final Map<String, Future<String>> _inFlight = {};
  static final Set<String> _backfilledIds = {};

  /// Resolves legacy entries whose locationName is missing or `'Vị trí hiện tại'`
  /// once in the background and persists them via [onResolved].
  static Future<void> backfillMissingAddresses(
    List<CashEntry> entries,
    Future<void> Function(CashEntry updated) onResolved,
  ) async {
    if (_isTest) return;
    for (final entry in entries) {
      final raw = entry.locationName?.trim() ?? '';
      final needsResolve =
          entry.hasLocation && (raw.isEmpty || raw == 'Vị trí hiện tại');
      if (!needsResolve || _backfilledIds.contains(entry.id)) continue;
      _backfilledIds.add(entry.id);

      final resolved = await reverse(entry.latitude!, entry.longitude!);
      final fallback = formatCoordinates(entry.latitude!, entry.longitude!);
      if (resolved != fallback && resolved != raw) {
        await onResolved(entry.copyWith(locationName: resolved));
      }
    }
  }

  static bool get _isTest {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return true;
    }
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  static String _cacheKey(double lat, double lon) =>
      '${lat.toStringAsFixed(5)},${lon.toStringAsFixed(5)}';

  static String formatCoordinates(double lat, double lon) =>
      '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

  /// Returns a cached address if already resolved, or null.
  static String? getCached(double lat, double lon) =>
      _cache[_cacheKey(lat, lon)];

  /// Resolves [lat], [lon] to a human-readable address, caching the result.
  static Future<String> reverse(double lat, double lon) {
    final key = _cacheKey(lat, lon);
    final cached = _cache[key];
    if (cached != null) return Future.value(cached);
    if (_isTest) return Future.value(formatCoordinates(lat, lon));

    return _inFlight.putIfAbsent(key, () async {
      try {
        final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
          'format': 'jsonv2',
          'lat': lat.toString(),
          'lon': lon.toString(),
          'accept-language': 'vi',
          'addressdetails': '1',
        });
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 5);
        try {
          final request = await client.getUrl(uri);
          request.headers.set(HttpHeaders.userAgentHeader, 'CashFlowApp/1.0');
          final response = await request
              .close()
              .timeout(const Duration(seconds: 5));
          if (response.statusCode == HttpStatus.ok) {
            final body = await response.transform(utf8.decoder).join();
            final decoded = jsonDecode(body);
            if (decoded is Map<String, dynamic>) {
              final formatted = formatNominatimResponse(decoded, lat, lon);
              _cache[key] = formatted;
              return formatted;
            }
          }
        } finally {
          client.close(force: true);
        }
      } catch (_) {
        // Offline or timeout: fall back to coordinates below.
      } finally {
        final _ = _inFlight.remove(key);
      }
      return formatCoordinates(lat, lon);
    });
  }

  /// Extracts a concise Vietnamese address from a Nominatim JSON payload.
  static String formatNominatimResponse(
    Map<String, dynamic> json,
    double lat,
    double lon,
  ) {
    final address = json['address'];
    if (address is Map<String, dynamic>) {
      final houseNumber = _pick(address, ['house_number']);
      final road = _pick(address, ['road', 'pedestrian', 'footway']);
      final street = [houseNumber, road]
          .where((s) => s.isNotEmpty)
          .join(' ')
          .trim();

      final ward = _pick(address, [
        'suburb',
        'quarter',
        'neighbourhood',
        'village',
      ]);
      final district = _pick(address, [
        'city_district',
        'district',
        'county',
        'town',
      ]);
      final city = _pick(address, ['city', 'state', 'province']);

      final parts = <String>[
        if (street.isNotEmpty) street,
        if (ward.isNotEmpty && ward != street) ward,
        if (district.isNotEmpty && district != ward) district,
        if (city.isNotEmpty && city != district) city,
      ];
      if (parts.isNotEmpty) {
        return parts.take(3).join(', ');
      }
    }

    final displayName = json['display_name'];
    if (displayName is String && displayName.trim().isNotEmpty) {
      return displayName
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .take(3)
          .join(', ');
    }

    return formatCoordinates(lat, lon);
  }

  static String _pick(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }
}
