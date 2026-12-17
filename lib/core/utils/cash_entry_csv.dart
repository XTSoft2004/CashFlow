import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:cash_flow/domain/models/cash_entry.dart';

/// RFC 4180 CSV encoder/decoder for [CashEntry] with embedded Base64 photos.
abstract final class CashEntryCsv {
  static const _header =
      'id,title,amount,signed_amount,type,category,wallet,to_wallet,tags,'
      'occurred_at,location_name,latitude,longitude,maps_url,'
      'photo_count,photo_paths,photos_base64,source,is_pending,note';

  /// Exports [entries] to CSV, embedding existing local photos as Base64.
  static String export(List<CashEntry> entries) {
    final buffer = StringBuffer('$_header\n');
    for (final e in entries) {
      final mapsUrl = e.hasLocation
          ? 'https://maps.google.com/?q=${e.latitude},${e.longitude}'
          : '';
      final encodedPhotos = _encodePhotosBase64(e.photoPaths);
      final cells = <String>[
        e.id,
        e.title,
        e.amount.toString(),
        e.signedAmount.toString(),
        e.type.name,
        e.category,
        e.walletName,
        e.toWalletName ?? '',
        e.tags.join(';'),
        e.occurredAt.toIso8601String(),
        e.locationName ?? '',
        e.latitude?.toString() ?? '',
        e.longitude?.toString() ?? '',
        mapsUrl,
        e.photoPaths.length.toString(),
        e.photoPaths.join(';'),
        encodedPhotos,
        e.source.name,
        e.isPending.toString(),
        e.note ?? '',
      ];
      buffer.writeln(cells.map(_escapeCell).join(','));
    }
    return buffer.toString();
  }

  /// Parses CSV exported by [export], restoring Base64 photos into [photoOutputDir].
  static List<CashEntry> parse(String csv, {String? photoOutputDir}) {
    final rows = _parseRows(csv);
    if (rows.length < 2) return const [];

    final header = rows.first
        .map((h) => h.replaceFirst('\uFEFF', '').trim())
        .toList(growable: false);
    final col = <String, int>{
      for (var i = 0; i < header.length; i++) header[i]: i,
    };
    if (!col.containsKey('title') || !col.containsKey('amount')) {
      return const [];
    }

    String cell(List<String> row, String name) {
      final idx = col[name];
      if (idx == null || idx >= row.length) return '';
      return row[idx];
    }

    final result = <CashEntry>[];
    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.isEmpty || (row.length == 1 && row.first.trim().isEmpty)) {
        continue;
      }
      final title = cell(row, 'title').trim();
      final amount = int.tryParse(cell(row, 'amount').trim());
      if (title.isEmpty || amount == null || amount < 0) continue;

      final rawId = cell(row, 'id').trim();
      final id = rawId.isNotEmpty
          ? rawId
          : 'csv-${DateTime.now().microsecondsSinceEpoch}-$r';

      final typeStr = cell(row, 'type').trim();
      final type = CashEntryType.values.firstWhere(
        (t) => t.name == typeStr,
        orElse: () => CashEntryType.expense,
      );

      final sourceStr = cell(row, 'source').trim();
      final source = CashEntrySource.values.firstWhere(
        (s) => s.name == sourceStr,
        orElse: () => CashEntrySource.manual,
      );

      final occurredAt =
          DateTime.tryParse(cell(row, 'occurred_at').trim()) ?? DateTime.now();

      final rawTags = cell(row, 'tags').trim();
      final tags = rawTags.isEmpty
          ? const <String>[]
          : rawTags
                .split(';')
                .map((t) => t.trim())
                .where((t) => t.isNotEmpty)
                .toList(growable: false);

      final locName = cell(row, 'location_name').trim();
      final lat = double.tryParse(cell(row, 'latitude').trim());
      final lng = double.tryParse(cell(row, 'longitude').trim());

