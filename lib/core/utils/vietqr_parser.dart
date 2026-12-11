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
  });

  final String id;
  final String name;
  final String scheme;
  final String androidPackage;

  static const List<SupportedBankApp> defaults = [
    SupportedBankApp(
      id: 'vcb',
      name: 'Vietcombank',
      scheme: 'vietcombank://',
      androidPackage: 'com.VCB',
    ),
    SupportedBankApp(
      id: 'tcb',
      name: 'Techcombank',
      scheme: 'techcombank://',
      androidPackage: 'vn.com.techcombank.mb.android',
    ),
    SupportedBankApp(
      id: 'mb',
      name: 'MB Bank',
      scheme: 'mbbank://',
      androidPackage: 'com.mbmobile',
    ),
    SupportedBankApp(
      id: 'acb',
      name: 'ACB ONE',
      scheme: 'acbmobile://',
      androidPackage: 'com.acb.mobile',
    ),
    SupportedBankApp(
      id: 'momo',
      name: 'MoMo',
      scheme: 'momo://',
      androidPackage: 'com.mservice.momotransfer',
    ),
  ];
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
  };

  static VietQrPayload? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length < 12 || !trimmed.startsWith('00')) return null;

    final rootTags = _parseTlv(trimmed);
    if (rootTags.isEmpty) return null;

    String? bankBin;
    String? accountNumber;

    // Tag 38 holds NAPAS 247 Merchant Account Information.
    final merchantInfo = rootTags['38'];
    if (merchantInfo != null) {
      final sub38 = _parseTlv(merchantInfo);
      final beneficiary = sub38['01'];
      if (beneficiary != null) {
        final sub01 = _parseTlv(beneficiary);
        bankBin = sub01['00'];
        accountNumber = sub01['01'];
      }
    }

    final amountStr = rootTags['54'];
    final amount = amountStr != null ? int.tryParse(amountStr.split('.').first) : null;

    String? description;
    final additional = rootTags['62'];
    if (additional != null) {
      final sub62 = _parseTlv(additional);
      description = sub62['08'];
    }

    return VietQrPayload(
      raw: trimmed,
      bankBin: bankBin,
      bankShortName: bankBin != null ? binToShortName[bankBin] : null,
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
