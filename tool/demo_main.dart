import 'dart:math';

import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/core/theme/app_theme.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/ui/features/shell/views/main_shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

/// Opens the app with three months of made-up data, skipping the permission
/// checklist. Never part of a normal build:
///
///   `flutter run -t tool/demo_main.dart`
///
/// It only fills an empty database, so it cannot mix with real transactions.
/// To start again, clear the app's data on the device.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.create();
  final existing = await dependencies.cashEntryRepository.fetchEntries();
  final isEmpty = existing.when(
    ok: (entries) => entries.isEmpty,
    err: (_) => false,
  );
  if (isEmpty) await _seed(dependencies, DateTime.now());
  runApp(
    MaterialApp(
      title: 'CashFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) => CategoryStyleScope(
        repository: dependencies.categoryTagRepository,
        child: child ?? const SizedBox.shrink(),
      ),
      home: MainShellScreen(dependencies: dependencies),
    ),
  );
}

const _cash = 'Tiền mặt';
const _vcb = 'Vietcombank';
const _tcb = 'Techcombank';
const _momo = 'MoMo';
const _health = 'Sức khỏe';
const _fun = 'Giải trí';

typedef _Place = ({String name, double lat, double lng});
typedef _Spend = ({
  String title,
  int min,
  int max,
  String category,
  String wallet,
  int hour,
  List<String> tags,
  _Place? place,
});

// Offsets from the demo's centre, see [_demoCentre].
const _market = (name: 'Chợ trung tâm', lat: 0.0045, lng: -0.0030);
const _restaurant = (name: 'Phố ẩm thực', lat: -0.0080, lng: 0.0075);
const _cafe = (name: 'Quán cà phê góc phố', lat: 0.0020, lng: 0.0060);
const _mall = (name: 'Trung tâm thương mại', lat: -0.0060, lng: -0.0095);

const List<_Spend> _daily = [
  (title: 'Phở bò sáng', min: 45, max: 65, category: 'Food', wallet: _cash, hour: 7, tags: [], place: null),
  (title: 'Cơm trưa văn phòng', min: 40, max: 70, category: 'Food', wallet: _momo, hour: 12, tags: ['ăn trưa'], place: _market),
  (title: 'Cà phê với đồng nghiệp', min: 35, max: 75, category: 'Food', wallet: _momo, hour: 15, tags: ['công việc'], place: _cafe),
  (title: 'Trà sữa', min: 40, max: 65, category: 'Food', wallet: _momo, hour: 16, tags: [], place: null),
  (title: 'Ăn tối gia đình', min: 120, max: 320, category: 'Food', wallet: _tcb, hour: 19, tags: [], place: _restaurant),
  (title: 'Grab đi làm', min: 28, max: 72, category: 'Transport', wallet: _momo, hour: 8, tags: ['công việc'], place: null),
  (title: 'Gửi xe', min: 5, max: 10, category: 'Transport', wallet: _cash, hour: 18, tags: [], place: null),
];

const List<_Spend> _occasional = [
  (title: 'Siêu thị cuối tuần', min: 350, max: 780, category: 'Food', wallet: _tcb, hour: 10, tags: ['siêu thị'], place: _mall),
  (title: 'Đổ xăng', min: 70, max: 110, category: 'Transport', wallet: _cash, hour: 17, tags: [], place: null),
  (title: 'Xem phim', min: 110, max: 260, category: _fun, wallet: _momo, hour: 20, tags: ['giải trí'], place: _mall),
  (title: 'Mua quần áo', min: 250, max: 650, category: 'Shopping', wallet: _tcb, hour: 14, tags: [], place: _market),
  (title: 'Thuốc và vitamin', min: 80, max: 240, category: _health, wallet: _cash, hour: 11, tags: ['sức khỏe'], place: null),
  (title: 'Đồ gia dụng', min: 90, max: 420, category: 'Shopping', wallet: _momo, hour: 21, tags: [], place: null),
];

