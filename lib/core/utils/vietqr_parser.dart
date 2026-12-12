import 'dart:ui' as ui;

import 'package:flutter/material.dart' show Colors;
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

/// Parsed VietQR (EMVCo / NAPAS 247) payload.
class VietQrPayload {
  const VietQrPayload({
    required this.raw,
    this.bankBin,
    this.bankShortName,
    this.accountNumber,
    this.amount,
    this.description,
  });

  final String raw;
  final String? bankBin;
  final String? bankShortName;
  final String? accountNumber;
  final int? amount;
  final String? description;

  /// Builds universal VietQR deep link to open a chosen Vietnamese banking app.
  String buildUniversalDeepLink({required String appId}) {
    final bankCode = bankShortName?.toLowerCase() ?? bankBin ?? 'vcb';
    final account = accountNumber ?? '';
    final params = <String, String>{
      'ba': '$account@$bankCode',
      if (amount != null && amount! > 0) 'am': amount.toString(),
      if (description != null && description!.isNotEmpty) 'tn': description!,
      'app': appId,
    };
    return Uri.https('dl.vietqr.io', '/pay', params).toString();
  }
}

/// Supported Vietnamese banking apps for quick VietQR deep linking.
class SupportedBankApp {
  const SupportedBankApp({
    required this.id,
    required this.name,
    required this.scheme,
    required this.androidPackage,
    this.supportsAutofill = false,
    this.supportsVietQrDeepLink = true,
    this.supportsQrImageShare = false,
    this.directTransferUrl,
  });

  final String id;
  final String name;
  final String scheme;
  final String androidPackage;
  final bool supportsAutofill;
  final bool supportsVietQrDeepLink;
  final bool supportsQrImageShare;
  final String? directTransferUrl;

