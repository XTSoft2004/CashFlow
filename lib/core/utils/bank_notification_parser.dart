import 'package:cash_flow/domain/models/cash_entry.dart';

/// Parsed result extracted from a domestic or international bank/e-wallet
/// push notification.
class ParsedBankTransaction {
  const ParsedBankTransaction({
    required this.bankName,
    required this.amount,
    required this.type,
    required this.rawMessage,
    this.balance,
    this.note,
    this.suggestedCategory = 'Other',
    this.currencyCode = 'VND',
  });

  final String bankName;
  final int amount;
  final CashEntryType type;
  final String rawMessage;
  final int? balance;
  final String? note;
  final String suggestedCategory;
  final String currencyCode;
}

/// Multi-bank regex parser & anti-spam filter for Vietnamese and international
/// bank/e-wallet notifications.
abstract final class BankNotificationParser {
  static final RegExp _amountSuffixRegex = RegExp(
    r'([+-])?\s*([0-9][0-9.,]*)\s*(VND|VNĐ|USD|EUR|GBP|SGD|AUD|CAD|JPY|KRW|THB|MYR|PHP|BRL|đ|d)(?=\s|$|[.,;])',
    caseSensitive: false,
  );

  static final RegExp _amountPrefixRegex = RegExp(
    r'([+-])?\s*(VND|VNĐ|USD|EUR|GBP|SGD|AUD|CAD|JPY|KRW|THB|MYR|PHP|BRL|S\$|\$|€|£|¥|₩)\s*([0-9][0-9.,]*)',
    caseSensitive: false,
  );

  static final RegExp _balanceRegex = RegExp(
    r'(?:SD|Số dư|So du|Balance|Bal|Avail(?:able)? bal(?:ance)?)[:\s]*(?:VND|VNĐ|USD|EUR|GBP|SGD|S\$|\$|€|£|¥|₩)?\s*([0-9][0-9.,]*)\s*(?:VND|VNĐ|USD|EUR|GBP|SGD|đ|d)?',
    caseSensitive: false,
  );

  static final RegExp _descriptionRegex = RegExp(
    r'\b(?:ND|Nội dung|Noi dung|Mo ta|Merchant|Ref)[:\s]+([^.;\n]+)',
    caseSensitive: false,
  );

  static final RegExp _englishMerchantRegex = RegExp(
    r'\b(?:at|to|from)\s+([A-Z0-9][A-Za-z0-9 &*._-]{2,36})',
  );

