import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_button_bar.dart';

class PermissionChecklistSnapshot {
  const PermissionChecklistSnapshot({
    required this.notificationAccess,
    required this.postNotification,
    required this.location,
    required this.camera,
  });

  final bool notificationAccess;
  final bool postNotification;
  final bool location;
  final bool camera;

  int get grantedCount =>
      (notificationAccess ? 1 : 0) +
      (postNotification ? 1 : 0) +
      (location ? 1 : 0) +
      (camera ? 1 : 0);

  bool get allGranted =>
      notificationAccess && postNotification && location && camera;
}

/// First-run / missing-permission checklist screen guiding users through deep
/// Android settings (Notification Listener) and runtime permissions.
class PermissionChecklistScreen extends StatefulWidget {
  const PermissionChecklistScreen({
    super.key,
    required this.onContinue,
    this.bridge,
    this.initialSnapshot,
    this.requiredForStartup = false,
  });

  final VoidCallback onContinue;
  final BankNotificationBridge? bridge;
  final PermissionChecklistSnapshot? initialSnapshot;
  final bool requiredForStartup;

  static Future<PermissionChecklistSnapshot> readCurrentStatus([
    BankNotificationBridge? bridge,
  ]) async {
    final b = bridge ?? BankNotificationBridge();
    final notifAccess = await b.isPermissionGranted();
    final postNotif = await b.isPostNotificationGranted();
    final camera = await b.isCameraPermissionGranted();
    var locGranted = false;
    try {
      final locPerm = await Geolocator.checkPermission();
      locGranted =
          locPerm == LocationPermission.always ||
          locPerm == LocationPermission.whileInUse;
    } catch (_) {
      locGranted = false;
    }
    return PermissionChecklistSnapshot(
      notificationAccess: notifAccess,
      postNotification: postNotif,
      location: locGranted,
      camera: camera,
    );
  }

  @override
  State<PermissionChecklistScreen> createState() =>
      _PermissionChecklistScreenState();
}