      final rawBase64 = cell(row, 'photos_base64').trim();
      var photoPaths = _decodePhotosBase64(
        rawBase64,
        entryId: id,
        photoOutputDir: photoOutputDir,
      );
      if (photoPaths.isEmpty) {
        final rawPaths = cell(row, 'photo_paths').trim();
        if (rawPaths.isNotEmpty) {
          photoPaths = rawPaths
              .split(';')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(growable: false);
        }
      }

      final note = cell(row, 'note');
      final toWallet = cell(row, 'to_wallet').trim();
      result.add(
        CashEntry(
          id: id,
          title: title,
          amount: amount,
          type: type,
          category: cell(row, 'category').trim().ifEmpty('Other'),
          occurredAt: occurredAt,
          note: note.isEmpty ? null : note,
          photoPaths: photoPaths,
          latitude: lat,
          longitude: lng,
          locationName: locName.isEmpty ? null : locName,
          walletName: cell(row, 'wallet').trim().ifEmpty('Tiền mặt'),
          toWalletName: toWallet.isEmpty ? null : toWallet,
          tags: tags,
          source: source,
          isPending: cell(row, 'is_pending').trim().toLowerCase() == 'true',
        ),
      );
    }
    return result;
  }

  static String _encodePhotosBase64(List<String> photoPaths) {
    if (kIsWeb || photoPaths.isEmpty) return '';
    final encoded = <String>[];
    for (final path in photoPaths) {
      if (path.isEmpty || path.startsWith('receipt_')) continue;
      final file = File(path);
      if (!file.existsSync()) continue;
      try {
        final bytes = file.readAsBytesSync();
        if (bytes.isEmpty) continue;
        final ext = p
            .extension(path)
            .replaceFirst('.', '')
            .toLowerCase()
            .ifEmpty('jpg');
        encoded.add('$ext:${base64Encode(bytes)}');
      } catch (_) {
        // Skip unreadable local files so export still succeeds.
      }
    }
    return encoded.join(';');
  }

  static List<String> _decodePhotosBase64(
    String raw, {
    required String entryId,
    required String? photoOutputDir,
  }) {
    if (kIsWeb || raw.isEmpty || photoOutputDir == null || photoOutputDir.isEmpty) {
      return const [];
    }
    final dir = Directory(photoOutputDir);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final safeId = entryId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final paths = <String>[];
    final items = raw.split(';');
    for (var i = 0; i < items.length; i++) {
      final token = items[i].trim();
      if (token.isEmpty) continue;
      final colonIdx = token.indexOf(':');
      final ext = colonIdx > 0 && colonIdx <= 6
          ? token.substring(0, colonIdx).replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').ifEmpty('jpg')
          : 'jpg';
      final b64 = colonIdx > 0 && colonIdx <= 6
          ? token.substring(colonIdx + 1)
          : token;
      try {
        final bytes = base64Decode(b64);
        if (bytes.isEmpty) continue;
        final outPath = p.join(dir.path, '${safeId}_$i.$ext');
        File(outPath).writeAsBytesSync(bytes, flush: true);
        paths.add(outPath);
      } catch (_) {
        // Ignore corrupted base64 photo entry.
      }
    }
    return paths;
  }

  static String _escapeCell(String value) {
    final needsQuote = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuote) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  static List<List<String>> _parseRows(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;
    var i = 0;

    while (i < input.length) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            cell.write('"');
            i += 2;
            continue;
          }
          inQuotes = false;
          i++;
          continue;
        }
        cell.write(ch);
        i++;
      } else {
        if (ch == '"') {
          inQuotes = true;
          i++;
        } else if (ch == ',') {
          row.add(cell.toString());
          cell.clear();
          i++;
        } else if (ch == '\r' || ch == '\n') {
          if (ch == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
            i++;
          }
          row.add(cell.toString());
          cell.clear();
          rows.add(row);
          row = <String>[];
          i++;
        } else {
          cell.write(ch);
          i++;
        }
      }
    }

    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      rows.add(row);
    }
    return rows;
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
