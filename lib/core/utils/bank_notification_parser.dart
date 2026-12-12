import 'package:cash_flow/core/utils/bank_email_parser.dart';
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
    this.transactionTime,
    this.reference,
    this.accountLastFour,
  });

  final String bankName;
  final int amount;
  final CashEntryType type;
  final String rawMessage;
  final int? balance;
  final String? note;
  final String suggestedCategory;
  final String currencyCode;
  final DateTime? transactionTime;
  final String? reference;
  final String? accountLastFour;
}

/// Multi-bank regex parser & anti-spam filter for Vietnamese and international
/// bank/e-wallet notifications.
abstract final class BankNotificationParser {
  static final RegExp _amountSuffixRegex = RegExp(
    r'([+-])?\s*([0-9]+(?:[.,][0-9]+| [0-9]{3}(?![0-9]))*)\s*(VND|VNĐ|USD|EUR|GBP|SGD|AUD|CAD|JPY|KRW|THB|MYR|PHP|BRL|₫|đồng|dong|đ|d)(?=\s|$|[.,;:|)/\-\]])',
    caseSensitive: false,
  );

  static final RegExp _amountPrefixRegex = RegExp(
    r'([+-])?\s*(VND|VNĐ|USD|EUR|GBP|SGD|AUD|CAD|JPY|KRW|THB|MYR|PHP|BRL|S\$|\$|€|£|¥|₩)\s*([+-])?\s*([0-9]+(?:[.,][0-9]+| [0-9]{3}(?![0-9]))*)',
    caseSensitive: false,
  );

  static final RegExp _balanceRegex = RegExp(
    r'(?:SD|Số dư(?: cuối| mới(?: của tài khoản trên là)?| hiện tại| khả dụng)?|So du(?: moi| hien tai| kha dung)?|Balance|Bal|Avail(?:able)? bal(?:ance)?)[:\s]*(?:VND|VNĐ|USD|EUR|GBP|SGD|S\$|\$|€|£|¥|₩)?\s*([0-9]+(?:[.,][0-9]+| [0-9]{3}(?![0-9]))*)\s*(?:VND|VNĐ|USD|EUR|GBP|SGD|₫|đồng|dong|đ|d)?',
    caseSensitive: false,
  );

  static final RegExp _descriptionRegex = RegExp(
    r'\b(?:ND|Nội dung|Noi dung|Mô tả|Mo ta|Lời nhắn|Loi nhan|Merchant|Ref)[:\s]+([^.;\n]+)',
    caseSensitive: false,
  );

  static final RegExp _englishMerchantRegex = RegExp(
    r'\b(?:at|to|from)\s+([A-Z0-9][A-Za-z0-9 &*._-]{2,36})',
  );

