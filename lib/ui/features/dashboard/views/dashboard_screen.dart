import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/balance_summary_card.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.onOpenTransactions,
    this.onOpenAutoSync,
  });

  final DashboardViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenAutoSync;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  void _openAddTransactionSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => AddTransactionSheet(
        onSave: widget.viewModel.addEntry,
        categoryTagRepository: widget.categoryTagRepository,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CashFlowHeader(
        title: 'CashFlow',
        subtitle: 'Quản lý dòng tiền',
        showBrandMark: true,
        actions: [
          CashFlowHeaderAction(
            icon: Icons.add_rounded,
            tooltip: 'Thêm giao dịch',
            highlighted: true,
            onPressed: _openAddTransactionSheet,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;

          if (state.isLoading && state.entries.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.entries.isEmpty) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Không thể tải dữ liệu dòng tiền',
              subtitle: state.errorMessage,
              action: FilledButton(
                onPressed: widget.viewModel.load,
                child: const Text('Thử lại'),
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final useUnifiedScroll =
                  constraints.maxHeight < 560 || textScale > 1.4;

              final headerContent = Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RepaintBoundary(
                      child: BalanceSummaryCard(
                        netBalance: state.netBalance,
                        totalIncome: state.totalIncome,
                        totalExpense: state.totalExpense,
                        entries: state.entries,
                        isAmountHidden: state.isAmountHidden,
                        onToggleVisibility:
                            widget.viewModel.toggleAmountVisibility,
                        onQuickAdd: _openAddTransactionSheet,
                        onQuickQr: widget.onOpenAutoSync,
                      ),
                    ),
                    const AppGap.sm(),
                    SectionHeader(
                      title: 'Giao dịch gần đây',
                      trailing: widget.onOpenTransactions != null
                          ? TextButton(
                              onPressed: widget.onOpenTransactions,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Xem tất cả'),
                            )
                          : null,
                    ),
                  ],
                ),
              );

              if (useUnifiedScroll) {
                return RefreshIndicator(
                  onRefresh: widget.viewModel.load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                    SliverToBoxAdapter(child: headerContent),
                    if (state.entries.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Chưa có giao dịch nào',
                          subtitle:
                              'Nhấn Ghi thu/chi để ghi lại khoản đầu tiên.',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        sliver: SliverList.separated(
                          itemCount: state.entries.length,
                          separatorBuilder: (_, _) => const AppGap.xs(),
                          itemBuilder: (context, index) => _buildItem(state, index),
                        ),
                      ),
                  ],
                ),
                );
              }

              return Column(
                children: [
                  headerContent,
                  Expanded(
                    child: state.entries.isEmpty
                        ? const EmptyState(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Chưa có giao dịch nào',
                            subtitle:
                                'Nhấn Ghi thu/chi để ghi lại khoản đầu tiên.',
                          )
                        : RefreshIndicator(
                            onRefresh: widget.viewModel.load,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                0,
                                AppSpacing.md,
                                AppSpacing.md,
                              ),
                              itemCount: state.entries.length,
                              separatorBuilder: (_, _) => const AppGap.xs(),
                              itemBuilder: (context, index) =>
                                  _buildItem(state, index),
                            ),
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildItem(DashboardState state, int index) {
    final entry = state.entries[index];
    return CashEntryListItem(
      key: ValueKey(entry.id),
      entry: entry,
      isAmountHidden: state.isAmountHidden,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: false,
        builder: (_) => TransactionDetailSheet(
          entry: entry,
          onEdit: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: false,
            builder: (_) => AddTransactionSheet(
              initialEntry: entry,
              onSave: widget.viewModel.updateEntry,
              categoryTagRepository: widget.categoryTagRepository,
            ),
          ),
          onDelete: () => widget.viewModel.deleteEntry(entry.id),
        ),
      ),
      onDelete: () => widget.viewModel.deleteEntry(entry.id),
    );
  }
}