  /// Built-in Android package IDs for Vietnamese and global banks/e-wallets.
  static const Map<String, String> packageToBank = {
    // Vietnam banks & e-wallets
    'com.VCB': 'Vietcombank',
    'vn.com.techcombank.mb.android': 'Techcombank',
    'com.techcombank.mobile': 'Techcombank',
    'com.mbmobile': 'MB Bank',
    'com.acb.mobile': 'ACB',
    'mobile.acb.com.vn': 'ACB',
    'com.vnpay.bidv': 'BIDV',
    'com.vietinbank.ipay': 'VietinBank',
    'com.tpb.mb.gprsandroid': 'TPBank',
    'com.tpbank.hydro': 'TPBank',
    'com.vpb.online': 'VPBank',
    'com.vpbank.neo': 'VPBank',
    'com.sacombank.ewallet': 'Sacombank',
    'com.sacombank.mbanking': 'Sacombank',
    'com.agribank.plus': 'Agribank',
    'com.vnpay.agribank': 'Agribank',
    'com.vnpay.hdbank': 'HDBank',
    'com.vib.myvib2': 'VIB',
    'vn.com.ocb.omni': 'OCB',
    'com.shb.mbanking': 'SHB',
    'vn.com.msb.smartbanking': 'MSB',
    'com.mservice.momotransfer': 'MoMo',
    'vn.com.vng.zalopay': 'ZaloPay',
    'com.viettel.vtpay': 'ViettelMoney',
    'xyz.be.cake': 'Cake',
    'io.timo.vn': 'Timo',

    // Global neobanks & digital wallets
    'com.revolut.revolut': 'Revolut',
    'com.transferwise.android': 'Wise',
    'com.paypal.android.p2pmobile': 'PayPal',
    'com.google.android.apps.nbu.paisa.user': 'Google Pay',
    'com.google.android.apps.walletnfcrel': 'Google Pay',
    'co.uk.getmondo': 'Monzo',
    'co.uk.monzo.android': 'Monzo',
    'de.number26.android': 'N26',
    'com.nu.production': 'Nubank',

    // US banks
    'com.chase.sig.android': 'Chase',
    'com.infonow.bofa': 'Bank of America',
    'com.wf.wellsfargomobile': 'Wells Fargo',
    'com.konylabs.capitalone': 'Capital One',

    // UK / Global / APAC banks
    'uk.co.hsbc.hsbcukmobilebanking': 'HSBC',
    'hk.com.hsbc.hsbchkmobilebanking': 'HSBC',
    'com.hsbc.hsbcuk.android': 'HSBC',
    'ca.hsbc.hsbccanada': 'HSBC',
    'au.com.hsbc.hsbcaustralia': 'HSBC',
    'mx.hsbc.hsbcmexico': 'HSBC',
    'hk.com.hsbc.paymefromhsbc': 'HSBC',
    'com.citibank.mobile.sg': 'Citibank',
    'com.dbs.sg.dbsmbanking': 'DBSBank',
    'com.ocbc.mobile': 'OCBC',
    'com.ocbcnisp.onemobileapp': 'OCBC',
    'com.kasikorn.retail.mbanking.wap': 'KBank',
    'my.com.maybank2u.m2umobile': 'Maybank',
    'com.globe.gcash.android': 'GCash',
    'com.grabpay': 'GrabPay',

    // Korea
    'com.shinhan.sbanking': 'ShinhanBank',
    'com.shinhan.smartcaremgr': 'ShinhanBank',
    'com.shinhancard.smartshinhan': 'ShinhanBank',
    'com.shcard.smartpay': 'ShinhanBank',
    'com.wooribank.smart.npib': 'Woori',
    'com.wooribank.pib.smart': 'Woori',
    'com.kakaobank.channel': 'KakaoBank',

    // India UPI
    'com.phonepe.app': 'PhonePe',
    'net.one97.paytm': 'Paytm',
  };

  /// User-linked custom package IDs (`packageName -> walletName`) for any
  /// regional/foreign bank not in [packageToBank].
  static final Map<String, String> customPackageToBank = {};

  static const List<String> _ignoredPromoOrOtpKeywords = [
    'otp',
    'mã xác thực',
    'ma xac thuc',
    'verification code',
    'one-time password',
    'security code',
    'ưu đãi',
    'uu dai',
    'khuyến mãi',
    'khuyen mai',
    'voucher',
    'mở thẻ',
    'mo the',
    'lên đến',
    'len den',
    'trúng thưởng',
    'trung thuong',
    'lãi suất',
    'lai suat',
    'promo',
    'discount',
    'up to ',
  ];

  static const List<String> _financialKeywords = [
    // Vietnamese
    'tk',
    'tài khoản',
    'tai khoan',
    'số dư',
    'so du',
    'sd',
    'ghi nợ',
    'ghi no',
    'ghi có',
    'ghi co',
    'thanh toán',
    'thanh toan',
    'nhận được',
    'nhan duoc',
    'chuyển khoản',
    'chuyen khoan',
    'giao dịch',
    'giao dich',
    'biến động',
    'bien dong',
    // English / International
    'debited',
    'credited',
    'spent',
    'charged',
    'paid',
    'received',
    'withdrawn',
    'deposit',
    'transfer',
    'payment',
    'purchase',
    'transaction',
    'balance',
    'acct',
    'account',
    'card',
    'sent you',
  ];

  static bool isKnownBankPackage(
    String packageName, {
    Map<String, String>? customPackages,
  }) =>
      packageToBank.containsKey(packageName) ||
      customPackageToBank.containsKey(packageName) ||
      (customPackages?.containsKey(packageName) ?? false);

  static String _normalizeBankKey(String value) =>
      value.trim().toLowerCase().replaceAll(' ', '');

  static final Set<String> _supportedBankKeys = {
    ...packageToBank.values.map(_normalizeBankKey),
    'vcb',
    'tcb',
    'mb',
    'acb',
    'icb',
    'vpb',
    'tpb',
    'stb',
    'vba',
    'hdb',
    'vtlmoney',
  };

