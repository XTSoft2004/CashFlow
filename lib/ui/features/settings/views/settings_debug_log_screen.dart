import 'package:cash_flow/core/logging/debug_log_service.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class SettingsDebugLogScreen extends StatefulWidget {
  const SettingsDebugLogScreen({super.key});

  @override
  State<SettingsDebugLogScreen> createState() => _SettingsDebugLogScreenState();
}

class _SettingsDebugLogScreenState extends State<SettingsDebugLogScreen> {
  DebugLogLevel? _filterLevel;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _copyAll() async {
    final text = DebugLogService.instance.exportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép toàn bộ debug log (kèm thông tin hệ thống).'),
      ),
    );
  }

  Future<void> _copyEntry(DebugLogEntry entry) async {
    await Clipboard.setData(ClipboardData(text: entry.formatDetail()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép chi tiết log.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Log'),
        actions: [
          IconButton(
            tooltip: 'Sao chép tất cả',
            icon: const Icon(LucideIcons.copy),
            onPressed: _copyAll,
          ),
          IconButton(
            tooltip: 'Xóa log',
            icon: const Icon(LucideIcons.trash2),
            onPressed: () {
              DebugLogService.instance.clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã xóa toàn bộ debug log.')),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm theo tag, nội dung, lỗi...',
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              onChanged: (value) =>
                  setState(() => _searchQuery = value.trim().toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Tất cả'),
                  selected: _filterLevel == null,
                  onSelected: (_) => setState(() => _filterLevel = null),
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Lỗi'),
                  selected: _filterLevel == DebugLogLevel.error,
                  onSelected: (_) =>
                      setState(() => _filterLevel = DebugLogLevel.error),
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Cảnh báo'),
                  selected: _filterLevel == DebugLogLevel.warn,
                  onSelected: (_) =>
                      setState(() => _filterLevel = DebugLogLevel.warn),
                ),
                const SizedBox(width: AppSpacing.xs),
                FilterChip(
                  label: const Text('Thông tin'),
                  selected: _filterLevel == DebugLogLevel.info,
                  onSelected: (_) =>
                      setState(() => _filterLevel = DebugLogLevel.info),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListenableBuilder(
              listenable: DebugLogService.instance,
              builder: (context, _) {
                final all = DebugLogService.instance.entries;
                final filtered = all.where((e) {
                  if (_filterLevel != null && e.level != _filterLevel) {
                    return false;
                  }
                  if (_searchQuery.isNotEmpty) {
                    final haystack =
                        '${e.tag} ${e.message} ${e.error ?? ''} ${e.stackTrace ?? ''}'
                            .toLowerCase();
                    if (!haystack.contains(_searchQuery)) return false;
                  }
                  return true;
                }).toList();
                final reversed = filtered.reversed.toList(growable: false);

                if (reversed.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Chưa có nhật ký nào.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  itemCount: reversed.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final entry = reversed[index];
                    return _DebugLogItemCard(
                      entry: entry,
                      onCopy: () => _copyEntry(entry),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DebugLogItemCard extends StatelessWidget {
  const _DebugLogItemCard({required this.entry, required this.onCopy});

  final DebugLogEntry entry;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = switch (entry.level) {
      DebugLogLevel.error => scheme.error,
      DebugLogLevel.warn => scheme.tertiary,
      DebugLogLevel.info => scheme.primary,
    };

    final hasDetails =
        (entry.error != null && entry.error!.isNotEmpty) ||
        (entry.stackTrace != null && entry.stackTrace!.isNotEmpty);

    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        leading: Icon(
          switch (entry.level) {
            DebugLogLevel.error => LucideIcons.circleAlert,
            DebugLogLevel.warn => LucideIcons.triangleAlert,
            DebugLogLevel.info => LucideIcons.info,
          },
          size: 18,
          color: color,
        ),
        title: Text(
          '[${entry.formattedTime}] [${entry.tag}]',
          style: textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          entry.message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
        ),
        trailing: IconButton(
          tooltip: 'Sao chép dòng này',
          icon: const Icon(LucideIcons.copy, size: 16),
          onPressed: onCopy,
        ),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: SelectableText(
              hasDetails ? entry.formatDetail() : entry.formatLine(),
              style: textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
