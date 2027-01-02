import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/theme/bank_catalog.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/reverse_geocoder.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/category_avatar.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';

/// Editorial Ledger transaction row: flat surface with subtle category mark,
/// inline metadata (`Danh mục · Ví`), flush-right tabular amount, and swipe-to-delete.
class CashEntryListItem extends StatelessWidget {
  const CashEntryListItem({
    super.key,
    required this.entry,
    this.isAmountHidden = false,
    this.showBottomDivider = true,
    this.showTimeInsteadOfDate = false,
    this.onTap,
    this.onDelete,
  });

  final CashEntry entry;
  final bool isAmountHidden;
  final bool showBottomDivider;
  final bool showTimeInsteadOfDate;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  String _formatShortDate(DateTime date) {
    if (showTimeInsteadOfDate) {
      final hh = date.hour.toString().padLeft(2, '0');
      final mm = date.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Hôm nay';
    }
    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = entry.type == CashEntryType.income;
    final isTransfer = entry.type == CashEntryType.transfer;
    final scheme = Theme.of(context).colorScheme;
    final amountColor = isTransfer
        ? scheme.primary
        : isIncome
        ? AppColors.incomeFor(context)
        : AppColors.expenseFor(context);
    final prefix = isTransfer ? '⇄ ' : (isIncome ? '+' : '-');
    final textTheme = Theme.of(context).textTheme;
    final borderColor = AppColors.borderFor(context);
    final localPhotos = kIsWeb
        ? const <String>[]
        : entry.photoPaths
              .where((p) => !p.startsWith('receipt_') && File(p).existsSync())
              .toList(growable: false);

    final noteText = entry.note?.trim() ?? '';
    final rawLocation = entry.locationName?.trim() ?? '';
    final needsReverse =
        entry.hasLocation &&
        (rawLocation.isEmpty || rawLocation == 'Vị trí hiện tại');
    final hasExtraMeta =
        noteText.isNotEmpty || rawLocation.isNotEmpty || entry.hasLocation;

    final showAmountBelow = MediaQuery.textScalerOf(context).scale(14) > 21;
    final amountAndTime = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isAmountHidden
                ? '•••• ₫'
                : (entry.isPending && entry.amount == 0
                      ? 'Chờ xác nhận'
                      : '$prefix${CurrencyFormatter.formatVnd(entry.amount)}'),
            maxLines: 1,
            style: textTheme.titleSmall?.copyWith(
              color: entry.isPending
                  ? AppColors.warningFor(context)
                  : amountColor,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatShortDate(entry.occurredAt),
            maxLines: 1,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    final row = InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
        decoration: BoxDecoration(
          border: showBottomDivider
              ? Border(bottom: BorderSide(color: borderColor))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (BankCatalog.logoFor(entry.walletName) != null)
                  WalletAvatar(walletName: entry.walletName, size: 32)
                else
                  CategoryAvatar(category: entry.category, size: 44),
                const AppGap.sm(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (entry.isPending) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningFor(context)
                                .withValues(alpha: 0.14),
                            borderRadius: AppRadius.chip,
                          ),
                          child: Text(
                            'Chờ xác nhận',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.warningFor(context),
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        isTransfer && entry.toWalletName != null
                            ? 'Chuyển ví · ${entry.walletName} → ${entry.toWalletName}'
                            : '${AppColors.categoryLabel(entry.category)} · ${entry.walletName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!showAmountBelow) ...[
                  const AppGap.sm(),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.42,
                    ),
                    child: amountAndTime,
                  ),
                ],
              ],
            ),
            if (showAmountBelow) ...[
              const AppGap.xs(),
              Align(alignment: Alignment.centerRight, child: amountAndTime),
            ],
            if (hasExtraMeta) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softSurfaceFor(context),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    Icon(
                      entry.hasLocation || rawLocation.isNotEmpty
                          ? LucideIcons.mapPin
                          : LucideIcons.fileText,
                      size: 13,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: needsReverse
                          ? _ResolvedLocationText(
                              latitude: entry.latitude!,
                              longitude: entry.longitude!,
                              noteText: noteText,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            )
                          : Text(
                              rawLocation.isNotEmpty && noteText.isNotEmpty
                                  ? '$rawLocation · $noteText'
                                  : (rawLocation.isNotEmpty
                                        ? rawLocation
                                        : noteText),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
            if (localPhotos.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: localPhotos.length <= 2 ? 76 : 68,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var i = 0;
                      i < math.min(3, localPhotos.length);
                      i++
                    ) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: borderColor),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppRadius.md - 1,
                            ),
                            child: Image.file(
                              File(localPhotos[i]),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                LucideIcons.imageOff,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (localPhotos.length > 3) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.softSurfaceFor(context),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: borderColor),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '+${localPhotos.length - 3}',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ảnh',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (onDelete == null) {
      return row;
    }

    return Dismissible(
      key: ValueKey('dismiss-${entry.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showConfirmDialog(
        context,
        title: 'Xóa giao dịch?',
        message: 'Bạn có chắc muốn xóa giao dịch "${entry.title}" không?',
      ),
      onDismissed: (_) {
        OcReaction.show(
          context,
          OcMotion.delete,
          message: 'Đã xóa giao dịch',
        );
        onDelete!();
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.md),
        color: AppColors.expenseFor(context).withValues(alpha: 0.12),
        child: Icon(
          LucideIcons.trash2,
          size: 18,
          color: AppColors.expenseFor(context),
        ),
      ),
      child: row,
    );
  }
}

class _ResolvedLocationText extends StatelessWidget {
  const _ResolvedLocationText({
    required this.latitude,
    required this.longitude,
    required this.noteText,
    this.style,
  });

  final double latitude;
  final double longitude;
  final String noteText;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final fallback =
        ReverseGeocoder.getCached(latitude, longitude) ??
        ReverseGeocoder.formatCoordinates(latitude, longitude);
    return FutureBuilder<String>(
      initialData: fallback,
      future: ReverseGeocoder.reverse(latitude, longitude),
      builder: (context, snapshot) {
        final addr = snapshot.data ?? fallback;
        final text = noteText.isNotEmpty ? '$addr · $noteText' : addr;
        return Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
      },
    );
  }
}
