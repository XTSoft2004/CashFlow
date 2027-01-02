import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

class ParsedNaturalTransaction {
  const ParsedNaturalTransaction({
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    this.walletName,
  });

  final String title;
  final int? amount;
  final CashEntryType type;
  final String category;
  final String? walletName;
}

/// Offline Vietnamese natural-language parser for quick text & voice input
/// (e.g. "ăn trưa 45k tiền mặt", "đổ xăng 80k momo", "nhận lương 15tr vcb").
abstract final class NaturalTransactionParser {
  static const _currency = r'(?:\s*(?:đồng|dong|vnd|vnđ|₫|đ))?(?![\p{L}\d])';

  static final RegExp _amountTokenRegex = RegExp(
    r'(\d{1,3}(?:[.,]\d{3})+(?!\d)|\d+(?:[.,]\d+)?)'
    r'(?:\s*(triệu|trieu|củ|cu|tr|m|ngàn|ngan|nghìn|nghin|k|lít|lit))?'
    '$_currency',
    caseSensitive: false,
    unicode: true,
  );

  /// "2 triệu rưỡi", "1 triệu 2", "2 triệu 500 nghìn", "1tr2".
  static final RegExp _compoundMillionRegex = RegExp(
    r'(\d+)\s*(?:triệu|trieu|củ|tr)\s*'
    r'(?:(rưỡi|ruoi)|(\d{1,3})(?:\s*(k|nghìn|nghin|ngàn|ngan))?)'
    '$_currency',
    caseSensitive: false,
    unicode: true,
  );

  static const _incomeHints = [
    'lương',
    'luong',
    'thưởng',
    'thuong',
    'nhận',
    'nhan',
    'thu nhập',
    'thu nhap',
    'hoàn tiền',
    'hoan tien',
    'bán',
    'ban ',
    'lãi',
    'lai ',
    'trúng',
    'cho ',
    'tặng',
  ];

  static const _categoryKeywords = <String, List<String>>{
    'Food': [
      'ăn',
      'an ',
      'uống',
      'uong',
      'cà phê',
      'ca phe',
      'cafe',
      'coffee',
      'trà sữa',
      'tra sua',
      'cơm',
      'com ',
      'phở',
      'pho',
      'bún',
      'bun',
      'nhậu',
      'nhau',
      'siêu thị',
      'sieu thi',
      'chợ',
      'cho ',
      'bữa',
      'sáng',
      'trưa',
      'tối',
    ],
    'Transport': [
      'xăng',
      'xang',
      'gửi xe',
      'gui xe',
      'grab',
      'be ',
      'xanh sm',
      'taxi',
      'xe buýt',
      'vé xe',
      've xe',
      'vé tàu',
      'máy bay',
      'sửa xe',
      'rửa xe',
      'đổ xăng',
    ],
    'Housing': [
      'tiền nhà',
      'tien nha',
      'thuê nhà',
      'thue nha',
      'phòng trọ',
      'phong tro',
      'điện',
      'dien',
      'nước',
      'nuoc',
      'internet',
      'wifi',
      'mạng',
      'rác',
      'chung cư',
    ],
    'Shopping': [
      'mua',
      'shop',
      'shopee',
      'lazada',
      'tiki',
      'quần áo',
      'quan ao',
      'giày',
      'giay',
      'điện thoại',
      'sách',
      'mỹ phẩm',
      'thuốc',
      'thuoc',
    ],
    'Salary': ['lương', 'luong', 'thưởng', 'thuong', 'hoa hồng', 'lãi'],
  };

  static const _walletAliases = <String, List<String>>{
    'Tiền mặt': ['tiền mặt', 'tien mat', 'cash', 'mặt'],
    'MoMo': ['momo', 'mo mo'],
    'Vietcombank': ['vietcombank', 'vcb'],
    'Timo': ['timo'],
    'Techcombank': ['techcombank', 'tcb'],
    'MB Bank': ['mb bank', 'mbbank', 'mb'],
    'BIDV': ['bidv'],
    'VietinBank': ['vietinbank', 'vietin', 'ipay'],
    'TPBank': ['tpbank', 'tp bank'],
    'VPBank': ['vpbank', 'vp bank'],
    'ACB': ['acb'],
    'ZaloPay': ['zalopay', 'zalo pay', 'zalo'],
  };

