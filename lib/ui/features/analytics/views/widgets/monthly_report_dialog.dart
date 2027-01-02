import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/features/analytics/export/monthly_report_pdf.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';

class MonthlyReportDialog extends StatefulWidget {
  const MonthlyReportDialog({
    super.key,
    required this.analytics,
    required this.categoryLabels,
  });

  final AnalyticsState analytics;
  final Map<String, String> categoryLabels;

  @override
  State<MonthlyReportDialog> createState() => _MonthlyReportDialogState();
}

class _MonthlyReportDialogState extends State<MonthlyReportDialog> {
  late final _now = DateTime.now();
  late final _months = widget.analytics.reportMonths(_now);
  late DateTime _month =
      widget.analytics.filter.datePreset == DateFilterPreset.lastMonth
      ? DateTime(_now.year, _now.month - 1)
      : DateTime(_now.year, _now.month);
  late List<String> _wallets = _walletsInMonth(_month);
  late String? _wallet = _wallets.contains(widget.analytics.filter.walletName)
      ? widget.analytics.filter.walletName
      : null;
  bool _hideWalletNames = false;
  bool _includeNotes = false;
  bool _busy = false;
  String? _message;

  List<String> _walletsInMonth(DateTime month) =>
      widget.analytics
          .forReportMonth(month)
          .filteredEntries
          .map((entry) => entry.walletName)
          .toSet()
          .toList()
        ..sort();

  Future<void> _export({required bool share}) async {
    if (_busy) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final bytes = await MonthlyReportPdf.build(
        widget.analytics,
        _month,
        walletName: _wallet,
        categoryLabels: widget.categoryLabels,
        hideWalletNames: _hideWalletNames,
        includeNotes: _includeNotes,
      );
      if (!mounted) return;
      final fileName = MonthlyReportPdf.fileName(_month);
      if (share) {
        final result = await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
            fileNameOverrides: [fileName],
            sharePositionOrigin: origin,
          ),
        );
        if (result.status == ShareResultStatus.unavailable && !kIsWeb) {
          _message = 'Không mở được trình chia sẻ. Bạn có thể lưu PDF.';
        }
      } else {
        final uri = await FilePicker.saveFile(
          fileName: fileName,
          bytes: bytes,
          mimeType: 'application/pdf',
          dialogTitle: 'Lưu báo cáo PDF',
        );
        if (uri != null) _message = 'Đã lưu báo cáo PDF.';
      }
    } catch (_) {
      _message = 'Chưa xuất được PDF. Bạn thử lại nhé.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canShare = kIsWeb || defaultTargetPlatform != TargetPlatform.linux;
    return AppDialog(
      title: 'Báo cáo tháng',
      icon: LucideIcons.fileText,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<DateTime>(
            initialValue: _month,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tháng báo cáo'),
            items: [
              for (final month in _months)
                DropdownMenuItem(
                  value: month,
                  child: Text(MonthlyReportPdf.monthLabel(month)),
                ),
            ],
            onChanged: _busy
                ? null
                : (month) {
                    if (month == null) return;
                    final wallet = _wallet;
                    setState(() {
                      _month = month;
                      _wallets = _walletsInMonth(month);
                      _wallet = _wallets.contains(wallet) ? wallet : null;
                      _message = null;
                    });
                  },
          ),
          const AppGap.sm(),
          DropdownButtonFormField<String>(
            key: ValueKey(_month),
            initialValue: _wallet,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Ví'),
            items: [
              const DropdownMenuItem(child: Text('Tất cả ví')),
              for (final wallet in _wallets)
                DropdownMenuItem(
                  value: wallet,
                  child: Text(
                    wallet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() {
                    _wallet = value;
                    _message = null;
                  }),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ẩn tên ví trong PDF'),
            value: _hideWalletNames,
            onChanged: _busy
                ? null
                : (value) => setState(() {
                    _hideWalletNames = value;
                    _message = null;
                  }),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kèm ghi chú giao dịch'),
            value: _includeNotes,
            onChanged: _busy
                ? null
                : (value) => setState(() {
                    _includeNotes = value;
                    _message = null;
                  }),
          ),
          if (_busy) ...[const AppGap.sm(), const LinearProgressIndicator()],
          if (_message case final message?) ...[
            const AppGap.sm(),
            Semantics(liveRegion: true, child: Text(message)),
          ],
        ],
      ),
      actions: _busy
          ? []
          : [
              AppDialogAction(
                label: 'Lưu PDF',
                isPrimary: !canShare,
                onPressed: () => _export(share: false),
              ),
              if (canShare)
                AppDialogAction(
                  label: 'Chia sẻ PDF',
                  isPrimary: true,
                  onPressed: () => _export(share: true),
                ),
            ],
    );
  }
}
