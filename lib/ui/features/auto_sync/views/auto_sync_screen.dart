import 'package:flutter/foundation.dart';
import 'package:cash_flow/ui/features/onboarding/views/permission_checklist_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/widgets/import_review_sheet.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/views/vietqr_scanner_screen.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/features/auto_sync/views/widgets/wallet_sync_date_range_picker.dart';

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
                      const Icon(LucideIcons.info),
                      const AppGap.xs(),
                      Expanded(child: Text(state.statusMessage!)),
                    ],
                  ),
                ),
                const AppGap.sm(),
              ],
              AppCard(
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: false,
                  builder: (_) =>
                      ImportReviewSheet(viewModel: widget.viewModel),
                ),
                child: const Row(
                  children: [
                    OcMascot(OcPose.autoSync, size: 88),
                    AppGap.sm(),
                    Expanded(
                      child: _TitledText(
                        title: 'Duyệt giao dịch tự động',
                        subtitle:
                            'Xem khoản Ốc nhặt được từ thông báo và email.',
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, size: 18),
                  ],
                ),
              ),
              const AppGap.lg(),
              const SectionHeader(title: 'Quét VietQR & mở app ngân hàng'),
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
                          onSelected: (_) =>
                              widget.viewModel.selectBankApp(app),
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
                          icon: const Icon(LucideIcons.scanQrCode),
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
                          icon: const Icon(LucideIcons.camera),
                          label: const Text('Camera QR'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const AppGap.md(),
              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                const SectionHeader(
                  title: 'Bắt thông báo ngân hàng',
                ),
                const AppGap.xs(),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: _TitledText(
                              title: 'Đọc thông báo ngân hàng',
                              subtitle:
                                  'Phát hiện biến động trên thiết bị từ các ứng dụng ngân hàng đã liên kết.',
                            ),
                          ),
                          const AppGap.xs(),
                          AppSwitch(
                            value: state.notificationListenerEnabled,
                            onChanged:
                                widget.viewModel.toggleNotificationListener,
                          ),
                        ],
                      ),
                      const AppGap.sm(),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppBadge(
                            label: !state.notificationPermissionGranted
                                ? 'Chưa cấp quyền đọc'
                                : !state.notificationListenerEnabled
                                ? 'Đã tắt'
                                : state.notificationListenerConnected
                                ? 'Đang nhận thông báo'
                                : 'Đã cấp quyền · đang chờ Android kết nối',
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
                              LucideIcons.settings,
                              size: 16,
                            ),
                            label: Text(
                              state.notificationPermissionGranted
                                  ? 'Mở cài đặt quyền'
                                  : 'Cấp quyền ngay',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Làm mới trạng thái quyền',
                            onPressed:
                                widget.viewModel.checkNotificationPermission,
                            icon: const Icon(LucideIcons.refreshCw, size: 18),
                          ),
                        ],
                      ),
                      const AppGap.xs(),
                      if (!state.postNotificationsGranted)
                        TextButton.icon(
                          onPressed:
                              widget.viewModel.requestNotificationDelivery,
                          icon: const Icon(LucideIcons.bellRing),
                          label: const Text(
                            'Cho phép CashFlow báo giao dịch mới',
                          ),
                        ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (pageContext) => PermissionChecklistScreen(
                              onContinue: () => Navigator.of(pageContext).pop(),
                            ),
                          ),
                        ),
                        child: const Text('Kiểm tra quyền CashFlow'),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedBankPkg,
                        decoration: const InputDecoration(
                          labelText: 'Nguồn thông báo thử nghiệm',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'com.VCB',
                            child: Text('Vietcombank'),
                          ),
                          DropdownMenuItem(
                            value: 'vn.com.techcombank.bb.app',
                            child: Text('Techcombank'),
                          ),
                          DropdownMenuItem(
                            value: 'com.mbmobile',
                            child: Text('MB Bank'),
                          ),
                          DropdownMenuItem(
                            value: 'com.mservice.momotransfer',
                            child: Text('MoMo'),
                          ),
                          DropdownMenuItem(
                            value: 'com.vnpay.bidv',
                            child: Text('BIDV'),
                          ),
                          DropdownMenuItem(
                            value: 'com.revolut.revolut',
                            child: Text('Revolut (Global)'),
                          ),
                          DropdownMenuItem(
                            value: 'uk.co.hsbc.hsbcukmobilebanking',
                            child: Text('HSBC (UK)'),
                          ),
                          DropdownMenuItem(
                            value: 'com.chase.sig.android',
                            child: Text('Chase (US)'),
                          ),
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
                        onPressed: _showDetectionPreview,
                        icon: const Icon(LucideIcons.bellRing),
                        label: const Text('Thử nhận diện'),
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
                            icon: const Icon(LucideIcons.link, size: 18),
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
                                  await widget.viewModel.unlinkCustomPackage(
                                    e.key,
                                  );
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
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.packageName}: ${item.title} ${item.body}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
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
              ] else ...[
                const AppCard(
                  child: Row(
                    children: [
                      Icon(LucideIcons.mail, size: 20),
                      AppGap.sm(),
                      Expanded(
                        child: _TitledText(
                          title: 'Nhận giao dịch từ email',
                          subtitle:
                              'Đọc thông báo từ app ngân hàng chỉ có trên Android.',
                        ),
                      ),
                    ],
                  ),
                ),
                const AppGap.md(),
              ],
              const SectionHeader(title: 'Tiện ích màn hình chính'),
              const AppGap.xs(),
              _HomeWidgetPreviewCard(snapshot: state.widgetSnapshot),
              const AppGap.lg(),
              const SectionHeader(
                title: 'Đồng bộ Gmail',
              ),
              const AppGap.xs(),
              _GmailSyncCard(state: state, viewModel: widget.viewModel),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showDetectionPreview() async {
    await widget.viewModel.simulateBankNotification(
      packageOrSource: _selectedBankPkg,
      title: 'Biến động số dư',
      body: _notifyController.text,
      autoSave: false,
    );
    if (!mounted) return;

    final preview = widget.viewModel.state.lastParsedPreview;
    var summary = 'Không nhận diện được giao dịch từ mẫu này.';
    if (preview != null) {
      final direction = preview.type == CashEntryType.income ? 'Thu' : 'Chi';
      final amount = preview.currencyCode == 'VND'
          ? CurrencyFormatter.formatVnd(preview.amount)
          : '≈ ${CurrencyFormatter.formatThousands(preview.amount, separator: '.')} ${preview.currencyCode}';
      summary = '$direction $amount';
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: 'Kết quả nhận diện',
        subtitle: preview?.bankName,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(summary, style: Theme.of(dialogContext).textTheme.titleMedium),
            if (preview?.note case final note? when note.trim().isNotEmpty) ...[
              const AppGap.xs(),
              Text(note),
            ],
            const AppGap.sm(),
            const Text('Chế độ thử chỉ xem trước kết quả.'),
          ],
        ),
        actions: [
          AppDialogAction(
            label: 'Đóng',
            onPressed: () => Navigator.of(dialogContext).pop(),
            isPrimary: true,
          ),
        ],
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
      builder: (ctx) => AppDialog(
        title: 'Liên kết ngân hàng',
        icon: LucideIcons.link,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pkgCtrl,
              decoration: const InputDecoration(
                labelText: 'Android Package ID (vd: com.hsbc.mobile)',
              ),
            ),
            const AppGap.xs(),
            TextField(
              controller: walletCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên ví / Ngân hàng (vd: HSBC)',
              ),
            ),
          ],
        ),
        actions: [
          AppDialogAction(
            label: 'Hủy',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppDialogAction(
            label: 'Lưu liên kết',
            isPrimary: true,
            onPressed: () {
              widget.viewModel.linkCustomPackage(pkgCtrl.text, walletCtrl.text);
              Navigator.of(ctx).pop();
            },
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
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.heroMuted),
                    ),
                    const AppGap.xxs(),
                    Text(
                      CurrencyFormatter.formatVnd(-snapshot.todayExpense),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.expenseDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${snapshot.todayCount} giao dịch',
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.heroMuted),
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
                    Icon(LucideIcons.scanQrCode, color: Colors.white),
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
                  const AppBadge(label: 'Android'),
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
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
                    icon: const Icon(LucideIcons.scanQrCode, size: 18),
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

enum _GmailMethod { imap, oauth, notification }

class _GmailSyncCard extends StatefulWidget {
  const _GmailSyncCard({required this.state, required this.viewModel});

  final AutoSyncState state;
  final AutoSyncViewModel viewModel;

  @override
  State<_GmailSyncCard> createState() => _GmailSyncCardState();
}

class _GmailSyncCardState extends State<_GmailSyncCard> {
  final _emailCtrl = TextEditingController();
  final _appPassCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _showGuide = false;
  _GmailMethod _method = _GmailMethod.oauth;
  late String _selectedWallet;

  List<String> get _walletNames {
    final repoWallets =
        widget.viewModel.categoryTagRepository?.currentWallets
            .map((w) => w.name)
            .toList() ??
        const <String>[];
    if (repoWallets.isNotEmpty) return repoWallets;
    return const ['Timo', 'MoMo', 'Vietcombank', 'MB Bank', 'ZaloPay'];
  }

  @override
  void initState() {
    super.initState();
    _selectedWallet = _walletNames.first;
    _syncFieldsFromSelectedWallet();
  }

  void _syncFieldsFromSelectedWallet() {
    final cfg = widget.state.walletEmailConfigs[_selectedWallet];
    _emailCtrl.text = cfg?.email ?? '';
    _appPassCtrl.clear();
    if (cfg?.method == 'imap') {
      _method = _GmailMethod.imap;
    } else {
      _method = _GmailMethod.oauth;
    }
  }

  @override
  void didUpdateWidget(covariant _GmailSyncCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_walletNames.contains(_selectedWallet) && _walletNames.isNotEmpty) {
      _selectedWallet = _walletNames.first;
      _syncFieldsFromSelectedWallet();
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _appPassCtrl.dispose();
    super.dispose();
  }

  String _formatSyncTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final state = widget.state;
    final walletCfg = state.walletEmailConfigs[_selectedWallet];
    final connectedCount = state.walletEmailConfigs.values
        .where((c) => c.enabled && c.isConfigured)
        .length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mail, size: 20, color: scheme.primary),
              const AppGap.xs(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đọc thư Google theo từng ví',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      connectedCount > 0
                          ? '$connectedCount ví đã gắn Gmail riêng'
                          : 'Gắn Gmail riêng cho Timo, MoMo, VCB...',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (connectedCount > 0)
                TextButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.syncGmailNow(),
                  icon: const Icon(LucideIcons.refreshCw, size: 14),
                  label: const Text('Quét tất cả'),
                )
              else
                AppBadge(
                  label: state.notificationPermissionGranted
                      ? 'Noti bật'
                      : 'Chưa gắn',
                  color: state.notificationPermissionGranted
                      ? AppColors.incomeFor(context)
                      : scheme.onSurfaceVariant,
                ),
            ],
          ),
          const AppGap.sm(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final name in _walletNames) ...[
                  Builder(
                    builder: (ctx) {
                      final isSelected = name == _selectedWallet;
                      final hasEmail =
                          state.walletEmailConfigs[name]?.isConfigured ?? false;
                      return ChoiceChip(
                        selected: isSelected,
                        avatar: WalletAvatar(walletName: name, size: 18),
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(name),
                            if (hasEmail) ...[
                              const SizedBox(width: 4),
                              Icon(
                                LucideIcons.check,
                                size: 13,
                                color: AppColors.incomeFor(ctx),
                              ),
                            ],
                          ],
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedWallet = name;
                            _syncFieldsFromSelectedWallet();
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const AppGap.sm(),
          SegmentedButton<_GmailMethod>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(
                value: _GmailMethod.oauth,
                label: Text('OAuth'),
                icon: Icon(LucideIcons.shieldCheck, size: 14),
              ),
              const ButtonSegment(
                value: _GmailMethod.imap,
                label: Text('IMAP'),
                icon: Icon(LucideIcons.keyRound, size: 14),
              ),
              if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                const ButtonSegment(
                  value: _GmailMethod.notification,
                  label: Text('Thông báo'),
                  icon: Icon(LucideIcons.bellRing, size: 14),
                ),
            ],
            selected: {_method},
            onSelectionChanged: (s) => setState(() => _method = s.first),
          ),
          if (state.gmailStatusMessage != null) ...[
            const AppGap.sm(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                state.gmailStatusMessage!,
                style: textTheme.bodySmall,
              ),
            ),
          ],
          if (_method != _GmailMethod.notification) ...[
            const AppGap.sm(),
            WalletSyncDateRangePicker(
              walletName: _selectedWallet,
              selectedRange: state.dateRangeForWallet(_selectedWallet),
              isBusy: state.isSyncingGmail,
              onChanged: (range) => widget.viewModel.setWalletSyncDateRange(
                walletName: _selectedWallet,
                dateRange: range,
              ),
            ),
          ],
          const AppGap.sm(),
          switch (_method) {
            _GmailMethod.imap => _buildImapSection(
              context,
              state,
              walletCfg,
              scheme,
              textTheme,
            ),
            _GmailMethod.oauth => _buildOAuthSection(
              context,
              state,
              walletCfg,
              scheme,
              textTheme,
            ),
            _GmailMethod.notification => _buildNotificationSection(
              context,
              state,
              scheme,
              textTheme,
            ),
          },
        ],
      ),
    );
  }

  Widget _buildImapSection(
    BuildContext context,
    AutoSyncState state,
    ImapSyncConfig? walletCfg,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final isConnected =
        walletCfg != null &&
        walletCfg.method == 'imap' &&
        walletCfg.isConfigured;
    final selectedRange = state.dateRangeForWallet(_selectedWallet);
    if (isConnected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ví $_selectedWallet · IMAP: ${walletCfg.email}'
            '${walletCfg.lastSyncAt != null ? ' (${_formatSyncTime(walletCfg.lastSyncAt!)})' : ''}',
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const AppGap.xs(),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.syncGmailNow(
                          walletName: _selectedWallet,
                          dateRange: selectedRange,
                        ),
                  icon: state.isSyncingGmail
                      ? const OcMotionPlayer(OcMotion.sync, size: 28, loop: true)
                      : const Icon(LucideIcons.refreshCw, size: 16),
                  label: Text(
                    state.isSyncingGmail
                        ? 'Đang quét thư...'
                        : (selectedRange != null
                            ? 'Đồng bộ $_selectedWallet (${selectedRange.formatShort()})'
                            : 'Đồng bộ $_selectedWallet'),
                  ),
                ),
              ),
              const AppGap.sm(),
              OutlinedButton(
                onPressed: state.isSyncingGmail
                    ? null
                    : () => widget.viewModel.disconnectGmail(
                        walletName: _selectedWallet,
                      ),
                child: const Text('Ngắt'),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Gmail nhận thư của ví $_selectedWallet',
            hintText: 'tenban@gmail.com',
            border: const OutlineInputBorder(),
          ),
        ),
        const AppGap.xs(),
        TextField(
          controller: _appPassCtrl,
          obscureText: _obscurePass,
          decoration: InputDecoration(
            labelText: 'Mật khẩu ứng dụng (16 ký tự)',
            hintText: 'xxxx xxxx xxxx xxxx',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
              icon: Icon(
                _obscurePass ? LucideIcons.eye : LucideIcons.eyeOff,
                size: 18,
              ),
            ),
          ),
        ),
        const AppGap.xs(),
        InkWell(
          onTap: () => setState(() => _showGuide = !_showGuide),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(LucideIcons.circleHelp, size: 15, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  _showGuide
                      ? 'Ẩn hướng dẫn lấy Mật khẩu ứng dụng'
                      : 'Cách lấy Mật khẩu ứng dụng Google (30 giây)',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showGuide) ...[
          const AppGap.xxs(),
          Text(
            '1. Mở Tài khoản Google -> Bảo mật -> bật Xác minh 2 bước.\n'
            '2. Tìm mục "Mật khẩu ứng dụng" (App passwords).\n'
            '3. Tạo mật khẩu mới đặt tên "CashFlow" -> dán mã 16 ký tự vào ô trên.',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const AppGap.sm(),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: state.isSyncingGmail
                ? null
                : () => widget.viewModel.connectAndSyncGmail(
                    walletName: _selectedWallet,
                    email: _emailCtrl.text,
                    appPassword: _appPassCtrl.text,
                    dateRange: selectedRange,
                  ),
            icon: state.isSyncingGmail
                ? const OcMotionPlayer(OcMotion.sync, size: 28, loop: true)
                : const Icon(LucideIcons.mailCheck, size: 16),
            label: Text(
              state.isSyncingGmail
                  ? 'Đang kết nối...'
                  : (selectedRange != null
                      ? 'Gắn Gmail & Quét (${selectedRange.formatShort()})'
                      : 'Gắn Gmail cho $_selectedWallet & Quét'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOAuthSection(
    BuildContext context,
    AutoSyncState state,
    ImapSyncConfig? walletCfg,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final signedIn =
        walletCfg != null &&
        walletCfg.method == 'oauth' &&
        walletCfg.isConfigured;
    final selectedRange = state.dateRangeForWallet(_selectedWallet);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          signedIn
              ? 'Ví $_selectedWallet · Google OAuth: ${walletCfg.email}'
              : 'Đăng nhập tài khoản Google riêng cho ví $_selectedWallet để đọc Gmail API.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const AppGap.sm(),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: state.isSyncingGmail
                    ? null
                    : () => widget.viewModel.syncViaGoogleOAuth(
                        walletName: _selectedWallet,
                        dateRange: selectedRange,
                      ),
                icon: state.isSyncingGmail
                    ? const OcMotionPlayer(OcMotion.sync, size: 28, loop: true)
                    : const Icon(LucideIcons.logIn, size: 16),
                label: Text(
                  signedIn
                      ? (selectedRange != null
                          ? 'Quét $_selectedWallet (${selectedRange.formatShort()})'
                          : 'Quét $_selectedWallet ngay')
                      : (selectedRange != null
                          ? 'Đăng nhập & Quét (${selectedRange.formatShort()})'
                          : 'Đăng nhập Google cho $_selectedWallet'),
                ),
              ),
            ),
            if (signedIn) ...[
              const AppGap.sm(),
              OutlinedButton(
                onPressed: state.isSyncingGmail
                    ? null
                    : () => widget.viewModel.disconnectGoogleOAuth(
                        walletName: _selectedWallet,
                      ),
                child: const Text('Đăng xuất'),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationSection(
    BuildContext context,
    AutoSyncState state,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state.notificationPermissionGranted
              ? 'Đã bật quyền đọc thông báo. Khi app Gmail (com.google.android.gm) báo có thư mới từ Timo, MoMo, VCB, MB..., CashFlow tự động tách giao dịch ngay lập tức mà không cần đăng nhập.'
              : 'Không cần đăng nhập Google: chỉ cần bật quyền đọc thông báo để CashFlow tự đọc thông báo email mới từ app Gmail.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (!state.notificationPermissionGranted) ...[
          const AppGap.sm(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: widget.viewModel.openNotificationPermissionSettings,
              icon: const Icon(LucideIcons.bellRing, size: 16),
              label: const Text('Bật quyền đọc thông báo'),
            ),
          ),
        ],
      ],
    );
  }
}

class _TitledText extends StatelessWidget {
  const _TitledText({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const AppGap.xxs(),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
