import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_filter_sheet.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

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
  CashFlowGeoBounds? _visibleBounds;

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
        subtitle: 'Các giao dịch có vị trí GPS',
        showBackButton: true,
        actions: [
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final count = widget.viewModel.state.filter.activeCount;
              return CashFlowHeaderAction(
                icon: LucideIcons.slidersHorizontal,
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
          final visibleGeoEntries = _visibleBounds == null
              ? geoEntries
              : geoEntries
                    .where(
                      (e) =>
                          _visibleBounds!.contains(e.latitude!, e.longitude!),
                    )
                    .toList();

          if (geoEntries.isEmpty) {
            return const EmptyState(
              pose: OcPose.emptyMap,
              title: 'Chưa có giao dịch gắn vị trí',
              subtitle: 'Bật GPS khi thêm giao dịch để xem bản đồ chi tiêu.',
            );
          }

          void openEntryDetail(CashEntry entry) {
            showModalBottomSheet<void>(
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
            );
          }

          final markers = geoEntries
              .map(
                (entry) {
                  final isIncome = entry.type == CashEntryType.income;
                  final compact = CurrencyFormatter.formatCompactVnd(
                    entry.amount,
                  );
                  return CashFlowMapMarker(
                    id: entry.id,
                    latitude: entry.latitude!,
                    longitude: entry.longitude!,
                    title: entry.title,
                    snippet: '${_sign(entry)}$compact',
                    signedAmount: entry.signedAmount,
                    photoPath: entry.photoPaths.isNotEmpty
                        ? entry.photoPaths.first
                        : null,
                    icon: context.categoryIcon(entry.category),
                    color: isIncome
                        ? AppColors.incomeFor(context)
                        : context.categoryColor(entry.category),
                    onTap: () => openEntryDetail(entry),
                  );
                },
              )
              .toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  CashFlowMapView(
                    markers: markers,
                    height: constraints.maxHeight,
                    interactive: true,
                    enableClustering: true,
                    focusUserCity: true,
                    borderRadius: BorderRadius.zero,
                    overlayBadgeText: _visibleBounds == null
                        ? '${geoEntries.length} giao dịch có vị trí • Bấm ghim để xem'
                        : '${visibleGeoEntries.length}/${geoEntries.length} giao dịch trong vùng • Bấm ghim để xem',
                    onViewportChanged: (bounds) {
                      if (!mounted || _visibleBounds == bounds) return;
                      setState(() => _visibleBounds = bounds);
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: AppSpacing.sm,
                    child: SafeArea(
                      top: false,
                      child: visibleGeoEntries.isEmpty
                          ? Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surface.withValues(alpha: 0.94),
                                  borderRadius: AppRadius.chip,
                                ),
                                child: Text(
                                  'Không có giao dịch trong vùng đang xem',
                                  style: Theme.of(context).textTheme.labelMedium,
                                ),
                              ),
                            )
                          : SizedBox(
                              height: 86,
                              child: ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                scrollDirection: Axis.horizontal,
                                itemCount: visibleGeoEntries.length,
                                separatorBuilder: (_, _) => const SizedBox(
                                  width: AppSpacing.xs + 2,
                                ),
                                itemBuilder: (context, index) {
                                  final entry = visibleGeoEntries[index];
                            return _GeoEntryCard(
                              entry: entry,
                              onTap: () => openEntryDetail(entry),
                            );
                          },
                        ),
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
}

class _GeoEntryCard extends StatelessWidget {
  const _GeoEntryCard({
    required this.entry,
    required this.onTap,
  });

  final CashEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final amountColor = switch (entry.type) {
      CashEntryType.income => AppColors.incomeFor(context),
      CashEntryType.expense => AppColors.expenseFor(context),
      CashEntryType.transfer => scheme.primary,
    };
    final photoPath = entry.photoPaths.isNotEmpty ? entry.photoPaths.first : null;
    final hasRealPhoto = photoPath != null &&
        !kIsWeb &&
        !photoPath.startsWith('receipt_') &&
        File(photoPath).existsSync();

    return Material(
      color: scheme.surface.withValues(alpha: 0.96),
      borderRadius: AppRadius.card,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          width: 228,
          padding: const EdgeInsets.all(AppSpacing.xs + 2),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(
              color: isLight
                  ? AppColors.lightCardBorder
                  : AppColors.darkCardBorder,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: hasRealPhoto
                      ? Image.file(File(photoPath), fit: BoxFit.cover)
                      : WalletAvatar(
                          walletName: entry.walletName,
                          size: 56,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_sign(entry)}${CurrencyFormatter.formatVnd(entry.amount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: amountColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            entry.locationName ??
                                AppColors.categoryLabel(entry.category),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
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
}

String _sign(CashEntry entry) => switch (entry.type) {
  CashEntryType.income => '+',
  CashEntryType.expense => '-',
  CashEntryType.transfer => '⇄ ',
};
