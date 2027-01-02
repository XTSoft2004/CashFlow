import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';

class TemplatesManagerScreen extends StatelessWidget {
  const TemplatesManagerScreen({
    super.key,
    required this.templateService,
    required this.onLogTemplate,
  });

  final TemplateService templateService;
  final Future<void> Function(TransactionTemplate template) onLogTemplate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CashFlowHeader(
        title: 'Mẫu & Giao dịch định kỳ',
        subtitle: 'Ghi nhanh 1 chạm hoặc tự động lặp theo chu kỳ',
      ),
      body: ListenableBuilder(
        listenable: templateService,
        builder: (context, _) {
          final items = templateService.templates;
          if (items.isEmpty) {
            return const Center(
              child: EmptyState(
                pose: OcPose.emptyRecurring,
                title: 'Chưa có mẫu giao dịch nào',
                subtitle:
                    'Khi thêm giao dịch mới, bật "Lưu làm mẫu / Định kỳ" để dùng lại nhanh.',
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: items.length,
            separatorBuilder: (_, _) => const AppGap.xs(),
            itemBuilder: (context, index) {
              final t = items[index];
              final isIncome = t.type == CashEntryType.income;
              final amtColor = isIncome
                  ? AppColors.incomeFor(context)
                  : AppColors.expenseFor(context);
              final sign = isIncome ? '+' : '-';
              final nextDate = t.nextRunAt;
              final nextLabel = nextDate == null
                  ? ''
                  : ' · Kỳ tới ${nextDate.day.toString().padLeft(2, '0')}/${nextDate.month.toString().padLeft(2, '0')}';

              return AppCard(
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  t.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (t.isRecurring) ...[
                                const SizedBox(width: 6),
                                AppBadge(label: t.frequency.label),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppColors.categoryLabel(t.category)} · ${t.walletName}$nextLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$sign${CurrencyFormatter.formatVnd(t.amount)}',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: amtColor,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: () async {
                        await onLogTemplate(t);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Đã ghi giao dịch "${t.title}".'),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Ghi ngay'),
                    ),
                    IconButton(
                      tooltip: 'Xóa mẫu',
                      onPressed: () => templateService.deleteTemplate(t.id),
                      icon: Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
