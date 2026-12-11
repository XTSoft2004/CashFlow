import 'package:flutter/material.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_filter_sheet.dart';

/// Full-screen interactive map tab showing all geo-tagged transactions.
class TransactionsMapScreen extends StatefulWidget {
  const TransactionsMapScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
  });

  final TransactionsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<TransactionsMapScreen> createState() => _TransactionsMapScreenState();
}

class _TransactionsMapScreenState extends State<TransactionsMapScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => TransactionFilterSheet(
        initialFilter: widget.viewModel.state.filter,
        onApply: widget.viewModel.updateFilter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Bản đồ chi tiêu',
        subtitle: 'Toàn bộ giao dịch có vị trí GPS',
        actions: [
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final count = widget.viewModel.state.filter.activeCount;
              return CashFlowHeaderAction(
                icon: Icons.filter_list_rounded,
                tooltip: 'Bộ lọc',
                badgeCount: count,
                onPressed: _openFilterSheet,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final geoEntries = widget.viewModel.state.filteredEntries
              .where((e) => e.hasLocation)
              .toList();

          if (geoEntries.isEmpty) {
            return const EmptyState(
              icon: Icons.map_outlined,
              title: 'Chưa có giao dịch gắn vị trí',
              subtitle: 'Bật GPS khi thêm giao dịch để xem bản đồ chi tiêu.',
            );
          }

          final markers = geoEntries
              .map(
                (entry) => CashFlowMapMarker(
                  id: entry.id,
                  latitude: entry.latitude!,
                  longitude: entry.longitude!,
                  title: entry.title,
                  snippet: CurrencyFormatter.formatVnd(entry.amount),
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
                ),
              )
              .toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              return CashFlowMapView(
                markers: markers,
                height: constraints.maxHeight,
                interactive: true,
                borderRadius: BorderRadius.zero,
                overlayBadgeText:
                    '${geoEntries.length} giao dịch có vị trí • Bấm chấm để xem',
              );
            },
          );
        },
      ),
    );
  }
}
