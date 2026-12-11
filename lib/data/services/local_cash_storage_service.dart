import 'package:cash_flow/data/models/cash_entry_dto.dart';

/// Stateless local storage service.
/// shortcut: In-memory backing store for the starter/prototype base; swap internals for SQLite/Drift or SharedPreferences without changing Repository.
class LocalCashStorageService {
  LocalCashStorageService({List<CashEntryDto>? seed})
    : _records = List<CashEntryDto>.from(seed ?? _defaultSeed);

  final List<CashEntryDto> _records;

  Future<List<CashEntryDto>> readAll() async => List.unmodifiable(_records);

  Future<void> insert(CashEntryDto dto) async {
    _records.insert(0, dto);
  }

  Future<void> update(CashEntryDto dto) async {
    final index = _records.indexWhere((item) => item.id == dto.id);
    if (index >= 0) {
      _records[index] = dto;
    }
  }

  Future<void> removeById(String id) async {
    _records.removeWhere((item) => item.id == id);
  }

  static final List<CashEntryDto> _defaultSeed = [
    const CashEntryDto(
      id: 'seed-1',
      title: 'Monthly Salary',
      amount: 25000000,
      type: 'income',
      category: 'Salary',
      occurredAtIso: '2026-12-01T09:00:00.000',
      note: 'Lương tháng 12 chuyển khoản',
      walletName: 'Vietcombank',
      latitude: 10.7769,
      longitude: 106.7009,
      locationName: 'Quận 1, TP.HCM',
      tags: ['lương', 'công ty'],
      source: 'bankNotification',
    ),
    const CashEntryDto(
      id: 'seed-2',
      title: 'Apartment Rent',
      amount: 7500000,
      type: 'expense',
      category: 'Housing',
      occurredAtIso: '2026-12-03T10:30:00.000',
      note: 'Tiền thuê nhà + phí quản lý',
      photoPaths: ['receipt_rent'],
      walletName: 'Techcombank',
      latitude: 10.7785,
      longitude: 106.7022,
      locationName: 'Phường Bến Nghé, Q.1',
      tags: ['nhà ở', 'cố định'],
      source: 'vietQr',
    ),
    const CashEntryDto(
      id: 'seed-3',
      title: 'Groceries',
      amount: 1250000,
      type: 'expense',
      category: 'Food',
      occurredAtIso: '2026-12-08T18:15:00.000',
      note: 'Đi siêu thị cuối tuần',
      photoPaths: ['receipt_grocery'],
      walletName: 'MoMo',
      latitude: 10.7982,
      longitude: 106.6601,
      locationName: 'WinMart Tân Bình',
      tags: ['siêu thị', 'đồ ăn'],
      source: 'gmail',
    ),
  ];
}