class _PermissionChecklistScreenState extends State<PermissionChecklistScreen>
    with WidgetsBindingObserver {
  late final BankNotificationBridge _bridge;
  late PermissionChecklistSnapshot _snapshot;
  bool _finishing = false;
  int _statusCheck = 0;
  bool _batteryIgnored = true;
  String _selectedBrand = 'coloros';

  static String _brandKeyFromManufacturer(String manufacturer) {
    final m = manufacturer.toLowerCase();
    if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
      return 'xiaomi';
    }
    if (m.contains('samsung')) return 'samsung';
    if (m.contains('vivo') || m.contains('iqoo')) return 'vivo';
    return 'coloros';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bridge = widget.bridge ?? BankNotificationBridge();
    _snapshot =
        widget.initialSnapshot ??
        const PermissionChecklistSnapshot(
          notificationAccess: false,
          postNotification: false,
          location: false,
          camera: false,
        );
    if (widget.initialSnapshot == null) {
      _refreshStatus();
    }
    _loadBatteryAndBrand();
  }

  Future<void> _loadBatteryAndBrand() async {
    final ignored = await _bridge.isIgnoringBatteryOptimizations();
    final brand = await _bridge.getDeviceBrand();
    if (!mounted) return;
    setState(() {
      _batteryIgnored = ignored;
      if (brand.isNotEmpty) {
        _selectedBrand = _brandKeyFromManufacturer(brand);
      }
    });
  }

  @override
  void didUpdateWidget(covariant PermissionChecklistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSnapshot != null &&
        widget.initialSnapshot != oldWidget.initialSnapshot) {
      _snapshot = widget.initialSnapshot!;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
      _loadBatteryAndBrand();
    }
  }

  Future<void> _refreshStatus({bool continueIfGranted = false}) async {
    final check = ++_statusCheck;
    final next = await PermissionChecklistScreen.readCurrentStatus(_bridge);
    if (!mounted || check != _statusCheck) return;
    setState(() => _snapshot = next);
    if (continueIfGranted && next.allGranted) widget.onContinue();
  }

  Future<void> _finishSetup() async {
    setState(() => _finishing = true);
    await _refreshStatus(continueIfGranted: true);
    if (!mounted) return;
    setState(() => _finishing = false);
  }

  Future<void> _requestLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      }
    } catch (_) {}
    await _refreshStatus();
  }

  Future<void> _requestPostNotification() async {
    final granted = await _bridge.requestPostNotificationPermission();
    await _refreshStatus();
    if (!granted && !_snapshot.postNotification) {
      await _bridge.openAppSettings();
    }
  }

  Future<void> _requestCamera() async {
    final granted = await _bridge.requestCameraPermission();
    await _refreshStatus();
    if (!granted && !_snapshot.camera) {
      await _bridge.openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final allGranted = _snapshot.allGranted;
    final incomeColor = AppColors.incomeFor(context);

    return Scaffold(
      backgroundColor: scheme.surface,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: SizedBox(
                width: double.infinity,
                child: widget.requiredForStartup
                    ? FilledButton(
                        onPressed: allGranted && !_finishing
                            ? _finishSetup
                            : null,
                        child: const AppButtonLabel('Vào CashFlow'),
                      )
                    : allGranted
                    ? FilledButton.icon(
                        onPressed: widget.onContinue,
                        icon: const Icon(LucideIcons.check, size: 18),
                        label: const AppButtonLabel('Hoàn thành'),
                      )
                    : OutlinedButton(
                        onPressed: widget.onContinue,
                        child: const AppButtonLabel('Đóng'),
                      ),
              ),
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.primaryContainer, scheme.surface],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(
                        color: allGranted
                            ? incomeColor.withValues(alpha: 0.35)
                            : AppColors.borderFor(context),
                      ),
                      boxShadow: AppShadows.subtle(true),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md + 2,
                                ),
                                border: Border.all(
                                  color: scheme.primary.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Image.asset(
                                'assets/branding/cashflow_logo.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            const AppGap.sm(),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Thiết lập quyền CashFlow',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    allGranted
                                        ? 'Đã sẵn sàng tự động ghi thu chi!'
                                        : widget.requiredForStartup
                                        ? 'Cấp đủ 4 quyền để vào màn hình chính'
                                        : 'Thiết lập tự động ghi thu chi và quét QR',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (allGranted ? incomeColor : scheme.primary)
                                        .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: Text(
                                '${_snapshot.grantedCount}/4',
                                style: textTheme.labelMedium?.copyWith(
                                  color: allGranted
                                      ? incomeColor
                                      : scheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const AppGap.sm(),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: _snapshot.grantedCount / 4,
                          ),
                          duration: AppDurations.normal,
                          curve: Curves.easeOutCubic,
                          builder: (context, val, _) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: val,
                                minHeight: 7,
                                backgroundColor: AppColors.softSurfaceFor(
                                  context,
                                ),
                                color: allGranted
                                    ? incomeColor
                                    : scheme.primary,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const AppGap.md(),
                  _PermissionItemCard(
                    icon: LucideIcons.bellRing,
                    title: 'Đọc thông báo ngân hàng',
                    subtitle: 'Phát hiện giao dịch từ thông báo Android. Đồng bộ hộp thư là tùy chọn riêng.',
                    granted: _snapshot.notificationAccess,
                    onTap: _bridge.openNotificationSettings,
                  ),
                  const AppGap.xs(),
                  _PermissionItemCard(
                    icon: LucideIcons.bell,
                    title: 'Hiển thị thông báo CashFlow',
                    subtitle:
                        'Báo ngay khi app phát hiện giao dịch thu/chi mới.',
                    granted: _snapshot.postNotification,
                    onTap: _requestPostNotification,
                  ),
                  const AppGap.xs(),
                  _PermissionItemCard(
                    icon: LucideIcons.mapPin,
                    title: 'Vị trí GPS',
                    subtitle:
                        'Gắn địa điểm chi tiêu và xem bản đồ theo thành phố.',
                    granted: _snapshot.location,
                    onTap: _requestLocation,
                  ),
                  const AppGap.xs(),
                  _PermissionItemCard(
                    icon: LucideIcons.qrCode,
                    title: 'Camera quét VietQR',
                    subtitle: 'Quét mã QR chuyển khoản nhanh và lưu giao dịch.',
                    granted: _snapshot.camera,
                    onTap: _requestCamera,
                  ),
                  const AppGap.xs(),
                  _BatteryGuideCard(
                    batteryIgnored: _batteryIgnored,
                    selectedBrand: _selectedBrand,
                    onSelectBrand: (b) => setState(() => _selectedBrand = b),
                    onRequestIgnoreBattery:
                        _bridge.requestIgnoreBatteryOptimizations,
                  ),
                  const AppGap.xs(),
                  Center(
                    child: Text(
                      widget.requiredForStartup
                          ? (allGranted
                                ? 'Đã cấp đủ quyền để tiếp tục'
                                : 'Còn ${4 - _snapshot.grantedCount} quyền cần cấp')
                          : (allGranted
                                ? 'Đã cấp đủ 4 quyền'
                                : 'Đã cấp ${_snapshot.grantedCount}/4 quyền · Chạm từng mục để bật'),
                      style: textTheme.labelSmall?.copyWith(
                        color: allGranted
                            ? incomeColor
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const AppGap.xs(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionItemCard extends StatelessWidget {
  const _PermissionItemCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final incomeColor = AppColors.incomeFor(context);

    return AnimatedContainer(
      duration: AppDurations.fast,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: granted ? incomeColor.withValues(alpha: 0.05) : scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: granted
              ? incomeColor.withValues(alpha: 0.32)
              : AppColors.borderFor(context),
        ),
        boxShadow: granted ? const [] : AppShadows.subtle(true),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: granted ? null : onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: AppDurations.fast,
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (granted ? incomeColor : scheme.primary).withValues(
                      alpha: 0.12,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    granted ? LucideIcons.circleCheck : icon,
                    size: 20,
                    color: granted ? incomeColor : scheme.primary,
                  ),
                ),
                const AppGap.sm(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const AppGap.xs(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: granted
                        ? incomeColor.withValues(alpha: 0.14)
                        : scheme.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    granted ? 'Đã cấp' : 'Bật ngay',
                    style: textTheme.labelSmall?.copyWith(
                      color: granted ? incomeColor : scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BatteryGuideCard extends StatelessWidget {
  const _BatteryGuideCard({
    required this.batteryIgnored,
    required this.selectedBrand,
    required this.onSelectBrand,
    required this.onRequestIgnoreBattery,
  });

  final bool batteryIgnored;
  final String selectedBrand;
  final ValueChanged<String> onSelectBrand;
  final VoidCallback onRequestIgnoreBattery;

  static const _brands = <(String key, String label, String steps)>[
    (
      'coloros',
      'OPPO / Realme',
      '1. Bấm "Tắt ngay" ở trên → Chọn Không tối ưu.\n'
          '2. Cài đặt → Ứng dụng → Quản lý ứng dụng → CashFlow → Mức sử dụng pin → Bật "Cho phép hoạt động nền" & "Tự khởi chạy".\n'
          '3. Ở màn hình đa nhiệm, vuốt xuống hoặc bấm ⋮ chọn "Khóa" app CashFlow.',
    ),
    (
      'xiaomi',
      'Xiaomi / Redmi',
      '1. Bấm "Tắt ngay" → Chọn Không hạn chế (No restrictions).\n'
          '2. Cài đặt → Ứng dụng → Quyền → Tự khởi chạy (Autostart) → Bật CashFlow.\n'
          '3. Trong Bảo mật → Tăng tốc độ → Khóa ứng dụng → Bật khóa CashFlow.',
    ),
    (
      'samsung',
      'Samsung',
      '1. Bấm "Tắt ngay" → Chọn Không hạn chế.\n'
          '2. Cài đặt → Chăm sóc pin & thiết bị → Pin → Giới hạn sử dụng nền → Thêm CashFlow vào "Ứng dụng không bao giờ ngủ".',
    ),
    (
      'vivo',
      'Vivo / iQOO',
      '1. Bấm "Tắt ngay" → Chọn Không tối ưu.\n'
          '2. iManager → Quản lý ứng dụng → Tự khởi chạy → Bật CashFlow và cho phép chạy nền mức tiêu thụ pin cao.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final activeColor = batteryIgnored
        ? AppColors.incomeFor(context)
        : AppColors.warningFor(context);
    final selected = _brands.firstWhere(
      (b) => b.$1 == selectedBrand,
      orElse: () => _brands.first,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  LucideIcons.batteryCharging,
                  size: 18,
                  color: activeColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chạy nền ổn định theo hãng máy',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      batteryIgnored
                          ? 'Đã tắt tối ưu pin · Khuyến nghị kiểm tra thêm mục dưới'
                          : 'Nên tắt tối ưu pin để đọc thông báo không bị kill ngầm',
                      style: textTheme.labelSmall?.copyWith(
                        color: activeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!batteryIgnored)
                FilledButton.tonal(
                  onPressed: onRequestIgnoreBattery,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Tắt ngay'),
                ),
            ],
          ),
          const AppGap.xs(),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: _brands.map((b) {
              final isSelected = b.$1 == selected.$1;
              return ChoiceChip(
                label: Text(b.$2),
                selected: isSelected,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSelectBrand(b.$1),
              );
            }).toList(),
          ),
          const AppGap.xs(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            decoration: BoxDecoration(
              color: AppColors.softSurfaceFor(context),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              selected.$3,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
