import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/theme/bank_catalog.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/category_avatar.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_button_bar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

/// Fintech receipt-style expandable bottom sheet showing full details, shared
/// Google Map GPS card, photo attachments gallery, notes, and actions.
class TransactionDetailSheet extends StatefulWidget {
  const TransactionDetailSheet({
    super.key,
    required this.entry,
    this.onEdit,
    this.onDelete,
  });

  final CashEntry entry;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _onHeaderDragUpdate(DragUpdateDetails details) {
    if (!_sheetController.isAttached) return;
    final screenHeight = MediaQuery.sizeOf(context).height;
    if (screenHeight <= 0) return;
    final delta = -details.delta.dy / screenHeight;
    final next = (_sheetController.size + delta).clamp(0.42, 0.96);
    _sheetController.jumpTo(next);
  }

  void _onHeaderDragEnd(DragEndDetails details) {
    if (!_sheetController.isAttached) return;
    final velocity = details.primaryVelocity ?? 0;
    final target = velocity < -250
        ? 0.96
        : (velocity > 250
              ? 0.72
              : (_sheetController.size >= 0.84 ? 0.96 : 0.72));
    _sheetController.animateTo(
      target,
      duration: AppDurations.fast,
      curve: Curves.easeOutCubic,
    );
  }

  static String _formatNoteForDisplay(String raw) {
    final cleanedLines = <String>[];
    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim().replaceAll(RegExp(r'[ \t]{2,}'), ' ');
      if (line.isEmpty) continue;
      final lower = line.toLowerCase();
      if (lower.endsWith('thân mến,') ||
          lower.endsWith('than men,') ||
          lower.startsWith('dear ') ||
          lower.startsWith('kính gửi') ||
          lower.startsWith('cảm ơn quý khách') ||
          lower.startsWith('cam on quy khach') ||
          lower == 'trân trọng,' ||
          lower == 'tran trong,' ||
          lower.startsWith('trân trọng,') ||
          lower == 'best regards,' ||
          lower == 'timo digital bank by bvbank' ||
          lower.contains('email được gửi tự động') ||
          lower.contains('vui lòng không trả lời')) {
        continue;
      }
      cleanedLines.add(line);
    }
    return cleanedLines.isEmpty ? raw.trim() : cleanedLines.join('\n');
  }

  String _sourceLabel(CashEntrySource source) {
    return switch (source) {
      CashEntrySource.manual => 'Nhập thủ công',
      CashEntrySource.bankNotification => 'Thông báo ngân hàng',
      CashEntrySource.gmail => 'Đồng bộ Gmail',
      CashEntrySource.vietQr => 'Quét VietQR',
    };
  }

  String _formatDateTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final (amountColor, typeLabel, prefix) = switch (entry.type) {
      CashEntryType.income => (AppColors.incomeFor(context), 'Thu nhập', '+'),
      CashEntryType.expense => (AppColors.expenseFor(context), 'Chi tiêu', '-'),
      CashEntryType.transfer => (
        Theme.of(context).colorScheme.primary,
        'Chuyển ví',
        '⇄ ',
      ),
    };
    final catColor = context.categoryColor(entry.category);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final borderColor =
        isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder;

    return DraggableScrollableSheet(
      controller: _sheetController,
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.42,
      maxChildSize: 0.96,
      snap: true,
      snapSizes: const [0.72, 0.96],
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: _onHeaderDragUpdate,
              onVerticalDragEnd: _onHeaderDragEnd,
              child: const CashFlowSheetHeader(title: 'Chi tiết giao dịch'),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                children: [
                  Row(
                        children: [
                          if (BankCatalog.logoFor(entry.walletName) != null)
                            WalletAvatar(walletName: entry.walletName, size: 36)
                          else
                            CategoryAvatar(
                              category: entry.category,
                              size: 46,
                            ),
                          const AppGap.sm(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const AppGap.xxs(),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xxs,
                                  children: [
                                    AppBadge(
                                      label: AppColors.categoryLabel(
                                        entry.category,
                                      ),
                                      color: catColor,
                                    ),
                                    if (AppColors.categoryLabel(
                                          entry.category,
                                        ) !=
                                        typeLabel)
                                      AppBadge(
                                        label: typeLabel,
                                        color: amountColor,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const AppGap.sm(),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: amountColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(
                            color: amountColor.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.isPending
                                        ? 'Trạng thái · Chờ xác nhận'
                                        : 'Số tiền giao dịch',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: entry.isPending
                                          ? AppColors.warningFor(context)
                                          : scheme.onSurfaceVariant,
                                      fontWeight: entry.isPending
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                  const AppGap.xxs(),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      entry.isPending && entry.amount == 0
                                          ? 'Chờ xác nhận'
                                          : '$prefix${CurrencyFormatter.formatVnd(entry.amount)}',
                                      style: textTheme.headlineSmall?.copyWith(
                                        color: entry.isPending
                                            ? AppColors.warningFor(context)
                                            : amountColor,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs + 2,
                                vertical: AppSpacing.xxs + 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surface.withValues(alpha: 0.85),
                                borderRadius: AppRadius.chip,
                              ),
                              child: Text(
                                entry.walletName,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xxs + 2,
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: _DetailRow(
                                icon: Icons.schedule_rounded,
                                label: 'Thời gian',
                                value: _formatDateTime(entry.occurredAt),
                              ),
                            ),
                            const Divider(),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: _DetailRow(
                                icon: AppColors.walletIcon(entry.walletName),
                                label: 'Ví / Tài khoản',
                                value: entry.toWalletName == null
                                    ? entry.walletName
                                    : '${entry.walletName} → ${entry.toWalletName}',
                              ),
                            ),
                            const Divider(),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: _DetailRow(
                                icon: Icons.bolt_rounded,
                                label: 'Nguồn ghi',
                                value: _sourceLabel(entry.source),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                  if (entry.note != null && entry.note!.isNotEmpty) ...[
                    const AppGap.sm(),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm + 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.notes_rounded,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          const AppGap.xs(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ghi chú',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatNoteForDisplay(entry.note!),
                                  style: textTheme.bodyMedium?.copyWith(
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (entry.hasLocation ||
                      (entry.locationName != null &&
                          entry.locationName!.isNotEmpty)) ...[
                    const AppGap.sm(),
                    _LocationPreviewCard(entry: entry),
                  ],
                  if (entry.hasPhotos) ...[
                    const AppGap.sm(),
                    _PhotoAttachmentsCard(photoPaths: entry.photoPaths),
                  ],
                  if (entry.tags.isNotEmpty) ...[
                    const AppGap.sm(),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: entry.tags
                          .map((t) => AppBadge(label: '#$t'))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.onEdit != null || widget.onDelete != null)
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    if (widget.onEdit != null)
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onEdit!();
                          },
                          icon: Icon(
                            entry.isPending
                                ? Icons.check_circle_outline_rounded
                                : Icons.edit_outlined,
                            size: 18,
                          ),
                          label: AppButtonLabel(
                            entry.isPending
                                ? 'Xác nhận & Hoàn thành'
                                : 'Chỉnh sửa',
                          ),
                        ),
                      ),
                    if (widget.onEdit != null && widget.onDelete != null)
                      const AppGap.sm(),
                    if (widget.onDelete != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.expense,
                            side: BorderSide(
                              color: AppColors.expense.withValues(alpha: 0.40),
                            ),
                          ),
                          onPressed: () async {
                            final confirmed = await showConfirmDialog(
                              context,
                              title: 'Xóa giao dịch?',
                              message:
                                  'Bạn có chắc muốn xóa giao dịch "${entry.title}" không?',
                            );
                            if (!confirmed || !context.mounted) return;
                            widget.onDelete!();
                            OcReaction.show(
                              context,
                              OcMotion.delete,
                              message: 'Đã xóa giao dịch',
                            );
                            Navigator.of(context).pop();
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: amountColor,
                          ),
                          label: const AppButtonLabel('Xóa'),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LocationPreviewCard extends StatelessWidget {
  const _LocationPreviewCard({required this.entry});

  final CashEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final lat = entry.latitude ?? 10.7769;
    final lng = entry.longitude ?? 106.7009;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CashFlowMapView(
            height: 220,
            interactive: true,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            overlayBadgeText: 'Bản đồ vị trí',
            markers: [
              CashFlowMapMarker(
                id: entry.id,
                latitude: lat,
                longitude: lng,
                title: entry.locationName ?? 'Vị trí giao dịch',
                photoPath:
                    entry.photoPaths.isNotEmpty ? entry.photoPaths.first : null,
                icon: context.categoryIcon(entry.category),
                color: context.categoryColor(entry.category),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm + 2),
            child: Row(
              children: [
                Icon(Icons.place_outlined, size: 18, color: scheme.primary),
                const AppGap.xs(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.locationName ?? 'Vị trí đã lưu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      if (entry.latitude != null && entry.longitude != null)
                        Text(
                          '${entry.latitude!.toStringAsFixed(4)}° N, ${entry.longitude!.toStringAsFixed(4)}° E',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoAttachmentsCard extends StatelessWidget {
  const _PhotoAttachmentsCard({required this.photoPaths});

  final List<String> photoPaths;

  void _openPreview(BuildContext context, int initialIndex) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.92),
        pageBuilder: (ctx, animation, _) => FadeTransition(
          opacity: animation,
          child: _FullscreenPhotoViewer(
            photoPaths: photoPaths,
            initialIndex: initialIndex,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const AppGap.xs(),
              Expanded(
                child: Text(
                  'Hình ảnh đính kèm (${photoPaths.length})',
                  style: textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const AppGap.sm(),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photoPaths.length,
              separatorBuilder: (_, _) => const AppGap.xs(),
              itemBuilder: (context, idx) {
                final path = photoPaths[idx];
                final hasLocalFile =
                    !kIsWeb && !path.startsWith('receipt_') && File(path).existsSync();

                return InkWell(
                  onTap: () => _openPreview(context, idx),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      width: 112,
                      decoration: BoxDecoration(
                        color: AppColors.lightSoftSurface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppColors.lightCardBorder,
                        ),
                      ),
                      child: hasLocalFile
                          ? Image.file(File(path), fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_rounded,
                                  color: scheme.primary,
                                  size: 26,
                                ),
                                const AppGap.xxs(),
                                Text(
                                  'Hóa đơn #${idx + 1}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FullscreenPhotoViewer extends StatefulWidget {
  const _FullscreenPhotoViewer({
    required this.photoPaths,
    required this.initialIndex,
  });

  final List<String> photoPaths;
  final int initialIndex;

  @override
  State<_FullscreenPhotoViewer> createState() => _FullscreenPhotoViewerState();
}

class _FullscreenPhotoViewerState extends State<_FullscreenPhotoViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.photoPaths.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, idx) {
                    final path = widget.photoPaths[idx];
                    final hasLocalFile = !kIsWeb &&
                        !path.startsWith('receipt_') &&
                        File(path).existsSync();

                    return InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Center(
                        child: hasLocalFile
                            ? Image.file(File(path), fit: BoxFit.contain)
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.receipt_long_rounded,
                                    size: 88,
                                    color: AppColors.heroBarToday,
                                  ),
                                  const AppGap.md(),
                                  Text(
                                    'Hóa đơn #${idx + 1}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const AppGap.xs(),
                                  Text(
                                    path,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: Colors.white70),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: AppRadius.chip,
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.photoPaths.length}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.onSurfaceVariant),
        const AppGap.xs(),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const AppGap.sm(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