  /// Built-in Android package IDs for Vietnamese and global banks/e-wallets.
  static const Map<String, String> packageToBank = {
    // Vietnam banks & e-wallets
    'com.VCB': 'Vietcombank',
    'vn.com.techcombank.bb.app': 'Techcombank',
    'vn.com.techcombank.bb.corp.app': 'Techcombank',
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
    'com.vnpay.vpbankonline': 'VPBank',
    'com.sacombank.ewallet': 'Sacombank',
    'com.sacombank.mbanking': 'Sacombank',
    'com.agribank.plus': 'Agribank',
    'com.vnpay.agribank': 'Agribank',
    'com.vnpay.Agribank3g': 'Agribank',
    'com.vnpay.hdbank': 'HDBank',
    'com.vib.myvib2': 'VIB',
    'com.vn.vib.mobileapp': 'VIB',
    'vn.com.ocb.omni': 'OCB',
    'com.ocb.omni': 'OCB',
    'com.shb.mbanking': 'SHB',
    'vn.shb.mbanking': 'SHB',
    'com.lpb.lienviet24h': 'LPBank',
    'vn.com.seabank.mb1': 'SeABank',
    'vn.com.msb.smartbanking': 'MSB',
    'vn.com.msb.smartBanking': 'MSB',
    'com.mservice.momotransfer': 'MoMo',
    'vn.com.vng.zalopay': 'ZaloPay',
    'com.viettel.vtpay': 'ViettelMoney',
    'xyz.be.cake': 'Cake',
    'io.timo.vn': 'Timo',
    'io.lifestyle.plus': 'Timo',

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
    'up to',
    'chưa thành công',
    'chua thanh cong',
    'thất bại',
    'that bai',
    'không thành công',
    'khong thanh cong',
    'đang xử lý',
    'dang xu ly',
    'chờ xử lý',
    'cho xu ly',
    'yêu cầu thanh toán',
    'yeu cau thanh toan',
    'yêu cầu chuyển tiền',
    'yêu cầu chuyển khoản',
    'nhắc thanh toán',
    'đã đến kỳ thanh toán',
    'da den ky thanh toan',
    'hạn thanh toán',
    'han thanh toan',
    'tặng bạn',
    'tang ban',
    'đăng ký ngay',
    'dang ky ngay',
    'tối đa',
    'toi da',
    'payment request',
    'requested money',
    'requested payment',
    'payment due',
    'scheduled payment',
    'declined',
    'bị từ chối',
    'bi tu choi',
    'chờ xác nhận',
    'cho xac nhan',
    'chờ thanh toán',
    'cho thanh toan',
    'đến hạn thanh toán',
    'den han thanh toan',
    'unsuccessful',
    'failed',
    'pending',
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
    'số tiền',
    'trả lãi',
    'tra lai',
    'so tien',
    'thay đổi',
    'thay doi',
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
    final isGmailNotification = packageOrSource == 'com.google.android.gm';
    final gmailDetectedBank = isGmailNotification
        ? BankEmailParser.detectBankName(title, '$title $body')
        : null;
    if (isGmailNotification && gmailDetectedBank == null) {
      return null;
    }

    if (!isGmailNotification &&
        requireKnownPackage &&
        !isKnownBankPackage(packageOrSource, customPackages: customPackages)) {
      return null;
    }

    final raw = '$title $body'.trim();
    final fullText = raw
        .replaceAll(RegExp(r'[\u00a0\u202f]'), ' ')
        .replaceAll('\u2212', '-')
        // Android VCB and some Shortcut payloads use decomposed accents or
        // concatenate the next field directly after a number.
        .replaceAll('u\u0301', 'ú')
        .replaceAll('ô\u0301', 'ố')
        .replaceAllMapped(_joinedBankFields, (_) => ' ');
    if (fullText.isEmpty) return null;
    final bankName =
        gmailDetectedBank ??
        customPackages?[packageOrSource] ??
        customPackageToBank[packageOrSource] ??
        packageToBank[packageOrSource] ??
        packageOrSource;
    final narrative = _narrativeField.firstMatch(fullText);
    final transactionText = narrative == null
        ? fullText
        : fullText.substring(0, narrative.start);
    if (_blockedPattern.hasMatch(transactionText)) return null;
    final selected =
        _parseVndTemplate(bankName, fullText) ??
        _transactionAmount(transactionText);
    if (selected == null) return null;
    final (amount, currencyToken, type) = selected;

    final balMatch = _balanceRegex.firstMatch(fullText);
    final balance = balMatch == null
        ? null
        : _parseNormalizedAmount(balMatch.group(1) ?? '', currencyToken);

    final extractedDesc =
        _extractDescription(body) ??
        _extractDescription(fullText) ??
        _extractEnglishMerchant(body) ??
        (title.isNotEmpty ? title : null);

    return ParsedBankTransaction(
      bankName: bankName,
      amount: amount,
      type: type,
      rawMessage: raw,
      balance: balance,
      note: extractedDesc,
      currencyCode: _normalizeCurrencyCode(currencyToken),
      suggestedCategory: _inferCategory(
        type: type,
        text: extractedDesc ?? transactionText,
      ),
      transactionTime: _extractTransactionTime(
        transactionText,
        vietnamTime: currencyToken == 'VND',
      ),
      reference: extractReference(fullText),
      accountLastFour: extractAccountLastFour(transactionText),
    );
  }