  /// Verified against `https://api.vietqr.io/v2/android-app-deeplinks`,
  /// `https://dl.vietqr.io/pay`, and installed Android package manifests.
  static const List<SupportedBankApp> defaults = [
    SupportedBankApp(
      id: 'vcb',
      name: 'Vietcombank',
      scheme: 'vietcombankmobile://',
      androidPackage: 'com.VCB',
    ),
    SupportedBankApp(
      id: 'tcb',
      name: 'Techcombank',
      scheme: 'tcb://applink',
      androidPackage: 'vn.com.techcombank.bb.app',
    ),
    SupportedBankApp(
      id: 'mb',
      name: 'MB Bank',
      scheme: 'mbbank://',
      androidPackage: 'com.mbmobile',
      supportsAutofill: true,
    ),
    SupportedBankApp(
      id: 'acb',
      name: 'ACB ONE',
      scheme: 'acbone://',
      androidPackage: 'mobile.acb.com.vn',
      supportsAutofill: true,
    ),
    SupportedBankApp(
      id: 'momo',
      name: 'MoMo',
      scheme: 'momo://',
      androidPackage: 'com.mservice.momotransfer',
      supportsVietQrDeepLink: false,
      supportsQrImageShare: false,
    ),
    SupportedBankApp(
      id: 'bidv',
      name: 'BIDV SmartBanking',
      scheme: 'bidv.smartbanking.partner://payment',
      androidPackage: 'com.vnpay.bidv',
      supportsAutofill: true,
    ),
    SupportedBankApp(
      id: 'icb',
      name: 'VietinBank iPay',
      scheme: 'vietinbankipay://',
      androidPackage: 'com.vietinbank.ipay',
      supportsAutofill: true,
    ),
    SupportedBankApp(
      id: 'tpb',
      name: 'TPBank',
      scheme: 'hydro://onboarding',
      androidPackage: 'com.tpb.mb.gprsandroid',
    ),
    SupportedBankApp(
      id: 'vpb',
      name: 'VPBank NEO',
      scheme: 'vpbankneo://',
      androidPackage: 'com.vnpay.vpbankonline',
    ),
    SupportedBankApp(
      id: 'stb',
      name: 'Sacombank',
      scheme: 'sacombank://',
      androidPackage: 'com.sacombank.ewallet',
    ),
    SupportedBankApp(
      id: 'vba',
      name: 'Agribank Plus',
      scheme: 'agribankmobile://',
      androidPackage: 'com.vnpay.Agribank3g',
    ),
    SupportedBankApp(
      id: 'vib',
      name: 'MyVIB',
      scheme: 'myvib2://myvib2.com.vn/data',
      androidPackage: 'com.vib.myvib2',
    ),
    SupportedBankApp(
      id: 'zalopay',
      name: 'ZaloPay',
      scheme: 'zalopay://app',
      androidPackage: 'vn.com.vng.zalopay',
      supportsVietQrDeepLink: false,
      supportsQrImageShare: true,
    ),
    SupportedBankApp(
      id: 'timo',
      name: 'Timo',
      scheme: 'plus://',
      androidPackage: 'io.lifestyle.plus',
    ),
    SupportedBankApp(
      id: 'cake',
      name: 'Cake by VPBank',
      scheme: 'cake.vn://',
      androidPackage: 'xyz.be.cake',
    ),
    SupportedBankApp(
      id: 'msb',
      name: 'MSB mBank',
      scheme: 'msb://',
      androidPackage: 'vn.com.msb.smartBanking',
      supportsVietQrDeepLink: false,
    ),
    SupportedBankApp(
      id: 'ocb',
      name: 'OCB OMNI',
      scheme: 'newomni-app://',
      androidPackage: 'vn.com.ocb.awe',
      supportsAutofill: true,
    ),
    SupportedBankApp(
      id: 'hdb',
      name: 'HDBank',
      scheme: 'hdbankmobile://',
      androidPackage: 'com.vnpay.hdbank',
    ),
    SupportedBankApp(
      id: 'shb',
      name: 'SHB SAHA',
      scheme: 'shbmobile://',
      androidPackage: 'vn.shb.saha.mbanking',
    ),
    SupportedBankApp(
      id: 'lpb',
      name: 'LPBank',
      scheme: 'lv24h://',
      androidPackage: 'vn.com.lpb.lienviet24h',
    ),
    SupportedBankApp(
      id: 'seab',
      name: 'SeAMobile',
      scheme: 'seamobile://app',
      androidPackage: 'vn.com.seabank.mb1',
    ),
    SupportedBankApp(
      id: 'scb',
      name: 'SCB Mobile',
      scheme: 'scbmobilebanking://',
      androidPackage: 'com.vnpay.SCB',
    ),
    SupportedBankApp(
      id: 'nab',
      name: 'Nam A Bank',
      scheme: 'deeplinkapp://nab/softotp',
      androidPackage: 'ops.namabank.com.vn',
    ),
    SupportedBankApp(
      id: 'eib',
      name: 'Eximbank EDigi',
      scheme: 'eximbankmobile://',
      androidPackage: 'com.vnpay.EximBankOmni',
    ),
  ];

  /// Maps a user wallet name (e.g. 'Vietcombank', 'Timo', 'MoMo') to a [SupportedBankApp].
  static SupportedBankApp? resolveForWallet(String walletName) {
    final n = walletName.toLowerCase().replaceAll(' ', '');
    const keywordToId = {
      'vietcombank': 'vcb',
      'vcb': 'vcb',
      'techcom': 'tcb',
      'tcb': 'tcb',
      'mbbank': 'mb',
      'mb': 'mb',
      'acb': 'acb',
      'momo': 'momo',
      'bidv': 'bidv',
      'vietin': 'icb',
      'icb': 'icb',
      'tpbank': 'tpb',
      'tpb': 'tpb',
      'vpbank': 'vpb',
      'vpb': 'vpb',
      'sacom': 'stb',
      'stb': 'stb',
      'agribank': 'vba',
      'vba': 'vba',
      'vib': 'vib',
      'zalopay': 'zalopay',
      'timo': 'timo',
      'cake': 'cake',
      'msb': 'msb',
      'ocb': 'ocb',
      'hdbank': 'hdb',
      'hdb': 'hdb',
      'shb': 'shb',
      'lpbank': 'lpb',
      'lienviet': 'lpb',
      'lpb': 'lpb',
    };
    for (final entry in keywordToId.entries) {
      if (n.contains(entry.key)) {
        for (final app in defaults) {
          if (app.id == entry.value) return app;
        }
      }
    }
    return null;
  }
}

