import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

enum DebugLogLevel { info, warn, error }

class DebugLogEntry {
  const DebugLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
    this.error,
    this.stackTrace,
  });

  final DateTime timestamp;
  final DebugLogLevel level;
  final String tag;
  final String message;
  final String? error;
  final String? stackTrace;

  String get formattedTime {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    final ms = timestamp.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  String get formattedDateTime {
    final y = timestamp.year.toString().padLeft(4, '0');
    final mo = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    return '$y-$mo-$d $formattedTime';
  }

  String formatLine() {
    final lvl = level.name.toUpperCase();
    final base = '[$formattedTime] [$lvl] [$tag] $message';
    if (error == null && stackTrace == null) return base;
    final buffer = StringBuffer(base);
    if (error != null) buffer.write(' | error: $error');
    if (stackTrace != null) {
      final firstLine = stackTrace!.split('\n').first.trim();
      if (firstLine.isNotEmpty) buffer.write(' | at: $firstLine');
    }
    return buffer.toString();
  }

  String formatDetail() {
    final lvl = level.name.toUpperCase();
    final buffer = StringBuffer('[$formattedDateTime] [$lvl] [$tag] $message');
    if (error != null && error!.isNotEmpty) {
      buffer.write('\n  Error: $error');
    }
    if (stackTrace != null && stackTrace!.isNotEmpty) {
      buffer.write('\n  StackTrace:\n');
      for (final line in stackTrace!.split('\n')) {
        if (line.trim().isNotEmpty) {
          buffer.write('    $line\n');
        }
      }
      return buffer.toString().trimRight();
    }
    return buffer.toString();
  }
}

class DebugLogService extends ChangeNotifier {
  DebugLogService._();

  static final DebugLogService instance = DebugLogService._();

  // shortcut: in-memory ring buffer capped at 500 entries, upgrade to file rotation if persistent crash logs are needed
  static const int _maxEntries = 500;

  final List<DebugLogEntry> _entries = <DebugLogEntry>[];

  List<DebugLogEntry> get entries => List<DebugLogEntry>.unmodifiable(_entries);

  void log(
    String tag,
    String message, {
    DebugLogLevel level = DebugLogLevel.info,
    String? error,
    String? stackTrace,
  }) {
    final entry = DebugLogEntry(
      timestamp: DateTime.now(),
      level: level,
      tag: tag,
      message: message,
      error: error,
      stackTrace: stackTrace,
    );
    _entries.add(entry);
    if (_entries.length > _maxEntries) {
      _entries.removeAt(0);
    }
    if (kDebugMode) {
      debugPrint(entry.formatLine());
    }
    notifyListeners();
  }

  void info(String tag, String message) =>
      log(tag, message, level: DebugLogLevel.info);

  void warn(String tag, String message) =>
      log(tag, message, level: DebugLogLevel.warn);

  void error(String tag, String message, [Object? err, StackTrace? stack]) {
    log(
      tag,
      message,
      level: DebugLogLevel.error,
      error: err?.toString(),
      stackTrace: stack?.toString(),
    );
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  String exportText() {
    const mode = kReleaseMode
        ? 'release'
        : (kProfileMode ? 'profile' : 'debug');
    final os = kIsWeb
        ? 'web'
        : '${Platform.operatingSystem} (${Platform.operatingSystemVersion})';
    final errorCount =
        _entries.where((e) => e.level == DebugLogLevel.error).length;
    final warnCount =
        _entries.where((e) => e.level == DebugLogLevel.warn).length;

    final header = StringBuffer()
      ..writeln('=== CashFlow Debug Report ===')
      ..writeln('Exported: ${DateTime.now().toIso8601String()}')
      ..writeln('Build Mode: $mode')
      ..writeln('Platform: $os')
      ..writeln(
        'Entries: ${_entries.length} (Errors: $errorCount, Warnings: $warnCount)',
      )
      ..writeln('=============================');

    if (_entries.isEmpty) {
      header.writeln('(No log entries)');
      return header.toString();
    }

    for (final entry in _entries) {
      header.writeln(entry.formatDetail());
    }
    return header.toString();
  }
}