  static final _blockedPattern = RegExp(
    r'(?:^|[^\p{L}\p{N}])(?:' +
        _ignoredPromoOrOtpKeywords.map(RegExp.escape).join('|') +
        r')(?=$|[^\p{L}\p{N}])',
    unicode: true,
    caseSensitive: false,
  );
  static final _narrativeField = RegExp(
    r'(?:^|[\s.|;])(?:ND|nội dung(?: giao dịch)?|noi dung(?: giao dich)?|mô tả|mo ta|lời nhắn|loi nhan|description|memo)\s*:',
    caseSensitive: false,
  );
  static final _direction = RegExp(
    r'(?<!\p{L})(?:(ghi có|ghi co|vừa tăng|vua tang|trả lãi|tra lai|nhận được|nhan duoc|nhận chuyển khoản|nhan chuyen khoan|nhận tiền|nhan tien|nhận lì xì|nhan li xi|tiền vào|tien vao|cộng tiền|cong tien|hoàn tiền|hoan tien|nạp tiền|nap tien|credited|received|deposit|refund(?:ed)?|sent you)|(ghi nợ|ghi no|vừa giảm|vua giam|đã thực hiện giao dịch|da thuc hien giao dich|vừa được sử dụng|vua duoc su dung|thanh toán|thanh toan|chuyển tiền thành công|chuyen tien thanh cong|chuyển khoản thành công|chuyen khoan thanh cong|chuyển tiền đến|chuyen tien den|đã chuyển tiền|da chuyen tien|trừ tiền|tru tien|rút tiền|rut tien|tiền ra|tien ra|debited|spent|charged|withdrawn|paid|purchase))(?!\p{L})',
    unicode: true,
    caseSensitive: false,
  );
  static final _joinedBankFields = RegExp(
    r'(?:(?<=\d)|(?<=VND)|(?<=VNĐ))(?=(?:TK|PS|GD|SD(?: KHA DUNG)?|ND|SO GD)\s*:)',
    caseSensitive: false,
  );
  // Highest priority only in known bank formats with a field that owns the amount.
  static final _acbAmount = RegExp(
    r'\b(?:TK|STK)\s*[: ]?\s*[\d*xX]+\s*\(VND\)\s*([+-])\s*(\d+(?:[.,]\d+)*)\b(?=\s*(?:lúc|luc|ngày|ngay|[.;|]|$))',
    caseSensitive: false,
  );
  static final _cakeAmount = RegExp(
    r'số dư tài khoản [^;\r\n]{1,64}?\bvừa (tăng|giảm)\s*(\d+(?:[.,]\d+)*)\s*(?=(?:[₫đ.]|VND|VNĐ|$))',
    caseSensitive: false,
  );

  static (int, String, CashEntryType)? _parseVndTemplate(
    String bank,
    String text,
  ) {
    final rule = switch (bank.toLowerCase()) {
      'acb' => _acbAmount,
      'cake' || 'cake by vpbank' => _cakeAmount,
      _ => null,
    };
    final matches = rule?.allMatches(text).toList();
    if (matches == null || matches.length != 1) return null;
    final match = matches.single;
    final amount = _parseNormalizedAmount(match.group(2)!, 'VND');
    if (amount == null || amount <= 0) return null;
    final sign = match.group(1)!.toLowerCase();
    return (
      amount,
      'VND',
      sign == '+' || sign == 'tăng'
          ? CashEntryType.income
          : CashEntryType.expense,
    );
  }

  static String? extractAccountLastFour(String text) =>
      _accountRegex.firstMatch(text)?.group(1);