/// Launches external banking/wallet apps into their VietQR transfer flow.
abstract final class VietQrLauncher {
  static const _channel = MethodChannel('com.xtsoft.cashflow/notifications');

  static Future<bool> launch(VietQrPayload payload, SupportedBankApp app) async {
    try {
      final deepLink = app.supportsVietQrDeepLink
          ? payload.buildUniversalDeepLink(appId: app.id)
          : null;
      Uint8List? qrPngBytes;
      if (app.supportsQrImageShare) {
        qrPngBytes = await VietQrImageGenerator.toPngBytes(payload.raw);
      }
      final launched = await _channel.invokeMethod<bool>(
        'launchVietQrPayment',
        {
          'deepLink': deepLink,
          'scheme': app.scheme,
          'packageName': app.androidPackage,
          'directTransferUrl': app.directTransferUrl,
          'qrPngBytes': qrPngBytes,
          'supportsImageShare': app.supportsQrImageShare,
        },
      );
      return launched ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Saves the scanned VietQR payload as a PNG in Pictures/CashFlow so users
  /// can pick it from any banking app's "Chọn ảnh QR" screen to autofill
  /// account, amount, and description.
  static Future<bool> saveQrToGallery(VietQrPayload payload) async {
    try {
      final bytes = await VietQrImageGenerator.toPngBytes(
        payload.raw,
        bankName: payload.bankShortName,
        accountNumber: payload.accountNumber,
        amount: payload.amount,
        createdAt: DateTime.now(),
      );
      if (bytes == null) return false;
      final saved = await _channel.invokeMethod<bool>(
        'saveQrToGallery',
        {'qrPngBytes': bytes},
      );
      return saved ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// Renders a raw EMVCo VietQR payload string into a cute, timestamped,
/// scannable CashFlow PNG card.
abstract final class VietQrImageGenerator {
  static Future<Uint8List?> toPngBytes(
    String rawPayload, {
    int size = 720,
    String? bankName,
    String? accountNumber,
    int? amount,
    DateTime? createdAt,
  }) async {
    if (rawPayload.trim().isEmpty) return null;
    final qrCode = QrCode(
      payload: QrPayload.fromString(rawPayload),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;

    final cardWidth = size.toDouble();
    final cardHeight = (size * 1.08).roundToDouble();
    final ts = createdAt ?? DateTime.now();
    final hh = ts.hour.toString().padLeft(2, '0');
    final mm = ts.minute.toString().padLeft(2, '0');
    final dd = ts.day.toString().padLeft(2, '0');
    final mo = ts.month.toString().padLeft(2, '0');
    final timeText = '$hh:$mm · $dd/$mo';

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    // 1. Soft mint-pastel background so thumbnails stand out in Gallery.
    final bgRect = ui.Rect.fromLTWH(0, 0, cardWidth, cardHeight);
    canvas.drawRect(
      bgRect,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(cardWidth, cardHeight),
          const [ui.Color(0xFFE5F8EF), ui.Color(0xFFF3FBF7)],
        ),
    );

    // 2. Cute inner white rounded card.
    const outerPad = 24.0;
    final innerRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(
        outerPad,
        outerPad,
        cardWidth - outerPad * 2,
        cardHeight - outerPad * 2,
      ),
      const ui.Radius.circular(32),
    );
    canvas.drawRRect(
      innerRect,
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
    canvas.drawRRect(
      innerRect,
      ui.Paint()
        ..color = const ui.Color(0xFFB7E7D2)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // 3. Top header row: cute CashFlow/Bank pill + timestamp badge.
    final headerLabel = (bankName != null && bankName.trim().isNotEmpty)
        ? 'CashFlow · ${bankName.trim()}'
        : 'CashFlow · VietQR';
    const topY = outerPad + 20;
    _drawPill(
      canvas: canvas,
      left: outerPad + 22,
      top: topY,
      text: headerLabel,
      bgColor: const ui.Color(0xFFDCF6EA),
      textColor: const ui.Color(0xFF0B7A54),
      fontSize: 22,
      fontWeight: ui.FontWeight.w700,
    );
    _drawPill(
      canvas: canvas,
      right: cardWidth - outerPad - 22,
      top: topY,
      text: timeText,
      bgColor: const ui.Color(0xFFFFEFE6),
      textColor: const ui.Color(0xFFC85A2B),
      fontSize: 22,
      fontWeight: ui.FontWeight.w700,
    );

    // 4. Pixel-exact QR code with >= 4-module white quiet zone.
    const quietModules = 4;
    final totalModules = moduleCount + quietModules * 2;
    final maxQrBox = cardWidth - outerPad * 2 - 72;
    final modulePx = (maxQrBox ~/ totalModules).clamp(4, 24);
    final qrBoxPx = (modulePx * totalModules).toDouble();
    final qrLeft = ((cardWidth - qrBoxPx) / 2).floorToDouble();
    const qrTop = topY + 62;

    // Pure white quiet zone backing.
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(qrLeft, qrTop, qrBoxPx, qrBoxPx),
        const ui.Radius.circular(18),
      ),
      ui.Paint()
        ..color = Colors.white
        ..isAntiAlias = false,
    );

    // Cute emerald corner brackets around the outside of the quiet zone.
    _drawCornerBrackets(
      canvas,
      ui.Rect.fromLTWH(qrLeft - 6, qrTop - 6, qrBoxPx + 12, qrBoxPx + 12),
      const ui.Color(0xFF10A372),
    );

    final fgPaint = ui.Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    final qrOffset = (quietModules * modulePx).toDouble();
    for (var row = 0; row < moduleCount; row++) {
      for (var col = 0; col < moduleCount; col++) {
        if (qrImage.isDark(row, col)) {
          canvas.drawRect(
            ui.Rect.fromLTWH(
              qrLeft + qrOffset + col * modulePx,
              qrTop + qrOffset + row * modulePx,
              modulePx.toDouble(),
              modulePx.toDouble(),
            ),
            fgPaint,
          );
        }
      }
    }

    // 5. Bottom footer strip: Account number + Amount (if available).
    final footerParts = <String>[
      if (accountNumber != null && accountNumber.trim().isNotEmpty)
        'STK: ${accountNumber.trim()}',
      if (amount != null && amount > 0) '${_formatVnd(amount)} đ',
    ];
    final footerText = footerParts.isEmpty
        ? 'Quét để chuyển khoản nhanh'
        : footerParts.join('  ·  ');
    _drawCenteredText(
      canvas: canvas,
      centerX: cardWidth / 2,
      top: qrTop + qrBoxPx + 18,
      maxWidth: cardWidth - outerPad * 2 - 36,
      text: footerText,
      color: const ui.Color(0xFF163529),
      fontSize: 22,
      fontWeight: ui.FontWeight.w700,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      cardWidth.toInt(),
      cardHeight.toInt(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  static String _formatVnd(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  static void _drawPill({
    required ui.Canvas canvas,
    double? left,
    double? right,
    required double top,
    required String text,
    required ui.Color bgColor,
    required ui.Color textColor,
    required double fontSize,
    required ui.FontWeight fontWeight,
  }) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(maxLines: 1, ellipsis: '…'),
    )
      ..pushStyle(
        ui.TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      )
      ..addText(text);
    final para = builder.build()
      ..layout(const ui.ParagraphConstraints(width: 340));
    final pillW = para.maxIntrinsicWidth + 28;
    final pillH = para.height + 16;
    final pillLeft = left ?? (right! - pillW);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(pillLeft, top, pillW, pillH),
        const ui.Radius.circular(999),
      ),
      ui.Paint()..color = bgColor,
    );
    canvas.drawParagraph(para, ui.Offset(pillLeft + 14, top + 8));
  }

  static void _drawCenteredText({
    required ui.Canvas canvas,
    required double centerX,
    required double top,
    required double maxWidth,
    required String text,
    required ui.Color color,
    required double fontSize,
    required ui.FontWeight fontWeight,
  }) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        maxLines: 1,
        ellipsis: '…',
        textAlign: ui.TextAlign.center,
      ),
    )
      ..pushStyle(
        ui.TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      )
      ..addText(text);
    final para = builder.build()
      ..layout(ui.ParagraphConstraints(width: maxWidth));
    canvas.drawParagraph(para, ui.Offset(centerX - maxWidth / 2, top));
  }

  static void _drawCornerBrackets(
    ui.Canvas canvas,
    ui.Rect rect,
    ui.Color color,
  ) {
    final paint = ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = ui.StrokeCap.round;
    const len = 26.0;
    // Top-left
    canvas.drawPath(
      ui.Path()
        ..moveTo(rect.left, rect.top + len)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.left + len, rect.top),
      paint,
    );
    // Top-right
    canvas.drawPath(
      ui.Path()
        ..moveTo(rect.right - len, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.top + len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      ui.Path()
        ..moveTo(rect.left, rect.bottom - len)
        ..lineTo(rect.left, rect.bottom)
        ..lineTo(rect.left + len, rect.bottom),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      ui.Path()
        ..moveTo(rect.right - len, rect.bottom)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.right, rect.bottom - len),
      paint,
    );
  }
}

