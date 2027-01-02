import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/logging/debug_log_service.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Reads bank/e-wallet emails directly via Google Sign-In OAuth 2.0 + Gmail REST API.
class GoogleGmailApiService {
  static const _gmailReadonlyScope =
      'https://www.googleapis.com/auth/gmail.readonly';
  static const _serverClientId =
      '181997551351-notj2ml70bg97prpajb24sbss1ckmejl.apps.googleusercontent.com';

  bool _initialized = false;
  GoogleSignInAccount? _account;

  String? get currentEmail => _account?.email;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: _serverClientId);
    _initialized = true;
  }

  @visibleForTesting
  static String buildDateRangeQuery(SyncDateRange range) {
    final normalized = range.normalized();
    // Pad by 2 minutes on each boundary for Gmail search, then enforce exact
    // local calendar-day filtering in Dart after decoding internalDate/Date.
    final afterEpoch = normalized.startOfFrom
            .subtract(const Duration(minutes: 2))
            .millisecondsSinceEpoch ~/
        1000;
    final beforeEpoch = normalized.endExclusive
            .add(const Duration(minutes: 2))
            .millisecondsSinceEpoch ~/
        1000;
    return 'after:$afterEpoch before:$beforeEpoch';
  }

  Future<
    Result<
      ({String email, List<RawBankEmail> emails, String? historyId}),
      Exception
    >
  >
  signInAndFetch({
    int maxMessages = 50,
    String query = 'newer_than:7d',
    SyncDateRange? dateRange,
    Set<String> skipUids = const {},
    bool interactive = true,
    String? historyId,
    String? expectedEmail,
  }) async {
    try {
      await _ensureInitialized();
      if (_account == null) {
        if (interactive) {
          _account = await GoogleSignIn.instance.authenticate(
            scopeHint: const [_gmailReadonlyScope],
          );
        } else {
          // Do not invoke attemptLightweightAuthentication() during silent
          // background/startup sync, because google_sign_in v7 opens Android's
          // Credential Manager account-picker bottom sheet on launch.
          return Err(
            Exception('Chưa có phiên Google trong lần mở app này.'),
          );
        }
      }
      final account = _account;
      if (account == null) {
        return Err(Exception('Đã hủy đăng nhập Google.'));
      }

      if (expectedEmail != null &&
          account.email.toLowerCase() != expectedEmail.toLowerCase()) {
        return Err(
          Exception('Tài khoản Google hiện tại khác tài khoản của ví.'),
        );
      }

      final headers = await account.authorizationClient.authorizationHeaders(
        const [_gmailReadonlyScope],
        promptIfNecessary: interactive,
      );
      if (headers == null || !headers.containsKey('Authorization')) {
        return Err(
          Exception('Chưa được cấp quyền đọc Gmail (gmail.readonly).'),
        );
      }

      final normalizedRange = dateRange?.normalized();
      final batch = await _fetchMessagesWithHeaders(
        headers,
        maxMessages: normalizedRange != null ? 200 : maxMessages,
        query: normalizedRange != null
            ? buildDateRangeQuery(normalizedRange)
            : query,
        skipUids: normalizedRange != null ? const {} : skipUids,
        historyId: normalizedRange != null ? null : historyId,
      );
      final filteredEmails = normalizedRange == null
          ? batch.emails
          : batch.emails
                .where((mail) => normalizedRange.contains(mail.receivedAt))
                .toList(growable: false);
      return Ok((
        email: account.email,
        emails: filteredEmails,
        historyId: batch.historyId,
      ));
    } on GoogleSignInException catch (e, stack) {
      DebugLogService.instance.error(
        'GoogleSignIn',
        'GoogleSignInException code=${e.code.name} description=${e.description} details=${e.details}',
        e,
        stack,
      );
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return Err(Exception('Bạn đã hủy đăng nhập Google.'));
      }
      return Err(
        Exception(
          'Google OAuth lỗi (${e.code.name}${e.description != null ? ': ${e.description}' : ''}). Hãy dùng tab IMAP nếu chưa xong OAuth.',
        ),
      );
    } on Exception catch (e, stack) {
      DebugLogService.instance.error(
        'GoogleSignIn',
        'Unexpected exception during Gmail sync',
        e,
        stack,
      );
      return Err(e);
    }
  }

  Future<void> signOut() async {
    _account = null;
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }

  Future<({List<RawBankEmail> emails, String? historyId})>
  _fetchMessagesWithHeaders(
    Map<String, String> headers, {
    required int maxMessages,
    required String query,
    required Set<String> skipUids,
    required String? historyId,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    Future<Map<String, dynamic>> get(
      String path, [
      Map<String, String>? params,
    ]) => _getJson(
      client,
      Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/$path', params),
      headers,
    );
    final ids = <String>{};
    String? cursor;
    try {
      if (historyId != null) {
        try {
          String? page;
          do {
            final result = await get('history', {
              'startHistoryId': historyId,
              'historyTypes': 'messageAdded',
              'pageToken': ?page,
            });
            for (final history in _maps(result['history'])) {
              for (final event in _maps(history['messagesAdded'])) {
                final id =
                    (event['message'] as Map<String, dynamic>?)?['id']
                        as String?;
                if (id != null) ids.add(id);
              }
            }
            cursor = result['historyId']?.toString();
            page = result['nextPageToken'] as String?;
          } while (page != null);
        } on _GmailHttpError catch (error) {
          if (error.status != HttpStatus.notFound) rethrow;
          ids.clear();
          cursor = null;
        }
      }
      if (cursor == null) {
        // Snapshot the mailbox first, so incoming mail during pagination can
        // be replayed by the next incremental run.
        final profile = await get('profile');
        cursor = profile['historyId']?.toString();
        String? page;
        final fromFilter = BankEmailParser.senderDomains.keys
            .map((d) => 'from:$d')
            .join(' ');
        do {
          final result = await get('messages', {
            'maxResults': maxMessages.clamp(1, 500).toString(),
            'q': '$query {$fromFilter}',
            'pageToken': ?page,
          });
          for (final message in _maps(result['messages'])) {
            final id = message['id'] as String?;
            if (id != null) ids.add(id);
          }
          page = result['nextPageToken'] as String?;
        } while (page != null && ids.length < 500);
      }

      Future<RawBankEmail?> fetch(String id) async {
        final uid = 'oauth-$id';
        if (skipUids.contains(uid)) return null;
        try {
          final metadata = await get('messages/$id', {
            'format': 'metadata',
            'metadataHeaders': 'From',
            'fields': 'labelIds,sizeEstimate,payload(headers)',
          });
          if ((metadata['labelIds'] as List?)?.any(
                (label) =>
                    const {'SPAM', 'TRASH', 'DRAFT', 'SENT'}.contains(label),
              ) ==
              true) {
            return null;
          }
          final size = metadata['sizeEstimate'] as int?;
          if (size != null && size > 1536 * 1024) return null;
          final payload = metadata['payload'] as Map<String, dynamic>?;
          final from =
              _maps(payload?['headers'])
                  .firstWhere(
                    (h) => h['name']?.toString().toLowerCase() == 'from',
                    orElse: () => const {},
                  )['value']
                  ?.toString() ??
              '';
          if (BankEmailParser.bankForSender(from) == null) return null;
          final message = await get('messages/$id', {
            'format': 'raw',
            'fields': 'raw,internalDate',
          });
          final body = message['raw'] as String?;
          if (body == null || body.isEmpty) {
            throw Exception('Gmail không trả nội dung thư.');
          }
          if (body.length > 2 * 1024 * 1024) return null;
          final time = int.tryParse(message['internalDate']?.toString() ?? '');
          return await ImapEmailSyncService.decodeIncomingMime(
            uid,
            base64Url.decode(base64Url.normalize(body)),
            fallbackReceivedAt: time == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(time),
            gmailMailbox: true,
          );
        } on _GmailHttpError catch (error) {
          if (error.status == HttpStatus.notFound) {
            return null; // deleted during sync
          }
          rethrow;
        }
      }

      final emails = <RawBankEmail>[];
      final messages = ids.toList(growable: false);
      for (var i = 0; i < messages.length; i += 4) {
        final fetched = await Future.wait(messages.skip(i).take(4).map(fetch));
        emails.addAll(fetched.whereType<RawBankEmail>());
      }
      return (emails: emails, historyId: cursor);
    } finally {
      client.close(force: true);
    }
  }

  static Iterable<Map<String, dynamic>> _maps(Object? value) =>
      (value as List? ?? const []).whereType<Map<String, dynamic>>();

  Future<Map<String, dynamic>> _getJson(
    HttpClient client,
    Uri uri,
    Map<String, String> headers,
  ) async {
    const timeout = Duration(seconds: 20);
    final req = await client.getUrl(uri).timeout(timeout);
    headers.forEach(req.headers.set);
    final resp = await req.close().timeout(timeout);
    final body = await utf8
        .decodeStream(resp.timeout(timeout))
        .timeout(timeout);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw _GmailHttpError(resp.statusCode);
    }
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }
}

class _GmailHttpError implements Exception {
  const _GmailHttpError(this.status);
  final int status;

  @override
  String toString() => 'Gmail API lỗi $status';
}
