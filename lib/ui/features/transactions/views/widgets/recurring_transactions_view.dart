import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';

/// Displays and manages scheduled recurring transactions in the Transactions tab.
class RecurringTransactionsView extends StatelessWidget {
  const RecurringTransactionsView({
    super.key,
    required this.templateService,
    required this.onCreateRecurring,
    this.onEditRecurring,
    this.onRunNow,
  });

  final TemplateService? templateService;
  final VoidCallback onCreateRecurring;
  final ValueChanged<TransactionTemplate>? onEditRecurring;
  final Future<void> Function(TransactionTemplate template)? onRunNow;

  @override
  Widget build(BuildContext context) {
    final service = templateService;
    if (service == null) {
      return EmptyState(
        pose: OcPose.emptyRecurring,
        title: 'Chưa có giao dịch định kỳ',
        subtitle: 'Tạo lịch thu/chi lặp tự động hằng ngày, tuần, tháng hoặc năm',
        action: FilledButton.icon(
          onPressed: onCreateRecurring,
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text('Tạo giao dịch định kỳ'),
        ),
      );
    }

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final items = service.templates;
        if (items.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              EmptyState(
                pose: OcPose.emptyRecurring,
                title: 'Chưa có giao dịch định kỳ',
                subtitle:
                    'Lưu các khoản cố định như tiền nhà, điện nước, lương để tự động ghi đúng hẹn',
                action: FilledButton.icon(
                  onPressed: onCreateRecurring,
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('Tạo giao dịch định kỳ'),
                ),
              ),
            ],
          );
        }

        final activeItems = items.where((t) => t.isRecurring).toList();
        final activeIncome = activeItems
            .where((t) => t.type == CashEntryType.income)
            .fold<int>(0, (s, t) => s + t.amount);
        final activeExpense = activeItems
            .where((t) => t.type == CashEntryType.expense)
            .fold<int>(0, (s, t) => s + t.amount);

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.xl,
          ),
          itemCount: items.length + 1,
          separatorBuilder: (_, _) => const AppGap.xs(),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _RecurringSummaryBanner(
                activeCount: activeItems.length,
                totalCount: items.length,
                activeIncome: activeIncome,
                activeExpense: activeExpense,
                onCreateRecurring: onCreateRecurring,
              );
            }
            final template = items[index - 1];
            return _RecurringScheduleCard(
              template: template,
              onTap: onEditRecurring == null
                  ? null
                  : () => onEditRecurring!(template),
              onToggleActive: (enabled) {
                final updated = template.copyWith(
                  isRecurring: enabled,
                  nextRunAt: enabled
                      ? (template.nextRunAt != null &&
                                template.nextRunAt!.isAfter(DateTime.now())
                            ? template.nextRunAt
                            : template.nextAfter(DateTime.now()))
                      : template.nextRunAt,
                );
                service.saveTemplate(updated);
              },
              onRunNow: onRunNow == null ? null : () => onRunNow!(template),
              onDelete: () => service.deleteTemplate(template.id),
            );
          },
        );
      },
    );
  }
}

class _RecurringSummaryBanner extends StatelessWidget {
  const _RecurringSummaryBanner({
    required this.activeCount,
    required this.totalCount,
    required this.activeIncome,
    required this.activeExpense,
    required this.onCreateRecurring,
  });