  /// Whether a bank/wallet name or bank code supports Android auto-sync
  /// (either built-in or user-linked via [customPackageToBank]).
  static bool supportsAutoSync(String bankOrWalletName) {
    final key = _normalizeBankKey(bankOrWalletName);
    if (key.isEmpty) return false;
    if (_supportedBankKeys.contains(key)) return true;
    return customPackageToBank.values.any(
      (name) => _normalizeBankKey(name) == key,
    );
  }

  /// Resolves a parsed bank name to an existing user wallet name when they match
  /// regardless of casing or spacing (e.g. `MB Bank` -> `MBBank`).
  static String resolveWalletName(
    String bankName,
    Iterable<String> existingWalletNames,
  ) {
    final target = _normalizeBankKey(bankName);
    for (final wallet in existingWalletNames) {
      if (_normalizeBankKey(wallet) == target) {
        return wallet;
      }
    }
    return bankName;
  }

  static ParsedBankTransaction? parse({
    required String packageOrSource,
    required String title,
    required String body,
    bool requireKnownPackage = false,
    Map<String, String>? customPackages,
  }) {
    if (requireKnownPackage &&
        !isKnownBankPackage(packageOrSource, customPackages: customPackages)) {
      return null;
    }

    final fullText = '$title $body'.trim();
    if (fullText.isEmpty) return null;

    final lower = fullText.toLowerCase();
    for (final blocked in _ignoredPromoOrOtpKeywords) {
      if (lower.contains(blocked)) return null;
    }

    String? sign;
    String? rawNumber;
    String currencyToken = 'VND';

    final suffixMatch = _amountSuffixRegex.firstMatch(fullText);
    if (suffixMatch != null) {
      sign = suffixMatch.group(1);
      rawNumber = suffixMatch.group(2);
      currencyToken = suffixMatch.group(3) ?? 'VND';
    } else {
      final prefixMatch = _amountPrefixRegex.firstMatch(fullText);
      if (prefixMatch != null) {
        sign = prefixMatch.group(1);
        currencyToken = prefixMatch.group(2) ?? 'VND';
        rawNumber = prefixMatch.group(3);
      }
    }
    if (rawNumber == null) return null;

    final hasFinancialContext =
        sign != null || _financialKeywords.any(lower.contains);
    if (!hasFinancialContext) return null;

    final amount = _parseNormalizedAmount(rawNumber, currencyToken);
    if (amount == null || amount <= 0) return null;

    final hasExplicitMinus =
        sign == '-' ||
        lower.contains('ghi nợ') ||
        lower.contains('ghi no') ||
        lower.contains('thanh toán') ||
        lower.contains('thanh toan') ||
        lower.contains('trừ') ||
        lower.contains('debited') ||
        lower.contains('spent') ||
        lower.contains('charged') ||
        lower.contains('withdrawn') ||
        lower.contains('you paid') ||
        lower.contains('paid ') ||
        lower.contains('purchase');
    final isIncome =
        !hasExplicitMinus &&
        (sign == '+' ||
            lower.contains('nhận được') ||
            lower.contains('nhan duoc') ||
            lower.contains('cộng') ||
            lower.contains('ghi có') ||
            lower.contains('ghi co') ||
            lower.contains('credited') ||
            lower.contains('credit') ||
            lower.contains('received') ||
            lower.contains('deposit') ||
            lower.contains('refund') ||
            lower.contains('sent you'));

    int? balance;
    final balMatch = _balanceRegex.firstMatch(fullText);
    if (balMatch != null) {
      balance = _parseNormalizedAmount(balMatch.group(1) ?? '', currencyToken);
    }

    final bankName =
        customPackages?[packageOrSource] ??
        customPackageToBank[packageOrSource] ??
        packageToBank[packageOrSource] ??
        packageOrSource;
    final extractedDesc = _extractDescription(body) ??
        _extractDescription(fullText) ??
        _extractEnglishMerchant(body) ??
        (title.isNotEmpty ? title : null);
    final type = isIncome ? CashEntryType.income : CashEntryType.expense;

    return ParsedBankTransaction(
      bankName: bankName,
      amount: amount,
      type: type,
      rawMessage: fullText,
      balance: balance,
      note: extractedDesc,
      currencyCode: _normalizeCurrencyCode(currencyToken),
      suggestedCategory: _inferCategory(
        type: type,
        text: '${extractedDesc ?? ''} $lower',
      ),
    );
  }

