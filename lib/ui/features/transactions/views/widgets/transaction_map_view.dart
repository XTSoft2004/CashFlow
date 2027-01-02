import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/location_clusterer.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';

/// Interactive cluster map showing geo-tagged transactions via shared [CashFlowMapView].
class TransactionMapView extends StatelessWidget {
  const TransactionMapView({
    super.key,
    required this.clusters,
    required this.clusterRadiusKm,
    required this.onClusterRadiusChanged,
    required this.onDeleteEntry,
  });

  final List<LocationCluster> clusters;
  final double clusterRadiusKm;
  final ValueChanged<double> onClusterRadiusChanged;
  final ValueChanged<String> onDeleteEntry;

  @override
  Widget build(BuildContext context) {
    if (clusters.isEmpty) {
      return const EmptyState(
        pose: OcPose.emptyMap,
        title: 'Chưa có giao dịch gắn vị trí',
        subtitle: 'Bật GPS khi thêm giao dịch để xem bản đồ chi tiêu.',
      );
    }

    final markers = clusters
        .map(
          (cluster) => CashFlowMapMarker(
            id: '${cluster.latitude}_${cluster.longitude}',
            latitude: cluster.latitude,
            longitude: cluster.longitude,
            title: cluster.displayLabel,
            count: cluster.count,
            photoPath: cluster.entries
                .expand((e) => e.photoPaths)
                .firstWhere(
                  (p) => p.isNotEmpty && !p.startsWith('receipt_'),
                  orElse: () => '',
                ),
            snippet:
                '${cluster.count} giao dịch · ${CurrencyFormatter.formatVnd(cluster.totalExpense)}',
            onTap: () => _showClusterSheet(context, cluster),
          ),
        )
        .toList();

    return ListView(
      padding: AppSpacing.pagePadding,
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: CashFlowMapView(
            markers: markers,
            height: 400,
            interactive: true,
            overlayBadgeText:
                '${clusters.length} cụm vị trí • Bấm ghim để xem',
          ),
        ),
        const AppGap.sm(),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.radar, size: 18),
                  const AppGap.xs(),
                  Expanded(
                    child: Text(
                      'Bán kính gom cụm: ${clusterRadiusKm.toStringAsFixed(1)} km',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              Slider(
                value: clusterRadiusKm.clamp(0.5, 5.0),
                min: 0.5,
                max: 5.0,
                divisions: 9,
                semanticFormatterCallback: (v) => '${v.toStringAsFixed(1)} km',
                onChanged: onClusterRadiusChanged,
              ),
            ],
          ),
        ),
        const AppGap.md(),
        Text(
          'Danh sách cụm vị trí (${clusters.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const AppGap.xs(),
        ...clusters.map(
          (cluster) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: AppCard(
              onTap: () => _showClusterSheet(context, cluster),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Text('${cluster.count}'),
                  ),
                  const AppGap.sm(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cluster.displayLabel,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          'Chi tiêu: ${CurrencyFormatter.formatVnd(cluster.totalExpense)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.expenseFor(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showClusterSheet(BuildContext context, LocationCluster cluster) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${cluster.displayLabel} (${cluster.count} giao dịch)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const AppGap.sm(),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: cluster.entries.length,
                  separatorBuilder: (_, _) => const AppGap.xs(),
                  itemBuilder: (_, idx) {
                    final entry = cluster.entries[idx];
                    return CashEntryListItem(
                      key: ValueKey(entry.id),
                      entry: entry,
                      onDelete: () {
                        onDeleteEntry(entry.id);
                        Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
