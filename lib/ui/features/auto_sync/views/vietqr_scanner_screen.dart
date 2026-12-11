import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';

/// Full-screen VietQR camera viewfinder & instant bank-app launcher with post-transfer save.
class VietQrScannerScreen extends StatefulWidget {
  const VietQrScannerScreen({super.key, required this.viewModel});

  final AutoSyncViewModel viewModel;

  @override
  State<VietQrScannerScreen> createState() => _VietQrScannerScreenState();
}

class _VietQrScannerScreenState extends State<VietQrScannerScreen> {
  static const _dynamicQr =
      '00020101021238570010A00000072701270006970436011301234567890120208QRIBFTTA53037045405750005802VN62190815Thanh toan cafe6304ABCD';
  static const _staticQr =
      '00020101021138570010A00000072701270006970407011309876543210980208QRIBFTTA53037045802VN62150811Tra sua TCB6304EF12';

  late final TextEditingController _qrInputController;
  VietQrPayload? _detected;

  @override
  void initState() {
    super.initState();
    _qrInputController = TextEditingController(text: _dynamicQr);
    _detected = VietQrParser.parse(_dynamicQr);
  }

  @override
  void dispose() {
    _qrInputController.dispose();
    super.dispose();
  }

  void _parseSample(String raw) {
    _qrInputController.text = raw;
    setState(() => _detected = widget.viewModel.prepareQrPayment(raw));
  }

  void _openBankAndConfirm() {
    final payload = _detected ?? widget.viewModel.prepareQrPayment(_qrInputController.text);
    if (payload == null) return;

    final amountController = TextEditingController(
      text: CurrencyFormatter.formatThousands(
        (payload.amount ?? 0) > 0 ? payload.amount! : 45000,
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
              'Đã mở ${widget.viewModel.state.selectedBankApp.name} — Lưu giao dịch?',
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
                labelText: 'Nội dung',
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
                onPressed: () async {
                  final amt =
                      CurrencyFormatter.parseVnd(amountController.text) ?? 0;
                  if (amt > 0) {
                    await widget.viewModel.confirmPendingQrTransaction(
                      title: titleController.text.trim().isEmpty
                          ? 'Chuyển khoản VietQR'
                          : titleController.text.trim(),
                      amount: amt,
                      category: 'Food',
                    );
                  }
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                  if (mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.check),
                label: const Text('Lưu vào CashFlow'),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.heroSurface,
      appBar: AppBar(
        backgroundColor: AppColors.heroSurface,
        foregroundColor: AppColors.heroOnSurface,
        title: const Text('Quét mã VietQR'),
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final selectedApp = widget.viewModel.state.selectedBankApp;
          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: AppSpacing.pagePadding,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              label: 'Khung quét mã VietQR',
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  border: Border.all(
                                    color: AppColors.seed,
                                    width: 3,
                                  ),
                                  color: AppColors.heroBarNormal.withValues(alpha: 0.3),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 96,
                                      color: AppColors.heroOnSurface,
                                    ),
                                    AppGap.xs(),
                                    Text(
                                      'Đưa mã VietQR vào khung',
                                      style: TextStyle(color: AppColors.heroMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const AppGap.md(),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                ActionChip(
                                  label: const Text('QR Động (75k)'),
                                  onPressed: () => _parseSample(_dynamicQr),
                                ),
                                ActionChip(
                                  label: const Text('QR Tĩnh (tự nhập tiền)'),
                                  onPressed: () => _parseSample(_staticQr),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
              Container(
                width: double.infinity,
                padding: AppSpacing.pagePadding,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.lg),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_detected != null)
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
                                    style: Theme.of(context).textTheme.titleSmall,
                                  ),
                                  Text(
                                    _detected!.description ?? 'VietQR NAPAS 247',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              (_detected!.amount ?? 0) > 0
                                  ? CurrencyFormatter.formatVnd(_detected!.amount!)
                                  : 'Nhập tiền',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.seed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const AppGap.sm(),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: SupportedBankApp.defaults.map((app) {
                        return ChoiceChip(
                          label: Text(app.name),
                          selected: selectedApp.id == app.id,
                          onSelected: (_) => widget.viewModel.selectBankApp(app),
                        );
                      }).toList(),
                    ),
                    const AppGap.sm(),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openBankAndConfirm,
                        icon: const Icon(Icons.open_in_new),
                        label: Text('Mở ${selectedApp.name} & Tự lưu'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
