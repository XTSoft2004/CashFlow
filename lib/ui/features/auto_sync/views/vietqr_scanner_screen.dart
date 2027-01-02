import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';

/// Full-screen real-camera & gallery VietQR scanner with wallet chooser
/// and direct banking-app deep-link transfer + post-transfer save.
class VietQrScannerScreen extends StatefulWidget {
  const VietQrScannerScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
  });

  final AutoSyncViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<VietQrScannerScreen> createState() => _VietQrScannerScreenState();
}

class _VietQrScannerScreenState extends State<VietQrScannerScreen>
    with WidgetsBindingObserver {
  MobileScannerController? _scannerController;
  VietQrPayload? _detected;
  String? _scanFeedback;
  bool _torchOn = false;
  bool _handlingScan = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_isWidgetTest) {
      _scannerController = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
      widget.viewModel.startListeningNotifications();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isWidgetTest) {
      widget.viewModel.startListeningNotifications();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController?.dispose();
    super.dispose();
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_handlingScan || !mounted) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.trim().isEmpty) continue;
      final parsed = widget.viewModel.prepareQrPayment(raw);
      if (parsed == null) {
        setState(() {
          _scanFeedback = 'Mã QR không đúng chuẩn VietQR NAPAS 247';
        });
        continue;
      }
      _handlingScan = true;
      setState(() {
        _detected = parsed;
        _scanFeedback = null;
      });
      OcReaction.show(
        context,
        OcMotion.qrSuccess,
        message: 'Đã đọc mã QR',
      );
      _showWalletPickerAndTransfer(parsed);
      return;
    }
  }

  Future<void> _scanFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (picked == null || !mounted) return;

    final controller = _scannerController;
    if (controller == null) return;
    final capture = await controller.analyzeImage(
      picked.path,
      formats: const [BarcodeFormat.qrCode],
    );
    if (!mounted) return;
    if (capture == null || capture.barcodes.isEmpty) {
      setState(() {
        _scanFeedback = 'Không tìm thấy mã QR trong ảnh đã chọn.';
      });
      return;
    }
    _onBarcodeDetected(capture);
  }

  Future<void> _toggleTorch() async {
    final controller = _scannerController;
    if (controller == null) return;
    await controller.toggleTorch();
    if (!mounted) return;
    setState(() => _torchOn = !_torchOn);
  }

  void _resetScan() {
    setState(() {
      _detected = null;
      _scanFeedback = null;
      _handlingScan = false;
    });
  }

  Future<void> _showWalletPickerAndTransfer(VietQrPayload payload) async {
    final wallets =
        widget.categoryTagRepository?.currentWallets ??
        InMemoryCategoryTagRepository.defaultWallets;
    final bankWallets = wallets
        .where((w) => !w.name.toLowerCase().contains('tiền mặt'))
        .toList(growable: false);
    final walletAppIds = bankWallets
        .map((w) => SupportedBankApp.resolveForWallet(w.name)?.id)
        .whereType<String>()
        .toSet();
    final otherApps = SupportedBankApp.defaults
        .where((a) => !walletAppIds.contains(a.id))
        .toList(growable: false);

    final chosen = await showModalBottomSheet<({String walletName, SupportedBankApp app})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (walletCtx) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(walletCtx).height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CashFlowSheetHeader(
                title: 'Chọn ngân hàng chuyển tiền',
                subtitle:
                    'Người nhận: ${payload.bankShortName ?? "Ngân hàng"} · ${payload.accountNumber ?? ""}',
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  children: [
                    if (bankWallets.isNotEmpty) ...[
                      Text(
                        'Ví của bạn',
                        style: Theme.of(walletCtx).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(walletCtx)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final wallet in bankWallets) ...[
                        () {
                          final resolvedApp =
                              SupportedBankApp.resolveForWallet(wallet.name) ??
                              SupportedBankApp(
                                id: wallet.name.toLowerCase().replaceAll(
                                  ' ',
                                  '',
                                ),
                                name: wallet.name,
                                scheme: '',
                                androidPackage: '',
                              );
                          return _BankTransferOptionTile(
                            name: wallet.name,
                            subtitle: resolvedApp.supportsQrImageShare
                                ? 'Gửi ảnh QR thẳng vào ${resolvedApp.name} · tự điền'
                                : 'Mở ${resolvedApp.name} · lưu ảnh QR & copy STK',
                            badgeText: resolvedApp.supportsQrImageShare
                                ? 'Tự điền QR'
                                : null,
                            onTap: () => Navigator.of(
                              walletCtx,
                            ).pop((walletName: wallet.name, app: resolvedApp)),
                          );
                        }(),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                    if (otherApps.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Ngân hàng & ví khác',
                        style: Theme.of(walletCtx).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(walletCtx)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final app in otherApps) ...[
                        _BankTransferOptionTile(
                          name: app.name,
                          subtitle: app.supportsQrImageShare
                              ? 'Gửi ảnh QR thẳng vào ${app.name} · tự điền'
                              : 'Mở ${app.name} · lưu ảnh QR & copy STK',
                          badgeText: app.supportsQrImageShare
                              ? 'Tự điền QR'
                              : null,
                          onTap: () =>
                              Navigator.of(walletCtx)
                                  .pop((walletName: app.name, app: app)),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen == null || !mounted) {
      setState(() => _handlingScan = false);
      return;
    }

    final acct = payload.accountNumber?.trim();
    if (acct != null && acct.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: acct));
    }

    widget.viewModel.selectBankApp(chosen.app);
    await widget.viewModel.createPendingQrEntry(
      title: payload.description?.trim().isNotEmpty == true
          ? payload.description!.trim()
          : 'Chuyển khoản ${payload.bankShortName ?? "VietQR"}',
      amount: payload.amount ?? 0,
      walletName: chosen.walletName,
      note:
          'Chờ xác nhận · ${payload.bankShortName ?? "Bank"} ${payload.accountNumber ?? ""}'
              .trim(),
    );
    await widget.viewModel.checkNotificationPermission();
    if (!chosen.app.supportsQrImageShare) {
      await VietQrLauncher.saveQrToGallery(payload);
    }
    await VietQrLauncher.launch(payload, chosen.app);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: AppColors.heroSurface,
      appBar: CashFlowHeader(
        title: 'Quét mã VietQR',
        showBackButton: true,
        actions: [
          CashFlowHeaderAction(
            icon: LucideIcons.image,
            tooltip: 'Chọn ảnh QR',
            onPressed: _scanFromGallery,
          ),
          CashFlowHeaderAction(
            icon: _torchOn
                ? LucideIcons.flashlightOff
                : LucideIcons.flashlight,
            tooltip: _torchOn ? 'Tắt đèn pin' : 'Bật đèn pin',
            highlighted: _torchOn,
            onPressed: _toggleTorch,
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_scannerController != null)
              MobileScanner(
                controller: _scannerController!,
                onDetect: _onBarcodeDetected,
                errorBuilder: (context, error) => Center(
                  child: Padding(
                    padding: AppSpacing.pagePadding,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const OcMascot(OcPose.cameraDenied, size: 168),
                        const AppGap.sm(),
                        Text(
                          'Không mở được camera. Hãy cấp quyền Camera hoặc chọn ảnh QR từ thư viện.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.heroOnSurface),
                        ),
                        const AppGap.md(),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.ink,
                          ),
                          onPressed: _scanFromGallery,
                          icon: const Icon(LucideIcons.image),
                          label: const Text('Chọn ảnh QR từ thư viện'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              const ColoredBox(color: AppColors.heroSurface),
            if (_scannerController case final controller?)
              ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, camera, _) => _ScanOverlay(
                  feedback: _scanFeedback,
                  cameraReady: camera.error == null,
                ),
              )
            else
              _ScanOverlay(feedback: _scanFeedback, cameraReady: true),
            if (_detected != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: AppSpacing.pagePadding,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.xl),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_detected!.bankShortName ?? "Bank"} · ${_detected!.accountNumber ?? ""}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  Text(
                                    _detected!.description ??
                                        'VietQR NAPAS 247',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              (_detected!.amount ?? 0) > 0
                                  ? CurrencyFormatter.formatVnd(
                                      _detected!.amount!,
                                    )
                                  : 'Nhập tiền',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: AppColors.seed),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: _resetScan,
                            child: const Text('Quét lại'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _showWalletPickerAndTransfer(_detected!),
                              icon: const Icon(LucideIcons.wallet),
                              label: const Text('Chọn ví & Chuyển tiền'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BankTransferOptionTile extends StatelessWidget {
  const _BankTransferOptionTile({
    required this.name,
    required this.subtitle,
    required this.onTap,
    this.badgeText,
  });

  final String name;
  final String subtitle;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderFor(context)),
        ),
        child: Row(
          children: [
            WalletAvatar(walletName: name, size: 40),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (badgeText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.incomeFor(context).withValues(alpha: 0.12),
                  borderRadius: AppRadius.chip,
                ),
                child: Text(
                  badgeText!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.incomeFor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(LucideIcons.externalLink, size: 16, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// Aiming frame and hint. Without a camera only [feedback] is shown, at the
/// bottom, so it never covers the camera error and its gallery button.
class _ScanOverlay extends StatelessWidget {
  const _ScanOverlay({required this.feedback, required this.cameraReady});

  final String? feedback;
  final bool cameraReady;

  @override
  Widget build(BuildContext context) {
    final message =
        feedback ?? (cameraReady ? 'Đưa mã VietQR vào khung để quét' : null);
    return IgnorePointer(
      child: Align(
        alignment: cameraReady ? Alignment.center : Alignment.bottomCenter,
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (cameraReady) ...[
                const CustomPaint(
                  size: Size.square(240),
                  painter: _ScanCornersPainter(),
                ),
                const AppGap.md(),
              ],
              if (message != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: AppRadius.chip,
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four golden corner brackets marking where the code should sit.
class _ScanCornersPainter extends CustomPainter {
  const _ScanCornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 44.0;
    const radius = Radius.circular(AppRadius.xl);
    final paint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final corner = Path()
      ..moveTo(0, arm)
      ..lineTo(0, AppRadius.xl)
      ..arcToPoint(const Offset(AppRadius.xl, 0), radius: radius)
      ..lineTo(arm, 0);

    for (final (sx, sy) in const [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      canvas
        ..save()
        ..translate(sx < 0 ? size.width : 0, sy < 0 ? size.height : 0)
        ..scale(sx, sy)
        ..drawPath(corner, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ScanCornersPainter oldDelegate) => false;
}