  final int activeCount;
  final int totalCount;
  final int activeIncome;
  final int activeExpense;
  final VoidCallback onCreateRecurring;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  LucideIcons.repeat,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giao dịch định kỳ',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$activeCount/$totalCount lịch đang bật tự động',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onCreateRecurring,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Thêm'),
              ),
            ],
          ),
          if (activeIncome > 0 || activeExpense > 0) ...[
            const AppGap.xs(),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: [
                if (activeIncome > 0)
                  AppBadge(
                    label:
                        'Thu định kỳ: +${CurrencyFormatter.formatVnd(activeIncome)}',
                    color: AppColors.incomeFor(context),
                  ),
                if (activeExpense > 0)
                  AppBadge(
                    label:
                        'Chi định kỳ: -${CurrencyFormatter.formatVnd(activeExpense)}',
                    color: AppColors.expenseFor(context),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RecurringScheduleCard extends StatelessWidget {
  const _RecurringScheduleCard({
    required this.template,
    required this.onToggleActive,
    required this.onDelete,
    this.onTap,
    this.onRunNow,
  });

  final TransactionTemplate template;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final VoidCallback? onRunNow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isIncome = template.type == CashEntryType.income;
    final amountColor = isIncome
        ? AppColors.incomeFor(context)
        : AppColors.expenseFor(context);
    final sign = isIncome ? '+' : '-';

    return Opacity(
      opacity: template.isRecurring ? 1.0 : 0.62,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: _RecurringCategoryIcon(categoryKey: template.category),
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        template.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${template.walletName} · ${_describeSchedule(template)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$sign${CurrencyFormatter.formatVnd(template.amount)}',
                      style: textTheme.titleSmall?.copyWith(
                        color: amountColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppSwitch(
                      value: template.isRecurring,
                      onChanged: onToggleActive,
                    ),
                  ],
                ),
              ],
            ),
            const AppGap.xs(),
            Row(
              children: [
                Icon(
                  LucideIcons.calendarClock,
                  size: 13,
                  color: template.isRecurring
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    template.isRecurring
                        ? 'Lần tới: ${_formatDateTime(template.nextRunAt ?? template.nextAfter(DateTime.now()))}'
                        : 'Đang tạm dừng',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: template.isRecurring
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onRunNow != null)
                  TextButton.icon(
                    onPressed: onRunNow,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(LucideIcons.play, size: 13),
                    label: const Text('Ghi ngay'),
                  ),
                IconButton(
                  tooltip: 'Xóa lịch định kỳ',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: Icon(
                    LucideIcons.trash2,
                    size: 16,
                    color: AppColors.expenseFor(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _describeSchedule(TransactionTemplate t) {
    final hh = (t.hour ?? 0).toString().padLeft(2, '0');
    final mm = (t.minute ?? 0).toString().padLeft(2, '0');
    const wdNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return switch (t.frequency) {
      RecurringFrequency.daily => 'Hằng ngày · $hh:$mm',
      RecurringFrequency.weekly =>
        'Hằng tuần (${wdNames[((t.weekday ?? 1) - 1).clamp(0, 6)]}) · $hh:$mm',
      RecurringFrequency.monthly =>
        'Hằng tháng (${t.dayOfMonth == 31 ? 'Cuối tháng' : 'Ngày ${t.dayOfMonth ?? 1}'}) · $hh:$mm',
      RecurringFrequency.yearly =>
        'Hằng năm (${(t.dayOfMonth ?? 1).toString().padLeft(2, '0')}/${(t.monthOfYear ?? 1).toString().padLeft(2, '0')}) · $hh:$mm',
    };
  }

  static String _formatDateTime(DateTime dt) {
    const wdNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final wd = wdNames[(dt.weekday - 1).clamp(0, 6)];
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$wd, $dd/$mo/${dt.year} · $hh:$mi';
  }
}

class _RecurringCategoryIcon extends StatelessWidget {
  const _RecurringCategoryIcon({required this.categoryKey});

  final String categoryKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconKey =
        context.categoryIconKey(categoryKey) ??
        InMemoryCategoryTagRepository.defaultCategories
            .firstWhere(
              (c) => c.key == categoryKey,
              orElse: () => InMemoryCategoryTagRepository.defaultCategories.last,
            )
            .iconKey;
    final asset = AppIconCatalog.assetFor(iconKey);
    if (asset != null) {
      return Image.asset(
        asset,
        width: 22,
        height: 22,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          AppIconCatalog.iconFor(iconKey),
          size: 18,
          color: scheme.primary,
        ),
      );
    }
    return Icon(
      AppIconCatalog.iconFor(iconKey),
      size: 18,
      color: scheme.primary,
    );
  }
}