  static final _refundMarker = RegExp(
    r'hoàn tiền giao dịch|hoan tien giao dich|refund for',
    caseSensitive: false,
  );
  static final _refundStatus = RegExp(
    r'^[^.;\n]{0,100}[.;]\s*(?:payment|transaction)\s+refunded\b',
    caseSensitive: false,
  );
  static final _nonTransactionField = RegExp(
    r'(?:^|[^\p{L}])(?:SD|số dư(?: cuối| mới(?: của tài khoản trên là)?| hiện tại| khả dụng)?|so du(?: moi| hien tai| kha dung)?|(?:available )?bal(?:ance)?|dư nợ hiện tại(?: trên thẻ là)?|du no hien tai|phí(?: giao dịch)?|phi(?: giao dich)?|fee|hạn mức(?: khả dụng là)?|han muc|limit)\s*[:=]?\s*$',
    unicode: true,
    caseSensitive: false,
  );
  static final _shortFields = RegExp(
    r'\b(?:gd|ps|stk)\b',
    caseSensitive: false,
  );
  static final _referenceRegex = RegExp(
    r'\b(?:ref(?:erence)?|mã gd|ma gd|mã giao dịch|ma giao dich|số gd|so gd|trace|rrn|utr)\s*[:#]?\s*([a-z0-9][a-z0-9-]{5,})\b|\b(FT[0-9][A-Z0-9]{6,})\b|\bGD\s+([A-Z0-9]{8,})(?=\s+\d{6}-|\s*$)',
    caseSensitive: false,
  );
  static final _accountRegex = RegExp(
    r'\b(?:stk|tk|tài khoản(?: chuyển| nhận)?|tai khoan(?: chuyen| nhan)?|acct|account|card)\s*[:#]?\s*(?:[a-z]{2,5}\s+)?[0-9*xX•]*(\d{4})(?![0-9*xX•])',
    caseSensitive: false,
  );

  // Some trusted banking apps post a balance-change hint without any amount.
  // Treat it as source health information, never as a transaction.
  static bool isAmountlessBalanceAlert(String title, String body) {
    final text = '$title $body';
    return !_blockedPattern.hasMatch(text) &&
        !_amountSuffixRegex.hasMatch(text) &&
        !_amountPrefixRegex.hasMatch(text) &&
        RegExp(
          r'(?:biến động số dư|thay đổi số dư|số dư (?:đã |vừa )?thay đổi|bien dong so du|thay doi so du|balance chang(?:e|ed))',
          caseSensitive: false,
        ).hasMatch(text);
  }

  static String? extractReference(String text) {
    final match = _referenceRegex.firstMatch(text);
    return (match?.group(1) ?? match?.group(2) ?? match?.group(3))
        ?.toUpperCase();
  }

  static (int, String, CashEntryType)? _transactionAmount(String text) {
    final matches = [
      for (final m in _amountSuffixRegex.allMatches(text))
        (match: m, sign: m.group(1), number: m.group(2)!, token: m.group(3)!),
      for (final m in _amountPrefixRegex.allMatches(text))
        (
          match: m,
          sign: m.group(1) ?? m.group(3),
          number: m.group(4)!,
          token: m.group(2)!,
        ),
    ]..sort((a, b) => a.match.start.compareTo(b.match.start));
    final lower = text.toLowerCase();
    final financialContext =
        _financialKeywords.any(lower.contains) || _shortFields.hasMatch(text);
    final candidates = <(int, String, CashEntryType)>{};
    var previousEnd = 0;
    var bestPriority = 0;
    for (final candidate in matches) {
      if (candidate.match.start < previousEnd) continue;
      final prefix = text.substring(previousEnd, candidate.match.start);
      previousEnd = candidate.match.end;
      if (_nonTransactionField.hasMatch(prefix)) continue;
      final sign = candidate.sign;
      final verb = _direction.allMatches(prefix).lastOrNull;
      final refund =
          _refundMarker.hasMatch(prefix) ||
          _refundStatus.hasMatch(text.substring(candidate.match.end));
      if (sign == null && verb == null || sign != null && !financialContext) {
        continue;
      }
      final priority = sign == null ? 1 : 2;
      if (priority < bestPriority) continue;
      final amount = _parseNormalizedAmount(candidate.number, candidate.token);
      if (amount == null || amount <= 0) continue;
      if (priority > bestPriority) candidates.clear();
      bestPriority = priority;
      final income =
          sign == '+' || (sign == null && (refund || verb?.group(1) != null));
      candidates.add((
        amount,
        _normalizeCurrencyCode(candidate.token),
        income ? CashEntryType.income : CashEntryType.expense,
      ));
    }
    return candidates.length == 1 ? candidates.single : null;
  }

