import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

@immutable
class SyncDateRange {
  const SyncDateRange({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  DateTime get startOfFrom => DateTime(from.year, from.month, from.day);
  DateTime get endInclusiveDay => DateTime(to.year, to.month, to.day);
  DateTime get endExclusive => endInclusiveDay.add(const Duration(days: 1));

  SyncDateRange normalized() {
    final a = startOfFrom;
    final b = endInclusiveDay;
    return a.isAfter(b)
        ? SyncDateRange(from: b, to: a)
        : SyncDateRange(from: a, to: b);
  }

  bool contains(DateTime timestamp) {
    final local = timestamp.toLocal();
    return !local.isBefore(startOfFrom) && local.isBefore(endExclusive);
  }

  bool includesToday({DateTime? now}) {
    final ref = (now ?? DateTime.now()).toLocal();
    final today = DateTime(ref.year, ref.month, ref.day);
    return !endInclusiveDay.isBefore(today);
  }

  String formatShort() {
    final r = normalized();
    final f =
        '${r.from.day.toString().padLeft(2, '0')}/${r.from.month.toString().padLeft(2, '0')}';
    final t =
        '${r.to.day.toString().padLeft(2, '0')}/${r.to.month.toString().padLeft(2, '0')}';
    return '$f - $t';
  }

  String formatFull() {
    final r = normalized();
    final f =
        '${r.from.day.toString().padLeft(2, '0')}/${r.from.month.toString().padLeft(2, '0')}/${r.from.year}';
    final t =
        '${r.to.day.toString().padLeft(2, '0')}/${r.to.month.toString().padLeft(2, '0')}/${r.to.year}';
    return '$f - $t';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncDateRange &&
          startOfFrom == other.startOfFrom &&
          endInclusiveDay == other.endInclusiveDay;

  @override
  int get hashCode => Object.hash(startOfFrom, endInclusiveDay);
}

class ImapSyncConfig {
  const ImapSyncConfig({
    this.walletName = '',
    this.method = 'imap',
    this.email = '',
    this.appPassword = '',
    this.imapHost = 'imap.gmail.com',
    this.enabled = false,
    this.lastSyncAt,
    this.syncedUids = const {},
    this.historyId,
    this.syncFromDate,
    this.syncToDate,
  });

  final String walletName;
  final String method; // 'imap' | 'oauth'
  final String email;
  final String appPassword;
  final String imapHost;
  final bool enabled;
  final DateTime? lastSyncAt;
  final Set<String> syncedUids;
  final String? historyId;
  final DateTime? syncFromDate;
  final DateTime? syncToDate;

  SyncDateRange? get syncRange {
    if (syncFromDate == null || syncToDate == null) return null;
    return SyncDateRange(from: syncFromDate!, to: syncToDate!).normalized();
  }

  bool get isConfigured =>
      email.trim().isNotEmpty &&
      (method == 'oauth' || appPassword.trim().isNotEmpty);

  ImapSyncConfig copyWith({
    String? walletName,
    String? method,
    String? email,
    String? appPassword,
    String? imapHost,
    bool? enabled,
    DateTime? lastSyncAt,
    Set<String>? syncedUids,
    String? historyId,
    DateTime? syncFromDate,
    DateTime? syncToDate,
    bool clearSyncRange = false,
    bool resetSync = false,
  }) {
    return ImapSyncConfig(
      walletName: walletName ?? this.walletName,
      method: method ?? this.method,
      email: email ?? this.email,
      appPassword: appPassword ?? this.appPassword,
      imapHost: imapHost ?? this.imapHost,
      enabled: enabled ?? this.enabled,
      lastSyncAt: resetSync ? null : lastSyncAt ?? this.lastSyncAt,
      syncedUids: resetSync ? const {} : syncedUids ?? this.syncedUids,
      historyId: resetSync ? null : historyId ?? this.historyId,
      syncFromDate: clearSyncRange ? null : syncFromDate ?? this.syncFromDate,
      syncToDate: clearSyncRange ? null : syncToDate ?? this.syncToDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'walletName': walletName,
    'method': method,
    'email': email,
    'historyId': historyId,
    'imapHost': imapHost,
    'enabled': enabled,
    'lastSyncAt': lastSyncAt?.toIso8601String(),
    'syncFromDate': syncFromDate?.toIso8601String(),
    'syncToDate': syncToDate?.toIso8601String(),
    // shortcut: cap persisted UID cache to latest 400 entries to keep settings small.
    'syncedUids': syncedUids.toList().reversed.take(400).toList(),
  };

  factory ImapSyncConfig.fromJson(Map<String, dynamic> json) {
    return ImapSyncConfig(
      walletName: (json['walletName'] as String?) ?? '',
      method: (json['method'] as String?) ?? 'imap',
      email: (json['email'] as String?) ?? '',
      appPassword: (json['appPassword'] as String?) ?? '',
      historyId: json['historyId'] as String?,
      imapHost: (json['imapHost'] as String?) ?? 'imap.gmail.com',
      enabled: (json['enabled'] as bool?) ?? false,
      lastSyncAt: json['lastSyncAt'] != null
          ? DateTime.tryParse(json['lastSyncAt'] as String)
          : null,
      syncFromDate: json['syncFromDate'] != null
          ? DateTime.tryParse(json['syncFromDate'] as String)
          : null,
      syncToDate: json['syncToDate'] != null
          ? DateTime.tryParse(json['syncToDate'] as String)
          : null,
      syncedUids: ((json['syncedUids'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toSet(),
    );
  }
}

/// Lightweight IMAP-over-TLS client (port 993) for syncing bank/e-wallet
/// emails (Timo, MoMo, VCB, MB, TCB, etc.) using Gmail App Passwords.
class ImapEmailSyncService {
  ImapEmailSyncService({AppDatabase? database, FlutterSecureStorage? secrets})
    : _database = database ?? AppDatabase.instance,
      _secrets =
          secrets ??
          const FlutterSecureStorage(
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const _settingsKey = 'gmail_imap_config';
  static const _walletConfigsKey = 'wallet_gmail_configs_v1';
  final AppDatabase _database;
  final FlutterSecureStorage _secrets;
  Future<void> _configWrites = Future.value();

  static String _secretKey(String configKey) => 'bank-imap:$configKey';

  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = _configWrites.then((_) => operation());
    _configWrites = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> _writeConfigs(Map<String, ImapSyncConfig> configs) async {
    final db = await _database.database;
    await db.insert('app_settings', {
      'key': _walletConfigsKey,
      'value': jsonEncode(configs.map((k, v) => MapEntry(k, v.toJson()))),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, ImapSyncConfig>> _readConfigs() async {
    final db = await _database.database;
    final rows = await db.query(
      'app_settings',
      where: 'key IN (?, ?)',
      whereArgs: [_walletConfigsKey, _settingsKey],
    );
    final walletJson = rows
        .where((r) => r['key'] == _walletConfigsKey)
        .firstOrNull;
    final legacyRow = rows.where((r) => r['key'] == _settingsKey).firstOrNull;
    final decoded = walletJson == null
        ? <String, dynamic>{}
        : jsonDecode(walletJson['value'] as String) as Map<String, dynamic>;
    if (legacyRow != null && decoded.isEmpty) {
      final legacy =
          jsonDecode(legacyRow['value'] as String) as Map<String, dynamic>;
      final config = ImapSyncConfig.fromJson(legacy);
      if (config.isConfigured) {
        final name = config.walletName.isEmpty ? 'Email' : config.walletName;
        decoded[name] = {...legacy, 'walletName': name};
      }
    }
    final configs = <String, ImapSyncConfig>{};
    var migrated = legacyRow != null;
    for (final pair in decoded.entries) {
      final config = ImapSyncConfig.fromJson(
        pair.value as Map<String, dynamic>,
      );
      var password = config.appPassword;
      if (config.method == 'imap') {
        if (password.isNotEmpty) {
          await _secrets.write(key: _secretKey(pair.key), value: password);
          migrated = true;
        } else {
          password = await _secrets.read(key: _secretKey(pair.key)) ?? '';
        }
      }
      configs[pair.key] = config.copyWith(appPassword: password);
    }
    if (migrated) {
      await db.execute('PRAGMA secure_delete = ON');
      await _writeConfigs(configs);
      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: [_settingsKey],
      );
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    }
    return configs;
  }

  Future<Map<String, ImapSyncConfig>> loadAllWalletConfigs() =>
      _serialized(_readConfigs);

  Future<void> saveWalletConfig(ImapSyncConfig config, {String? storageKey}) =>
      _serialized(() async {
        final key = storageKey ?? config.walletName;
        final all = await _readConfigs();
        if (config.method == 'imap' &&
            config.appPassword.isNotEmpty &&
            config.appPassword != all[key]?.appPassword) {
          await _secrets.write(key: _secretKey(key), value: config.appPassword);
        }
        final previous = all[config.walletName];
        final migrated =
            key != config.walletName && previous?.method == config.method;
        if (migrated) all.remove(config.walletName);
        all[key] = config;
        await _writeConfigs(all);
        if (migrated && config.method == 'imap') {
          await _secrets.delete(key: _secretKey(config.walletName));
        }
      });

  Future<void> removeWalletConfig(String storageKey) => _serialized(() async {
    final all = await _readConfigs();
    final removed = all.remove(storageKey);
    await _writeConfigs(all);
    if (removed?.method == 'imap') {
      await _secrets.delete(key: _secretKey(storageKey));
    }
  });

  @visibleForTesting
  static String buildImapSearchCriteria({
    SyncDateRange? dateRange,
    int daysBack = 7,
    int lastUid = 0,
    DateTime? now,
  }) {
    if (dateRange != null) {
      final r = dateRange.normalized();
      // Pad by 1 day on both ends to account for server/client timezone skew,
      // then enforce exact local date boundaries after fetching INTERNALDATE/Date.
      final since = _formatImapDate(
        r.startOfFrom.subtract(const Duration(days: 1)),
      );
      final before = _formatImapDate(
        r.endExclusive.add(const Duration(days: 1)),
      );
      return 'SINCE $since BEFORE $before';
    }
    if (lastUid > 0) return 'UID ${lastUid + 1}:*';
    final since = _formatImapDate(
      (now ?? DateTime.now()).subtract(Duration(days: daysBack)),
    );
    return 'SINCE $since';
  }

  @visibleForTesting
  static String? extractFromHeader(String rawHeaders) {
    final unfolded = rawHeaders.replaceAll(RegExp(r'\r?\n[ \t]+'), ' ');
    final match = RegExp(
      r'^from\s*:\s*(.+)$',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(unfolded);
    final val = match?.group(1)?.trim();
    return (val == null || val.isEmpty) ? null : val;
  }

  Future<Result<List<RawBankEmail>, Exception>> fetchRecentEmails({
    required String email,
    required String appPassword,
    String host = 'imap.gmail.com',
    int port = 993,
    int daysBack = 7,
    SyncDateRange? dateRange,
    int? maxMessages,
    Set<String> syncedUids = const {},
  }) async {
    SecureSocket? socket;
    try {
      socket = await SecureSocket.connect(
        host.trim(),
        port,
        timeout: const Duration(seconds: 15),
      );
      final session = _ImapSession(socket);
      await session.readGreeting();

      if (RegExp(r'[\r\n\x00]').hasMatch('$email$appPassword')) {
        return Err(Exception('Thông tin đăng nhập IMAP không hợp lệ.'));
      }
      final cleanEmail = _escapeQuoted(email.trim());
      final cleanPass = _escapeQuoted(appPassword.replaceAll(' ', '').trim());
      final loginResp = await session.sendCommand(
        'LOGIN "$cleanEmail" "$cleanPass"',
      );
      if (!loginResp.isOk) {
        return Err(
          Exception(
            'Đăng nhập IMAP thất bại. Hãy kiểm tra lại Email và Mật khẩu ứng dụng (16 ký tự).',
          ),
        );
      }

      final selectResp = await session.sendCommand('EXAMINE INBOX');
      if (!selectResp.isOk) {
        return Err(Exception('Không mở được hộp thư INBOX.'));
      }

      final validity = RegExp(
        r'\[UIDVALIDITY (\d+)\]',
        caseSensitive: false,
      ).firstMatch(selectResp.lines.join('\n'))?.group(1);
      if (validity == null) {
        return Err(Exception('Máy chủ IMAP thiếu UIDVALIDITY.'));
      }
      final explicitRange = dateRange?.normalized();
      final prefix = '$validity:';
      final seen = syncedUids.where((id) => id.startsWith(prefix));
      final lastUid = explicitRange != null
          ? 0
          : seen
              .map((id) => int.tryParse(id.substring(prefix.length)) ?? 0)
              .fold<int>(0, (last, uid) => uid > last ? uid : last);
      final criteria = buildImapSearchCriteria(
        dateRange: explicitRange,
        daysBack: daysBack,
        lastUid: lastUid,
      );
      final search = await session.sendCommand('UID SEARCH $criteria');
      if (!search.isOk) return Err(Exception('Tìm thư IMAP thất bại.'));
      final uids =
          _extractUids(search.lines)
              .where((uid) => explicitRange != null || int.parse(uid) > lastUid)
              .toList()
            ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
      final cap = maxMessages ?? (explicitRange != null ? 400 : null);
      final targetUids = cap != null && uids.length > cap
          ? uids.sublist(uids.length - cap)
          : uids;
      final emails = <RawBankEmail>[];
      final prefilterSender = explicitRange != null || targetUids.length > 12;
      for (final uid in targetUids) {
        if (prefilterSender) {
          final headerResp = await session.sendCommand(
            'UID FETCH $uid (BODY.PEEK[HEADER.FIELDS (FROM)])',
          );
          if (headerResp.isOk && headerResp.literals.isNotEmpty) {
            final fromVal = extractFromHeader(
              utf8.decode(headerResp.literals.first, allowMalformed: true),
            );
            if (fromVal != null && BankEmailParser.bankForSender(fromVal) == null) {
              continue;
            }
          }
        }
        final fetchResp = await session.sendCommand(
          'UID FETCH $uid (INTERNALDATE BODY.PEEK[]<0.1048577>)',
        );
        if (!fetchResp.isOk) return Err(Exception('Đọc thư IMAP thất bại.'));
        if (fetchResp.literals.isEmpty) {
          continue; // message removed after search
        }
        if (fetchResp.literals.first.length > 1024 * 1024) continue;
        final internal = RegExp(
          r'INTERNALDATE "([^"]+)"',
          caseSensitive: false,
        ).firstMatch(fetchResp.lines.join('\n'))?.group(1);
        final decoded = await decodeIncomingMime(
          '$prefix$uid',
          fetchResp.literals.first,
          fallbackReceivedAt: internal == null
              ? null
              : _parseMailDate(internal),
          gmailMailbox: host.trim().toLowerCase() == 'imap.gmail.com',
        );
        if (explicitRange != null && !explicitRange.contains(decoded.receivedAt)) {
          continue;
        }
        emails.add(decoded);
      }

      await session.sendCommand('LOGOUT');
      return Ok(emails);
    } on SocketException catch (e) {
      return Err(
        Exception('Không kết nối được tới máy chủ $host: ${e.message}'),
      );
    } on TimeoutException {
      return Err(Exception('Hết thời gian kết nối tới $host.'));
    } on Exception catch (e) {
      return Err(e);
    } finally {
      await socket?.close();
    }
  }

  static String _escapeQuoted(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  static String _formatImapDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')}-${months[dt.month - 1]}-${dt.year}';
  }

  static List<String> _extractUids(List<String> lines) {
    for (final line in lines) {
      if (line.startsWith('* SEARCH')) {
        return line
            .substring('* SEARCH'.length)
            .trim()
            .split(RegExp(r'\s+'))
            .where((t) => int.tryParse(t) != null)
            .toList();
      }
    }
    return const [];
  }

  static Future<RawBankEmail> decodeIncomingMime(
    String uid,
    List<int> bytes, {
    DateTime? fallbackReceivedAt,
    bool gmailMailbox = false,
  }) {
    RawBankEmail decode() => parseRawMimeMessage(
      uid,
      utf8.decode(bytes, allowMalformed: true),
      fallbackReceivedAt: fallbackReceivedAt,
      gmailMailbox: gmailMailbox,
    );
    if (bytes.length < 64 * 1024) return Future.value(decode());
    return Isolate.run(decode);
  }

  static RawBankEmail parseRawMimeMessage(
    String uid,
    String rawMime, {
    DateTime? fallbackReceivedAt,
    bool gmailMailbox = false,
  }) {
    final headerEnd = rawMime.contains('\r\n\r\n')
        ? rawMime.indexOf('\r\n\r\n')
        : rawMime.indexOf('\n\n');
    final headerBlock = headerEnd == -1
        ? rawMime
        : rawMime.substring(0, headerEnd);
    final bodyBlock = headerEnd == -1 ? '' : rawMime;

    // Unfold folded headers (lines starting with space/tab).
    final unfolded = headerBlock.replaceAll(RegExp(r'\r?\n[ \t]+'), ' ');
    String from = '';
    String subject = '';
    DateTime receivedAt = fallbackReceivedAt ?? DateTime.now();
    String? authentication;

    for (final line in unfolded.split(RegExp(r'\r?\n'))) {
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      final name = line.substring(0, colon).trim().toLowerCase();
      final val = line.substring(colon + 1).trim();
      if (name == 'from') {
        from = val;
      } else if (name == 'subject') {
        subject = val;
      } else if (name == 'date' && fallbackReceivedAt == null) {
        receivedAt = _parseMailDate(val) ?? receivedAt;
      } else if (name == 'authentication-results') {
        authentication ??= val;
      }
    }

    return RawBankEmail(
      uid: uid,
      from: from,
      subject: subject,
      body: BankEmailParser.bankForSender(from) == null
          ? ''
          : BankEmailParser.extractPlainText(bodyBlock),
      isPlainText: true,
      receivedAt: receivedAt,
      senderVerified:
          gmailMailbox && _gmailVerifiedSender(from, authentication),
    );
  }

  static bool _gmailVerifiedSender(String from, String? authentication) {
    final domain = BankEmailParser.senderDomain(from);
    if (domain == null ||
        authentication == null ||
        !authentication.toLowerCase().startsWith('mx.google.com;')) {
      return false;
    }
    return authentication.toLowerCase().split(';').any((field) {
      return field.trimLeft().startsWith('dmarc=pass ') &&
          RegExp(r'\bheader\.from=' + RegExp.escape(domain) + r'(?=\s|$)')
              .hasMatch(field);
    });
  }

  static DateTime? _parseMailDate(String raw) {
    final match = RegExp(
      r'\b(\d{1,2})[ -]([a-z]{3})[ -](\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?\s+([+-])(\d{2})(\d{2})\b',
      caseSensitive: false,
    ).firstMatch(raw);
    if (match == null) return null;
    const months = [
      'jan',
      'feb',
      'mar',
      'apr',
      'may',
      'jun',
      'jul',
      'aug',
      'sep',
      'oct',
      'nov',
      'dec',
    ];
    final month = months.indexOf(match.group(2)!.toLowerCase()) + 1;
    final day = int.parse(match.group(1)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.tryParse(match.group(6) ?? '') ?? 0;
    final zh = int.parse(match.group(8)!);
    final zm = int.parse(match.group(9)!);
    if (month == 0 ||
        day == 0 ||
        hour > 23 ||
        minute > 59 ||
        second > 59 ||
        zh > 23 ||
        zm > 59) {
      return null;
    }
    final date = DateTime.utc(
      int.parse(match.group(3)!),
      month,
      day,
      hour,
      minute,
      second,
    );
    if (date.day != day) return null;
    final offset = Duration(hours: zh, minutes: zm);
    return (match.group(7) == '-' ? date.add(offset) : date.subtract(offset))
        .toLocal();
  }
}

class _ImapResponse {
  const _ImapResponse({
    required this.isOk,
    required this.lines,
    required this.literals,
  });

  final bool isOk;
  final List<String> lines;
  final List<List<int>> literals;
}

class _ImapSession {
  _ImapSession(this._socket) {
    _sub = _socket.listen(
      (chunk) {
        _buffer.addAll(chunk);
        _notify();
      },
      onError: (Object err) {
        _error = err;
        _closed = true;
        _notify();
      },
      onDone: () {
        _closed = true;
        _notify();
      },
    );
  }

  final SecureSocket _socket;
  late final StreamSubscription<List<int>> _sub;
  final List<int> _buffer = [];
  Completer<void>? _waiter;
  Object? _error;
  bool _closed = false;
  int _tagSeq = 0;

  void _notify() {
    final w = _waiter;
    if (w != null && !w.isCompleted) {
      w.complete();
    }
  }

  Future<void> _waitMore() async {
    if (_error != null) throw _error!;
    if (_closed) throw const SocketException('IMAP connection closed');
    _waiter = Completer<void>();
    await _waiter!.future.timeout(const Duration(seconds: 15));
  }

  Future<String> _readLine() async {
    while (true) {
      for (var i = 0; i < _buffer.length - 1; i++) {
        if (_buffer[i] == 13 && _buffer[i + 1] == 10) {
          final lineBytes = _buffer.sublist(0, i);
          _buffer.removeRange(0, i + 2);
          return utf8.decode(lineBytes, allowMalformed: true);
        }
      }
      await _waitMore();
    }
  }

  Future<List<int>> _readExactBytes(int count) async {
    while (_buffer.length < count) {
      await _waitMore();
    }
    final data = _buffer.sublist(0, count);
    _buffer.removeRange(0, count);
    return data;
  }

  Future<void> readGreeting() async {
    await _readLine();
  }

  Future<_ImapResponse> sendCommand(String command) async {
    _tagSeq++;
    final tag = 'A${_tagSeq.toString().padLeft(3, '0')}';
    _socket.add(utf8.encode('$tag $command\r\n'));
    await _socket.flush();

    final lines = <String>[];
    final literals = <List<int>>[];

    while (true) {
      final line = await _readLine();
      lines.add(line);

      // Check for IMAP literal `{N}` at end of line.
      final literalMatch = RegExp(r'\{(\d+)\}$').firstMatch(line);
      if (literalMatch != null) {
        final len = int.parse(literalMatch.group(1)!);
        literals.add(await _readExactBytes(len));
      }

      if (line.startsWith('$tag ')) {
        final ok = line.startsWith('$tag OK');
        if (command == 'LOGOUT') {
          await _sub.cancel();
        }
        return _ImapResponse(isOk: ok, lines: lines, literals: literals);
      }
    }
  }
}
