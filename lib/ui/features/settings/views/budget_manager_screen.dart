import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/category_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';

/// Full CRUD screen for managing monthly overall & per-category budgets.
class BudgetManagerScreen extends StatefulWidget {
  const BudgetManagerScreen({
    super.key,
    required this.analyticsViewModel,
    this.categoryTagRepository,
  });

  final AnalyticsViewModel analyticsViewModel;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<BudgetManagerScreen> createState() => _BudgetManagerScreenState();
}

class _BudgetManagerScreenState extends State<BudgetManagerScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.analyticsViewModel.load);
  }

  void _openEditor(BuildContext context, {BudgetLimit? existing}) {
    final amountController = TextEditingController(
      text: CurrencyFormatter.formatThousands(existing?.limitAmount ?? 3000000),
    );
    String? selectedCategory = existing?.category;

    final customCategories =
        widget.categoryTagRepository?.currentCategories
            .map((c) => c.key)
            .toList() ??
        const ['Food', 'Housing', 'Transport', 'Shopping', 'Other'];
    final categoryKeys = customCategories
        .where((c) => c.toLowerCase() != 'salary')
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CashFlowSheetHeader(
                title: existing != null
                    ? 'Sửa hạn mức chi tiêu'
                    : 'Thêm hạn mức mới',
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String?>(
                      initialValue:
                          selectedCategory == null ||
                              categoryKeys.contains(selectedCategory)
                          ? selectedCategory
                          : null,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Phạm vi áp dụng',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Tổng chi tháng'),
                        ),
                        ...categoryKeys.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c,
                            child: Text(AppColors.categoryLabel(c)),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setSheetState(() => selectedCategory = v),
                    ),
                    const AppGap.sm(),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [VndThousandsInputFormatter()],
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Hạn mức tháng (VNĐ)',
                        hintText: '0 = không có hạn mức',
                        suffixText: '₫',
                      ),
                    ),
                    const AppGap.md(),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final val =
                              CurrencyFormatter.parseVnd(
                                amountController.text,
                              ) ??
                              0;
                          final id =
                              existing?.id ??
                              'budget-${(selectedCategory ?? 'monthly').toLowerCase()}';
                          if (val <= 0) {
                            widget.analyticsViewModel.deleteBudget(id);
                          } else {
                            widget.analyticsViewModel.saveBudget(
                              BudgetLimit(
                                id: id,
                                category: selectedCategory,
                                limitAmount: val,
                              ),
                            );
                          }
                          Navigator.of(sheetCtx).pop();
                          if (val > 0) {
                            OcReaction.show(
                              context,
                              OcMotion.budgetSet,
                              message: 'Đã đặt hạn mức',
                            );
                          }
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Lưu hạn mức'),
                      ),
                    ),
                  ],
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
      appBar: CashFlowHeader(
        title: 'Quản lý hạn mức',
        subtitle: 'Đặt ngưỡng cảnh báo chi tiêu hàng tháng',
        showBackButton: true,
        actions: [
          CashFlowHeaderAction(
            icon: Icons.add_rounded,
            tooltip: 'Thêm hạn mức',
            highlighted: true,
            onPressed: () => _openEditor(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.analyticsViewModel,
        builder: (context, _) {
          final budgets = widget.analyticsViewModel.state.budgets;
          if (budgets.isEmpty) {
            return EmptyState(
              pose: OcPose.emptyBudget,
              title: 'Chưa có hạn mức nào',
              subtitle: 'Thêm hạn mức để app cảnh báo khi chi tiêu vượt ngưỡng.',
              action: FilledButton(
                onPressed: () => _openEditor(context),
                child: const Text('Thêm hạn mức'),
              ),
            );
          }

          return ListView.separated(
            padding: AppSpacing.pagePadding,
            itemCount: budgets.length,
            separatorBuilder: (_, _) => const AppGap.xs(),
            itemBuilder: (context, idx) {
              final item = budgets[idx];
              final label = item.category != null
                  ? AppColors.categoryLabel(item.category!)
                  : item.displayName;

              return AppCard(
                onTap: () => _openEditor(context, existing: item),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs + 2,
                ),
                child: Row(
                  children: [
                    if (item.category != null)
                      CategoryAvatar(
                        category: item.category!,
                        size: 38,
                      )
                    else
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.seed.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppColors.seed,
                          size: 20,
                        ),
                      ),
                    const AppGap.sm(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            'Hạn mức: ${CurrencyFormatter.formatVnd(item.limitAmount)} / tháng',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sửa',
                      onPressed: () => _openEditor(context, existing: item),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                    IconButton(
                      tooltip: 'Xóa',
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Xóa hạn mức?',
                          message:
                              'Bạn có chắc muốn xóa hạn mức cho "$label" không?',
                        );
                        if (ok) {
                          await widget.analyticsViewModel.deleteBudget(item.id);
                        }
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: AppColors.expenseFor(context),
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