/// Pure Dart EMVCo TLV parser for VietQR strings.
abstract final class VietQrParser {
  static const Map<String, String> binToShortName = {
    '970436': 'VCB',
    '970407': 'TCB',
    '970422': 'MB',
    '970416': 'ACB',
    '970418': 'BIDV',
    '970415': 'ICB',
    '970423': 'TPB',
    '970432': 'VPB',
    '970403': 'STB',
    '970405': 'VBA',
    '970441': 'VIB',
    '970437': 'HDB',
    '970448': 'OCB',
    '970426': 'MSB',
    '970443': 'SHB',
    '970431': 'EIB',
    '970440': 'SEAB',
    '970428': 'NAB',
    '970449': 'LPB',
    '546034': 'CAKE',
    '963388': 'TIMO',
    '971005': 'VIETTEL',
    '971011': 'VNPT',
  };

  static VietQrPayload? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Support URL-encoded VietQR links (e.g. https://dl.vietqr.io/pay?ba=acct@bank&am=...)
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        uri.hasScheme &&
        uri.queryParameters.containsKey('ba')) {
      final ba = uri.queryParameters['ba'] ?? '';
      final parts = ba.split('@');
      final account = parts.isNotEmpty ? parts.first : null;
      final bank = parts.length > 1 ? parts[1].toUpperCase() : null;
      final amt = int.tryParse(uri.queryParameters['am'] ?? '');
      return VietQrPayload(
        raw: trimmed,
        bankShortName: bank,
        accountNumber: account,
        amount: amt,
        description: uri.queryParameters['tn'],
      );
    }

