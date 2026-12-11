import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/views/vietqr_scanner_screen.dart';

class AutoSyncScreen extends StatefulWidget {
  const AutoSyncScreen({super.key, required this.viewModel});

  final AutoSyncViewModel viewModel;

  @override
  State<AutoSyncScreen> createState() => _AutoSyncScreenState();
}

class _AutoSyncScreenState extends State<AutoSyncScreen> {
  static const _sampleVietQr =
      '00020101021238570010A00000072701270006970436011301234567890120208QRIBFTTA53037045405750005802VN62190815Thanh toan cafe6304ABCD';

  late final TextEditingController _qrController;
  late final TextEditingController _notifyController;
  String _selectedBankPkg = 'com.VCB';

  @override
  void initState() {
    super.initState();
    _qrController = TextEditingController(text: _sampleVietQr);
    _notifyController = TextEditingController(
      text: 'TK 0123xxx -65,000 VND luc 12:30. ND: Pho Thin',
    );
    Future.microtask(() async {
      await widget.viewModel.refreshWidgetSnapshot();
      await widget.viewModel.startListeningNotifications();
    });
  }

  @override
  void dispose() {
    _qrController.dispose();
    _notifyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CashFlowHeader(
        title: 'Tự động & QR',
        subtitle: 'VietQR & thông báo ngân hàng',
        showBackButton: true,
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            children: [
              if (state.statusMessage != null) ...[
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline),
                      const AppGap.xs(),
                      Expanded(child: Text(state.statusMessage!)),
                    ],
                  ),
                ),
                const AppGap.sm(),
              ],
              const SectionHeader(title: '1. Quét VietQR & Mở App Ngân hàng'),
              const AppGap.xs(),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chọn app ngân hàng mở khi quét QR:',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const AppGap.xs(),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: SupportedBankApp.defaults.map((app) {
                        return ChoiceChip(
                          label: Text(app.name),
                          selected: state.selectedBankApp.id == app.id,
                          onSelected: (_) => widget.viewModel.selectBankApp(app),
                        );
                      }).toList(),
                    ),
                    const AppGap.sm(),
                    TextField(
                      controller: _qrController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Chuỗi VietQR (EMVCo / NAPAS 247)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const AppGap.sm(),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            final parsed = widget.viewModel.prepareQrPayment(
                              _qrController.text,
                            );
                            if (parsed != null) {
                              _showPostTransferSaveSheet(context, parsed);
                            }
                          },
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('Quét QR & Chuyển'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VietQrScannerScreen(
                                viewModel: widget.viewModel,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Camera QR'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const AppGap.md(),
              const SectionHeader(title: '2. Bắt Thông báo Ngân hàng (Android)'),
              const AppGap.xs(),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('NotificationListenerService (Local)'),
                      subtitle: const Text(
                        'VCB, TCB, MB, ACB, BIDV, VietinBank, TPBank, VPBank, MoMo, ZaloPay',
                      ),
                      value: state.notificationListenerEnabled,
                      onChanged: widget.viewModel.toggleNotificationListener,
                    ),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppBadge(
                          label: state.notificationPermissionGranted
                              ? 'Đã cấp quyền đọc thông báo'
                              : 'Chưa cấp quyền đọc thông báo',
                          color: state.notificationPermissionGranted
                              ? AppColors.incomeFor(context)
                              : AppColors.warningFor(context),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await widget.viewModel
                                .openNotificationPermissionSettings();
                          },
                          icon: const Icon(
                            Icons.settings_applications_outlined,
                            size: 16,
                          ),
                          label: Text(
                            state.notificationPermissionGranted
                                ? 'Kiểm tra quyền'
                                : 'Cấp quyền ngay',
                          ),
                        ),
                        IconButton(
                          tooltip: 'Làm mới trạng thái quyền',
                          onPressed:
                              widget.viewModel.checkNotificationPermission,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                        ),
                      ],
                    ),
                    const AppGap.xs(),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedBankPkg,
                      decoration: const InputDecoration(
                        labelText: 'Nguồn thông báo thử nghiệm',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'com.VCB', child: Text('Vietcombank')),
                        DropdownMenuItem(value: 'vn.com.techcombank.mb.android', child: Text('Techcombank')),
                        DropdownMenuItem(value: 'com.mbmobile', child: Text('MB Bank')),
                        DropdownMenuItem(value: 'com.mservice.momotransfer', child: Text('MoMo')),
                        DropdownMenuItem(value: 'com.vnpay.bidv', child: Text('BIDV')),
                        DropdownMenuItem(value: 'com.revolut.revolut', child: Text('Revolut (Global)')),
                        DropdownMenuItem(value: 'uk.co.hsbc.hsbcukmobilebanking', child: Text('HSBC (UK)')),
                        DropdownMenuItem(value: 'com.chase.sig.android', child: Text('Chase (US)')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedBankPkg = v);
                      },
                    ),
                    const AppGap.xs(),
                    TextField(
                      controller: _notifyController,
                      decoration: const InputDecoration(
                        labelText: 'Nội dung thông báo biến động số dư',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const AppGap.xs(),
                    OutlinedButton.icon(
                      onPressed: () => widget.viewModel.simulateBankNotification(
                        packageOrSource: _selectedBankPkg,
                        title: 'Biến động số dư',
                        body: _notifyController.text,
                      ),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Tách số tiền & Lưu tự động'),
                    ),
                    const Divider(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ngân hàng nước ngoài / App chưa nhận diện',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showLinkPackageDialog(context),
                          icon: const Icon(Icons.add_link_rounded, size: 18),
                          label: const Text('Gán Package'),
                        ),
                      ],
                    ),
                    if (state.customPackages.isNotEmpty) ...[
                      const AppGap.xs(),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: state.customPackages.entries.map((e) {
                          return InputChip(
                            label: Text('${e.value} (${e.key})'),
                            onDeleted: () async {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'Gỡ liên kết ngân hàng?',
                                message:
                                    'Ngừng tự động đọc thông báo từ ${e.value} (${e.key})?',
                                confirmLabel: 'Gỡ liên kết',
                              );
                              if (ok) {
                                widget.viewModel.unlinkCustomPackage(e.key);
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    if (state.unmatchedNotifications.isNotEmpty) ...[
                      const AppGap.xs(),
                      ...state.unmatchedNotifications.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.packageName}: ${item.title} ${item.body}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              const AppGap.xs(),
                              TextButton(
                                onPressed: () => _showLinkPackageDialog(
                                  context,
                                  initialPackage: item.packageName,
                                  initialWallet: item.title,
                                ),
                                child: const Text('Gán ví'),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const AppGap.lg(),
              const SectionHeader(title: '3. Home Screen Widgets (Live Data)'),
              const AppGap.xs(),
              _HomeWidgetPreviewCard(snapshot: state.widgetSnapshot),
              const AppGap.lg(),
              const SectionHeader(title: '4. Đồng bộ Gmail (Giai đoạn 2 — Làm sau)'),
              const AppGap.xs(),
              const AppCard(
                child: Row(
                  children: [
                    Icon(Icons.schedule_outlined),
                    AppGap.xs(),
                    Expanded(
                      child: Text(
                        'Phần đọc email Gmail (OAuth hoặc Auto-Forwarding với pay-personal) được tách sang Giai đoạn 2 theo spec-kit để ưu tiên hoàn thiện tính năng cốt lõi trên máy trước.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLinkPackageDialog(
    BuildContext context, {
    String initialPackage = '',
    String initialWallet = '',
  }) {
    final pkgCtrl = TextEditingController(text: initialPackage);
    final walletCtrl = TextEditingController(text: initialWallet);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Liên kết App ngân hàng nước ngoài'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pkgCtrl,
              decoration: const InputDecoration(
                labelText: 'Android Package ID (vd: com.hsbc.mobile)',
                border: OutlineInputBorder(),
              ),
            ),
            const AppGap.xs(),
            TextField(
              controller: walletCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên ví / Ngân hàng (vd: HSBC)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              widget.viewModel.linkCustomPackage(
                pkgCtrl.text,
                walletCtrl.text,
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Lưu liên kết'),
          ),
        ],
      ),
    );
  }

  void _showPostTransferSaveSheet(BuildContext context, VietQrPayload payload) {
    final amountController = TextEditingController(
      text: CurrencyFormatter.formatThousands(
        (payload.amount ?? 0) > 0 ? payload.amount! : 50000,
      ),
    );
    final titleController = TextEditingController(
      text: payload.description ?? 'Chuyển khoản VietQR',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.md,
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Xác nhận sau khi chuyển khoản',
              style: Theme.of(sheetCtx).textTheme.titleMedium,
            ),
            const AppGap.xs(),
            Text(
              'Deep Link: ${payload.buildUniversalDeepLink(appId: widget.viewModel.state.selectedBankApp.id)}',
              style: Theme.of(sheetCtx).textTheme.bodySmall,
            ),
            const AppGap.sm(),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Nội dung giao dịch',
                border: OutlineInputBorder(),
              ),
            ),
            const AppGap.xs(),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              inputFormatters: const [VndThousandsInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Số tiền đã chuyển (VNĐ)',
                border: OutlineInputBorder(),
              ),
            ),
            const AppGap.md(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final amt =
                      CurrencyFormatter.parseVnd(amountController.text) ?? 0;
                  if (amt > 0) {
                    widget.viewModel.confirmPendingQrTransaction(
                      title: titleController.text.trim().isEmpty
                          ? 'Chuyển khoản VietQR'
                          : titleController.text.trim(),
                      amount: amt,
                      category: 'Food',
                    );
                  }
                  Navigator.of(sheetCtx).pop();
                },
                icon: const Icon(Icons.save_alt),
                label: const Text('Lưu giao dịch này vào CashFlow'),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _HomeWidgetPreviewCard extends StatelessWidget {
  const _HomeWidgetPreviewCard({required this.snapshot});

  final HomeWidgetSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.heroSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Widget 2×2 · Hôm nay',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.heroMuted,
                      ),
                    ),
                    const AppGap.xxs(),
                    Text(
                      CurrencyFormatter.formatVnd(-snapshot.todayExpense),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.heroBarAlert,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${snapshot.todayCount} giao dịch',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.heroMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const AppGap.xs(),
            Expanded(
              child: Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.seed,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.qr_code_scanner, color: Colors.white),
                    AppGap.xs(),
                    Text(
                      'Widget Quét QR',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Chạm mở nhanh',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const AppGap.xs(),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  Text(
                    'Widget 4×2 · Tổng hợp tháng',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const AppBadge(label: 'Android Glance / iOS WidgetKit'),
                ],
              ),
              const AppGap.sm(),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hôm nay (${snapshot.todayCount} giao dịch)',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        CurrencyFormatter.formatVnd(-snapshot.todayExpense),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.expense,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Tháng này: ${CurrencyFormatter.formatVnd(-snapshot.monthExpense)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (snapshot.monthlyBudgetRemaining != null)
                        Text(
                          'Hạn mức còn: ${CurrencyFormatter.formatVnd(snapshot.monthlyBudgetRemaining!)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {},
                    icon: const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text('Quét QR'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
