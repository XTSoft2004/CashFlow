import 'dart:convert';

import 'package:cash_flow/core/utils/bank_notification_parser.dart';

/// Raw email fetched from IMAP (Gmail / Outlook / etc.).
class RawBankEmail {
  const RawBankEmail({
    required this.uid,
    required this.from,
    required this.subject,
    required this.body,
    required this.receivedAt,
    this.senderVerified = false,
    this.isPlainText = false,
  });

  final String uid;
  final String from;
  final String subject;
  final String body;
  final DateTime receivedAt;
  final bool senderVerified;
  final bool isPlainText;
}

/// Parses bank & e-wallet transaction emails (Timo, MoMo, VCB, MB, TCB, etc.).
abstract final class BankEmailParser {
  static const senderDomains = {
    'timo.vn': 'Timo',
    'momo.vn': 'MoMo',
    'mservice.com.vn': 'MoMo',
    'vietcombank.com.vn': 'Vietcombank',
    'mbbank.com.vn': 'MB Bank',
    'techcombank.com.vn': 'Techcombank',
    'techcombank.com': 'Techcombank',
    'vietinbank.vn': 'VietinBank',
    'bidv.com.vn': 'BIDV',
    'acb.com.vn': 'ACB',
    'tpb.vn': 'TPBank',
    'tpbank.com.vn': 'TPBank',
    'vpbank.com.vn': 'VPBank',
    'cake.vn': 'Cake',
    'zalopay.vn': 'ZaloPay',
    'sacombank.com.vn': 'Sacombank',
    'agribank.com.vn': 'Agribank',
    'vib.com.vn': 'VIB',
    'ocb.com.vn': 'OCB',
    'hdbank.com.vn': 'HDBank',
    'msb.com.vn': 'MSB',
  };

  static ParsedBankTransaction? parse(RawBankEmail email) {
    final bankName = bankForSender(email.from);
    if (bankName == null) return null;
    final cleanSubject = decodeMimeHeader(email.subject);
    final cleanBody = email.isPlainText
        ? email.body
        : extractPlainText(email.body);
    return BankNotificationParser.parse(
      packageOrSource: bankName,
      title: cleanSubject,
      body: cleanBody,
    );
  }

  static String? senderDomain(String from) {
    final address =
        RegExp(r'<([^<>]+)>\s*$').firstMatch(from)?.group(1) ?? from;
    return RegExp(
      r'^[^@\s<>]+@([a-z0-9.-]+\.[a-z]{2,})$',
      caseSensitive: false,
    ).firstMatch(address.trim())?.group(1)?.toLowerCase();
  }

  static String? bankForSender(String from) {
    final domain = senderDomain(from);
    if (domain == null) return null;
    for (final entry in senderDomains.entries) {
      if (domain == entry.key || domain.endsWith('.${entry.key}')) {
        return entry.value;
      }
    }
    return null;
  }

  /// Gmail notifications expose only a preview, so this is an unverified hint.
  static String? detectBankName(String from, String subject) {
    final hay = '$from $subject';
    const aliases = {
      'Timo': 'Timo',
      'MoMo': 'MoMo',
      'Vietcombank': 'Vietcombank',
      'VCB': 'Vietcombank',
      'MBBank': 'MB Bank',
      'MB Bank': 'MB Bank',
      'Techcombank': 'Techcombank',
      'ACB': 'ACB',
      'BIDV': 'BIDV',
      'TPBank': 'TPBank',
      'VPBank': 'VPBank',
      'VietinBank': 'VietinBank',
      'Sacombank': 'Sacombank',
      'Agribank': 'Agribank',
      'ZaloPay': 'ZaloPay',
    };
    for (final entry in aliases.entries) {
      if (RegExp(
        r'\b' + RegExp.escape(entry.key) + r'\b',
        caseSensitive: false,
      ).hasMatch(hay)) {
        return entry.value;
      }
    }
    return null;
  }