  static ParsedNaturalTransaction parse(
    String raw, {
    Iterable<String> availableWallets = const [],
    LearnedCategoryService? learnedCategoryService,
  }) {
    final text = raw.trim();
    if (text.isEmpty) {
      return const ParsedNaturalTransaction(
        title: '',
        amount: null,
        type: CashEntryType.expense,
        category: 'Other',
      );
    }

    final lower = text.toLowerCase();
    int? parsedAmount;
    RegExpMatch? matchedAmount;

    final compound = _compoundMillionRegex.firstMatch(text);
    if (compound != null) {
      parsedAmount = _parseCompoundMillion(compound);
      matchedAmount = compound;
    }

    for (final m in _amountTokenRegex.allMatches(text)) {
      if (parsedAmount != null) break;
      final numRaw = m.group(1)!;
      final unit = (m.group(2) ?? '').toLowerCase();
      final value = _parseScaledNumber(numRaw, unit);
      if (value != null && value >= 100) {
        parsedAmount = value;
        matchedAmount = m;
        break;
      }
    }

    // Detect wallet (prefer user's exact configured wallet name).
    String? matchedWallet;
    String? walletTokenToStrip;
    for (final w in availableWallets) {
      final wLower = w.toLowerCase();
      if (lower.contains(wLower)) {
        matchedWallet = w;
        walletTokenToStrip = wLower;
        break;
      }
    }
    if (matchedWallet == null) {
      for (final entry in _walletAliases.entries) {
        for (final alias in entry.value) {
          if (RegExp('(?:^|\\s)${RegExp.escape(alias)}(?:\\s|\$)')
              .hasMatch(lower)) {
            matchedWallet = _resolveWallet(entry.key, availableWallets);
            walletTokenToStrip = alias;
            break;
          }
        }
        if (matchedWallet != null) break;
      }
    }

    // Build clean title by stripping matched amount and wallet phrase.
    var titleWork = text;
    if (matchedAmount != null) {
      titleWork = titleWork.replaceRange(
        matchedAmount.start,
        matchedAmount.end,
        ' ',
      );
    }
    if (walletTokenToStrip != null) {
      titleWork = titleWork.replaceAll(
        RegExp(
          '(?:^|\\s)(?:bằng|bang|qua|ví|vi|từ|tu)?\\s*${RegExp.escape(walletTokenToStrip)}(?=\\s|\$)',
          caseSensitive: false,
        ),
        ' ',
      );
    }
    titleWork = titleWork.replaceAll(RegExp(r'\s+'), ' ').trim();
    final title = titleWork.isEmpty
        ? text
        : '${titleWork[0].toUpperCase()}${titleWork.substring(1)}';

    final isIncome = _incomeHints.any(lower.contains);
    final type = isIncome ? CashEntryType.income : CashEntryType.expense;

    final learned = learnedCategoryService?.suggestCategory(
      title: title,
      raw: text,
    );
    var category = learned ?? 'Other';
    if (learned == null) {
      for (final entry in _categoryKeywords.entries) {
        if (entry.value.any(lower.contains)) {
          category = entry.key;
          break;
        }
      }
      if (isIncome && category == 'Other') {
        category = 'Salary';
      }
    }

    return ParsedNaturalTransaction(
      title: title,
      amount: parsedAmount,
      type: type,
      category: category,
      walletName: matchedWallet,
    );
  }

  static int _parseCompoundMillion(RegExpMatch m) {
    final millions = int.parse(m.group(1)!) * 1000000;
    final tail = m.group(3);
    if (tail == null) return millions + 500000;
    // "1 triệu 2" is 1.2 million, "1 triệu 250" is 1.25 million.
    final scaled = m.group(4) != null ? tail : tail.padRight(3, '0');
    return millions + int.parse(scaled) * 1000;
  }

  static final RegExp _grouped = RegExp(r'^\d{1,3}(?:[.,]\d{3})+$');

  static int? _parseScaledNumber(String numRaw, String unit) {
    final normalized = numRaw.replaceAll(',', '.');
    if (unit.isEmpty) {
      final digits = numRaw.replaceAll(RegExp(r'[.,]'), '');
      return int.tryParse(digits);
    }
    final multiplier = switch (unit) {
      'triệu' || 'trieu' || 'củ' || 'cu' || 'tr' || 'm' => 1000000,
      'lít' || 'lit' => 100000,
      'k' || 'ngàn' || 'ngan' || 'nghìn' || 'nghin' => 1000,
      _ => 1,
    };
    // "1.250 triệu" is a decimal; "45.000 nghìn" is a grouped whole number.
    final base = multiplier < 100000 && _grouped.hasMatch(numRaw)
        ? double.tryParse(numRaw.replaceAll(RegExp(r'[.,]'), ''))
        : double.tryParse(normalized);
    if (base == null) return null;
    return (base * multiplier).round();
  }

  static String _resolveWallet(String canonical, Iterable<String> available) {
    final target = canonical.toLowerCase().replaceAll(' ', '');
    for (final w in available) {
      if (w.toLowerCase().replaceAll(' ', '') == target) return w;
    }
    return canonical;
  }
}
