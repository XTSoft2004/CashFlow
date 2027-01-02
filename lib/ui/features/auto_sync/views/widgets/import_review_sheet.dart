import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';

class ImportReviewSheet extends StatefulWidget {
  const ImportReviewSheet({super.key, required this.viewModel});

  final AutoSyncViewModel viewModel;

  @override
  State<ImportReviewSheet> createState() => _ImportReviewSheetState();
}

class _ImportReviewSheetState extends State<ImportReviewSheet> {
  late Future<List<CashEntry>> _entries = widget.viewModel
      .pendingImportReviews();
  bool _busy = false;

  Future<void> _resolve(CashEntry entry, bool accept, String? wallet) async {
    setState(() => _busy = true);
    try {
      await widget.viewModel.resolveImportReview(
        entry,
        accept: accept,
        walletName: wallet,
      );
      if (mounted) {
        setState(() => _entries = widget.viewModel.pendingImportReviews());
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không cập nhật được giao dịch.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                const CashFlowSheetHeader(title: 'Duyệt giao dịch tự động'),
                Expanded(
                  child: FutureBuilder<List<CashEntry>>(
                    future: _entries,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return LoadErrorState(
                          title: 'Không tải được giao dịch',
                          onRetry: () => setState(
                            () => _entries = widget.viewModel
                                .pendingImportReviews(),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: OcMotionPlayer(OcMotion.sync, loop: true),
                        );
                      }
                      final entries = snapshot.data!;
                      if (entries.isEmpty) {
                        return const EmptyState(
                          pose: OcPose.emptyReview,
                          title: 'Không có giao dịch chờ duyệt',
                          subtitle: 'Khoản cần bạn xác nhận sẽ nằm ở đây.',
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: entries.length,
                        itemBuilder: (context, index) => _ImportReviewTile(
                          key: ValueKey(entries[index].id),
                          entry: entries[index],
                          wallets: widget.viewModel.reviewWallets,
                          busy: _busy,
                          onResolve: (accept, wallet) =>
                              _resolve(entries[index], accept, wallet),
                        ),
                      );
                    },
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

class _ImportReviewTile extends StatefulWidget {
  const _ImportReviewTile({
    super.key,
    required this.entry,
    required this.wallets,
    required this.busy,
    required this.onResolve,
  });

  final CashEntry entry;
  final List<String> wallets;
  final bool busy;
  final void Function(bool accept, String? wallet) onResolve;

  @override
  State<_ImportReviewTile> createState() => _ImportReviewTileState();
}

class _ImportReviewTileState extends State<_ImportReviewTile> {
  late String? _wallet = widget.wallets.contains(widget.entry.walletName)
      ? widget.entry.walletName
      : null;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final sign = entry.type == CashEntryType.income ? '+' : '−';
    final from = entry.source == CashEntrySource.gmail
        ? 'Email'
        : 'Thông báo Android';
    return ExpansionTile(
      title: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '$from · $sign'
        '${CurrencyFormatter.formatVnd(entry.amount)}',
      ),
      childrenPadding: const EdgeInsets.all(AppSpacing.sm),
      children: [
        if (entry.note != null) SelectableText(entry.note!),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: _wallet,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Ví ghi sổ'),
          items: [
            for (final wallet in widget.wallets.toSet())
              DropdownMenuItem(
                value: wallet,
                child: Text(wallet, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: widget.busy
              ? null
              : (wallet) => setState(() => _wallet = wallet),
        ),
        const SizedBox(height: AppSpacing.sm),
        OverflowBar(
          spacing: AppSpacing.sm,
          children: [
            TextButton(
              onPressed: widget.busy
                  ? null
                  : () => widget.onResolve(false, null),
              child: const Text(
                'Bỏ qua',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            FilledButton(
              onPressed: widget.busy || _wallet == null
                  ? null
                  : () => widget.onResolve(true, _wallet),
              child: const Text(
                'Ghi sổ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