  static final RegExp _dmyTimeRegex = RegExp(
    r'\b(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2}|\d{2})\s*(?:lúc|luc|at|-|,|;|\s)\s*(\d{1,2}):(\d{2})(?::(\d{2}))?',
    caseSensitive: false,
  );
  static final RegExp _ymdTimeRegex = RegExp(
    r'\b(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})[T\s](\d{1,2}):(\d{2})(?::(\d{2}))?',
  );
  static final RegExp _timeDmyRegex = RegExp(
    r'\b(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(?:ngày|ngay|on|-|,|\s)\s*(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2})\b',
    caseSensitive: false,
  );

  static DateTime? _extractTransactionTime(
    String text, {
    required bool vietnamTime,
  }) {
    DateTime? build(int y, int mo, int d, int h, int mi, int s) {
      if (mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59 || s > 59) {
        return null;
      }
      final year = y < 100 ? 2000 + y : y;
      final wallClock = DateTime.utc(year, mo, d, h, mi, s);
      if (wallClock.day != d || wallClock.month != mo) return null;
      return vietnamTime
          ? wallClock.subtract(const Duration(hours: 7)).toLocal()
          : DateTime(year, mo, d, h, mi, s);
    }

    final dmy = _dmyTimeRegex.firstMatch(text);
    if (dmy != null) {
      return build(
        int.parse(dmy.group(3)!),
        int.parse(dmy.group(2)!),
        int.parse(dmy.group(1)!),
        int.parse(dmy.group(4)!),
        int.parse(dmy.group(5)!),
        int.tryParse(dmy.group(6) ?? '') ?? 0,
      );
    }

    final ymd = _ymdTimeRegex.firstMatch(text);
    if (ymd != null) {
      return build(
        int.parse(ymd.group(1)!),
        int.parse(ymd.group(2)!),
        int.parse(ymd.group(3)!),
        int.parse(ymd.group(4)!),
        int.parse(ymd.group(5)!),
        int.tryParse(ymd.group(6) ?? '') ?? 0,
      );
    }

    final timeDmy = _timeDmyRegex.firstMatch(text);
    if (timeDmy != null) {
      return build(
        int.parse(timeDmy.group(6)!),
        int.parse(timeDmy.group(5)!),
        int.parse(timeDmy.group(4)!),
        int.parse(timeDmy.group(1)!),
        int.parse(timeDmy.group(2)!),
        int.tryParse(timeDmy.group(3) ?? '') ?? 0,
      );
    }
    return null;
  }

  static String _normalizeCurrencyCode(String token) {
    return switch (token.trim().toUpperCase()) {
      'VNĐ' || 'Đ' || 'D' || '₫' || 'ĐỒNG' || 'DONG' || 'VND' => 'VND',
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
    var trimmed = rawNumber.trim().replaceAll(' ', ',');
    if (trimmed.isEmpty) return null;
    final code = _normalizeCurrencyCode(currencyToken);
    if (code == 'VND' && RegExp(r'^[0-9,]+\.[0]{2}$').hasMatch(trimmed)) {
      trimmed = trimmed.substring(0, trimmed.length - 3);
    }
    const zeroDecimalCurrencies = {'VND', 'JPY', 'KRW'};
    if (!zeroDecimalCurrencies.contains(code)) {
      final decMatch = RegExp(r'^([0-9.,]+)[.,]([0-9]{1,2})$')
          .firstMatch(trimmed);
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
    if (!RegExp(
      r'^(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+|[0-9]{1,3}(?:\.[0-9]{3})+)$',
    ).hasMatch(trimmed)) {
      return null;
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
    if (type == CashEntryType.income) {
      return RegExp(
            r'lương|luong|payroll|salary',
            caseSensitive: false,
          ).hasMatch(text)
          ? 'Salary'
          : 'Other';
    }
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