Future<void> _seed(AppDependencies dependencies, DateTime now) async {
  await _seedSetup(dependencies, now);

  // Fixed seed: the same demo every time on a given day.
  final random = Random(7);
  final firstDay = DateTime(now.year, now.month - 3);
  final entries = <CashEntry>[
    _entry('open-cash', 'Số dư đầu kỳ', 4000, 'Salary', _cash, firstDay, income: true),
    _entry('open-momo', 'Số dư đầu kỳ', 6500, 'Salary', _momo, firstDay, income: true),
    _entry('open-tcb', 'Số dư đầu kỳ', 18000, 'Salary', _tcb, firstDay, income: true),
  ];

  for (var back = 3; back >= 0; back--) {
    DateTime at(int day, int hour) =>
        DateTime(now.year, now.month - back, day, hour, 15);
    entries.addAll([
      _entry('rent-$back', 'Tiền nhà', 4500, 'Housing', _vcb, at(1, 9),
          tags: ['cố định'], note: 'Chuyển khoản cho chủ nhà'),
      _entry('salary-$back', 'Lương tháng', 22000, 'Salary', _vcb, at(5, 10),
          income: true, source: CashEntrySource.bankNotification),
      _entry('power-$back', 'Tiền điện', 480 + random.nextInt(220), 'Housing',
          _vcb, at(8, 20), tags: ['cố định'], source: CashEntrySource.gmail),
      _entry('net-$back', 'Internet', 220, 'Housing', _vcb, at(10, 9),
          tags: ['cố định']),
      _entry('gym-$back', 'Thẻ tập gym', 450, _health, _tcb, at(12, 18),
          tags: ['sức khỏe'], place: _cafe),
      _entry('side-$back', 'Làm thêm cuối tuần', 1800 + random.nextInt(1500),
          'Salary', _tcb, at(20, 16), income: true),
    ]);
  }
  entries.add(
    _entry('laptop', 'Sửa laptop', 5200, 'Shopping', _tcb,
        DateTime(now.year, now.month - 2, 17, 14),
        place: _market, note: 'Thay pin và bàn phím'),
  );

  final days = DateTime(now.year, now.month, now.day).difference(firstDay).inDays;
  for (var i = 0; i <= days; i++) {
    final day = DateTime(firstDay.year, firstDay.month, firstDay.day + i);
    final picks = [
      ...([..._daily]..shuffle(random)).take(1 + random.nextInt(3)),
      if (day.weekday >= DateTime.saturday || random.nextInt(6) == 0)
        _occasional[random.nextInt(_occasional.length)],
    ];
    for (final (n, s) in picks.indexed) {
      entries.add(
        _entry(
          'day-$i-$n',
          s.title,
          s.min + random.nextInt(s.max - s.min + 1),
          s.category,
          s.wallet,
          day.add(Duration(hours: s.hour, minutes: random.nextInt(60))),
          tags: s.tags,
          place: s.place,
        ),
      );
    }
  }

  final centre = await _demoCentre();
  for (final entry in entries) {
    if (entry.occurredAt.isAfter(now)) continue;
    await dependencies.cashEntryRepository.addEntry(
      entry.hasLocation
          ? entry.copyWith(
              latitude: centre.lat + entry.latitude!,
              longitude: centre.lng + entry.longitude!,
            )
          : entry,
    );
  }
}

/// Where the device is when location is already allowed, so the map opens on
/// the demo points; otherwise the app's own default centre.
Future<({double lat, double lng})> _demoCentre() async {
  try {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      final position =
          await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              timeLimit: Duration(seconds: 5),
            ),
          );
      return (lat: position.latitude, lng: position.longitude);
    }
  } on Exception {
    // No fix available: use the default centre below.
  }
  return (lat: 10.7769, lng: 106.7009);
}

Future<void> _seedSetup(AppDependencies dependencies, DateTime now) async {
  final catalog = dependencies.categoryTagRepository;
  for (final (name, color) in [
    (_vcb, 0xFF059669),
    (_tcb, 0xFFDC2626),
    (_momo, 0xFFDB2777),
  ]) {
    await catalog.addWallet(
      WalletItem(id: 'demo-$name', name: name, iconKey: 'wallet', colorValue: color),
    );
  }
  for (final (name, icon, color) in [
    (_health, 'heart', 0xFFDB2777),
    (_fun, 'gamepad2', 0xFF7C3AED),
  ]) {
    await catalog.addCategory(
      CategoryItem(id: 'demo-$name', key: name, name: name, iconKey: icon, colorValue: color),
    );
  }

  for (final budget in const [
    BudgetLimit(id: 'budget-monthly', limitAmount: 18000000),
    BudgetLimit(id: 'budget-Food', category: 'Food', limitAmount: 6000000),
    BudgetLimit(id: 'budget-Transport', category: 'Transport', limitAmount: 1200000),
    BudgetLimit(id: 'budget-Shopping', category: 'Shopping', limitAmount: 2000000),
  ]) {
    await dependencies.budgetRepository.saveBudget(budget);
  }

  await dependencies.templateService.load();
  for (final (title, amount, income, category, day) in [
    ('Internet', 220, false, 'Housing', 10),
    ('Tiền nhà', 4500, false, 'Housing', 1),
    ('Lương tháng', 22000, true, 'Salary', 5),
  ]) {
    final thisMonth = DateTime(now.year, now.month, day, 9);
    await dependencies.templateService.saveTemplate(
      TransactionTemplate(
        id: 'demo-$title',
        title: title,
        amount: amount * 1000,
        type: income ? CashEntryType.income : CashEntryType.expense,
        category: category,
        walletName: _vcb,
        isRecurring: true,
        dayOfMonth: day,
        hour: 9,
        minute: 0,
        nextRunAt: thisMonth.isAfter(now)
            ? thisMonth
            : DateTime(now.year, now.month + 1, day, 9),
      ),
    );
  }
}

/// [thousands] is the amount in thousands of đồng.
CashEntry _entry(
  String id,
  String title,
  int thousands,
  String category,
  String wallet,
  DateTime at, {
  bool income = false,
  List<String> tags = const [],
  String? note,
  _Place? place,
  CashEntrySource source = CashEntrySource.manual,
}) {
  return CashEntry(
    id: 'demo-$id',
    title: title,
    amount: thousands * 1000,
    type: income ? CashEntryType.income : CashEntryType.expense,
    category: category,
    walletName: wallet,
    occurredAt: at,
    tags: tags,
    note: note,
    latitude: place?.lat,
    longitude: place?.lng,
    locationName: place?.name,
    source: source,
  );
}