    if (trimmed.length < 12 || !trimmed.startsWith('00')) return null;

    final rootTags = _parseTlv(trimmed);
    if (rootTags.isEmpty) return null;

    String? bankBin;
    String? accountNumber;

    // Tag 38 holds NAPAS 247 Merchant Account Information (or fallback 26..39).
    final merchantInfo = rootTags['38'] ?? rootTags['39'] ?? rootTags['26'];
    if (merchantInfo != null) {
      final sub = _parseTlv(merchantInfo);
      final beneficiary = sub['01'];
      if (beneficiary != null) {
        final sub01 = _parseTlv(beneficiary);
        bankBin = sub01['00'] ?? sub['00'];
        accountNumber = sub01['01'] ?? sub['01'];
      } else {
        bankBin = sub['00'];
        accountNumber = sub['01'];
      }
    }

    final amountStr = rootTags['54'];
    final amount =
        amountStr != null ? int.tryParse(amountStr.split('.').first) : null;

    String? description;
    final additional = rootTags['62'];
    if (additional != null) {
      final sub62 = _parseTlv(additional);
      description = sub62['08'] ?? sub62['05'];
    }

    return VietQrPayload(
      raw: trimmed,
      bankBin: bankBin,
      bankShortName: bankBin != null
          ? (binToShortName[bankBin] ?? bankBin)
          : null,
      accountNumber: accountNumber,
      amount: amount,
      description: description,
    );
  }

  static Map<String, String> _parseTlv(String input) {
    final result = <String, String>{};
    var index = 0;
    while (index + 4 <= input.length) {
      final tag = input.substring(index, index + 2);
      final length = int.tryParse(input.substring(index + 2, index + 4));
      if (length == null || length < 0 || index + 4 + length > input.length) {
        break;
      }
      final value = input.substring(index + 4, index + 4 + length);
      result[tag] = value;
      index += 4 + length;
    }
    return result;
  }
}