  /// Decodes RFC 2047 MIME encoded words such as `=?UTF-8?B?...?=` or `=?UTF-8?Q?...?=`.
  static String decodeMimeHeader(String input) {
    if (!input.contains('=?')) return input.trim();
    final regex = RegExp(
      r'=\?([^?]+)\?([BQ])\?([^?]*)\?=',
      caseSensitive: false,
    );
    final decoded = input.replaceAllMapped(regex, (m) {
      final encoding = m.group(2)!.toUpperCase();
      final payload = m.group(3)!;
      try {
        if (encoding == 'B') {
          return utf8.decode(base64.decode(payload), allowMalformed: true);
        }
        return _decodeQuotedPrintable(payload.replaceAll('_', ' '));
      } catch (_) {
        return m.group(0)!;
      }
    });
    return decoded.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Extracts readable plain text from a MIME entity or already decoded body.
  static String extractPlainText(String rawBody) {
    final text = _decodeEntity(rawBody, 0);
    return text
        .replaceAll(
          RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</(p|div|tr|li|h[1-6])>', caseSensitive: false),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(
          RegExp(r'&#(x[0-9a-f]+|[0-9]+);', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static String _decodeEntity(String raw, int depth) {
    if (depth >= 8 || raw.isEmpty) return '';
    final separator = RegExp(r'\r?\n\r?\n').firstMatch(raw);
    if (separator == null) return raw;
    final headers = raw
        .substring(0, separator.start)
        .replaceAll(RegExp(r'\r?\n[ \t]+'), ' ');
    final type = RegExp(
      r'^content-type:\s*([^;\r\n]+)',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(headers)?.group(1)?.trim().toLowerCase();
    final transfer = RegExp(
      r'^content-transfer-encoding:\s*([^\s]+)',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(headers)?.group(1)?.toLowerCase();
    if (type == null && transfer == null) return raw;
    if (RegExp(
      r'^content-disposition:\s*attachment\b',
      caseSensitive: false,
      multiLine: true,
    ).hasMatch(headers)) {
      return '';
    }

    final body = raw.substring(separator.end);
    if (type?.startsWith('multipart/') == true) {
      final match = RegExp(
        r'boundary\s*=\s*(?:"([^"]+)"|([^\s;]+))',
        caseSensitive: false,
      ).firstMatch(headers);
      final boundary = match?.group(1) ?? match?.group(2);
      if (boundary == null) return '';
      final parts = body
          .split(
            RegExp(
              r'^--' + RegExp.escape(boundary) + r'(?:--)?[ \t]*\r?$',
              multiLine: true,
            ),
          )
          .skip(1);
      final children = parts
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty);
      // Multipart/alternative is the same message in two content types.
      for (final part in [
        ...children.where(
          (part) => part.toLowerCase().startsWith('content-type: text/plain'),
        ),
        ...children,
      ]) {
        final decoded = _decodeEntity(part, depth + 1);
        if (decoded.trim().isNotEmpty) return decoded;
      }
      return '';
    }
    if (type != null && type != 'text/plain' && type != 'text/html') return '';
    if (transfer == 'base64') {
      try {
        return utf8.decode(
          base64.decode(body.replaceAll(RegExp(r'\s+'), '')),
          allowMalformed: true,
        );
      } on FormatException {
        return '';
      }
    }
    if (transfer == 'quoted-printable') return _decodeQuotedPrintable(body);
    return body;
  }

  static String _decodeQuotedPrintable(String input) {
    final unfolded = input.replaceAll(RegExp(r'=\r?\n'), '');
    final bytes = <int>[];
    var i = 0;
    while (i < unfolded.length) {
      if (unfolded[i] == '=' && i + 2 < unfolded.length) {
        final hex = unfolded.substring(i + 1, i + 3);
        final val = int.tryParse(hex, radix: 16);
        if (val != null) {
          bytes.add(val);
          i += 3;
          continue;
        }
      }
      bytes.addAll(utf8.encode(unfolded[i]));
      i++;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }
}