  static String _normalizeCurrencyCode(String token) {
    return switch (token.trim().toUpperCase()) {
      'VNĐ' || 'Đ' || 'D' || 'VND' => 'VND',
      '\$' || 'USD' => 'USD',
      '€' || 'EUR' => 'EUR',
      '£' || 'GBP' => 'GBP',
      'S\$' || 'SGD' => 'SGD',
      '¥' || 'JPY' => 'JPY',
      '₩' || 'KRW' => 'KRW',
      final other => other,
    };
  }

  static int? _parseNormalizedAmount(String rawNumber, String currencyToken) {
    final trimmed = rawNumber.trim();
    if (trimmed.isEmpty) return null;
    final code = _normalizeCurrencyCode(currencyToken);
    const zeroDecimalCurrencies = {'VND', 'JPY', 'KRW'};
    if (!zeroDecimalCurrencies.contains(code)) {
      final decMatch = RegExp(r'^([0-9.,]+)[.,]([0-9]{1,2})$').firstMatch(trimmed);
      if (decMatch != null) {
        final whole = (decMatch.group(1) ?? '').replaceAll(RegExp(r'[.,]'), '');
        final frac = (decMatch.group(2) ?? '').padRight(2, '0');
        final wholeInt = int.tryParse(whole);
        final fracInt = int.tryParse(frac) ?? 0;
        if (wholeInt != null) {
          return fracInt >= 50 ? wholeInt + 1 : wholeInt;
        }
      }
    }
    final digits = trimmed.replaceAll(RegExp(r'[.,]'), '');
    return int.tryParse(digits);
  }

  static String? _extractDescription(String text) {
    final m = _descriptionRegex.firstMatch(text);
    if (m == null) return null;
    final cleaned = m.group(1)?.trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    return cleaned;
  }

  static String? _extractEnglishMerchant(String text) {
    final m = _englishMerchantRegex.firstMatch(text);
    if (m == null) return null;
    final cleaned = m.group(1)?.trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    return cleaned;
  }

  static String _inferCategory({
    required CashEntryType type,
    required String text,
  }) {
    if (type == CashEntryType.income) return 'Salary';
    final lower = text.toLowerCase();
    if (lower.contains('pho') ||
        lower.contains('phở') ||
        lower.contains('cafe') ||
        lower.contains('cà phê') ||
        lower.contains('ca phe') ||
        lower.contains('coffee') ||
        lower.contains('starbucks') ||
        lower.contains('highlands') ||
        lower.contains('restaurant') ||
        lower.contains('mcdonald') ||
        lower.contains('kfc') ||
        lower.contains('trà') ||
        lower.contains('tra sua') ||
        lower.contains('cơm') ||
        lower.contains('bún') ||
        lower.contains('grabfood') ||
        lower.contains('shopeefood') ||
        lower.contains('ubereats') ||
        lower.contains('winmart') ||
        lower.contains('circle k')) {
      return 'Food';
    }
    if (lower.contains('grab') ||
        lower.contains('uber') ||
        lower.contains('lyft') ||
        lower.contains('xanh sm') ||
        lower.contains('xăng') ||
        lower.contains('xang') ||
        lower.contains('fuel') ||
        lower.contains('gas') ||
        lower.contains('taxi') ||
        lower.contains('be ') ||
        lower.contains('gửi xe')) {
      return 'Transport';
    }
    if (lower.contains('điện') ||
        lower.contains('nước') ||
        lower.contains('internet') ||
        lower.contains('wifi') ||
        lower.contains('thuê nhà') ||
        lower.contains('rent') ||
        lower.contains('electricity')) {
      return 'Housing';
    }
    if (lower.contains('shopee') ||
        lower.contains('lazada') ||
        lower.contains('tiki') ||
        lower.contains('tiktok') ||
        lower.contains('amazon') ||
        lower.contains('walmart') ||
        lower.contains('apple')) {
      return 'Shopping';
    }
    return 'Other';
  }
}
