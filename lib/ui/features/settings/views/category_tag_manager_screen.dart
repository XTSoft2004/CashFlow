import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/theme/bank_catalog.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';

enum CategoryTagManagerMode { category, tag, wallet }

/// Full CRUD screen for managing custom Categories, Tags, or Wallets/Banks.
class CategoryTagManagerScreen extends StatelessWidget {
  const CategoryTagManagerScreen({
    super.key,
    required this.mode,
    required this.repository,
    this.analyticsViewModel,
  });

  final CategoryTagManagerMode mode;
  final CategoryTagRepository repository;
  final AnalyticsViewModel? analyticsViewModel;

  bool get _isCategory => mode == CategoryTagManagerMode.category;
  bool get _isWallet => mode == CategoryTagManagerMode.wallet;

  String get _title => switch (mode) {
    CategoryTagManagerMode.category => 'Quản lý danh mục',
    CategoryTagManagerMode.tag => 'Quản lý Tag',
    CategoryTagManagerMode.wallet => 'Quản lý Ví & Ngân hàng',
  };

  void _openEditor(
    BuildContext context, {
    CategoryItem? category,
    TagItem? tag,
    WalletItem? wallet,
  }) {
    final existingBudget = (mode == CategoryTagManagerMode.category &&
            category != null &&
            analyticsViewModel != null)
        ? analyticsViewModel!.state.budgets
            .where((b) => b.category == category.key)
            .firstOrNull
        : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => _CategoryTagEditorSheet(
        mode: mode,
        initialName: category?.name ?? tag?.name ?? wallet?.name ?? '',
        initialIconKey:
            category?.iconKey ??
            tag?.iconKey ??
            wallet?.iconKey ??
            (_isWallet ? 'creditCard' : 'utensils'),
        initialColorValue:
            category?.colorValue ??
            wallet?.colorValue ??
            AppIconCatalog.paletteColorValues.first,
        initialLimitAmount: existingBudget?.limitAmount ?? 0,
        onSave: (name, iconKey, colorValue, limitAmount) {
          final nowId = DateTime.now().microsecondsSinceEpoch.toString();
          switch (mode) {
            case CategoryTagManagerMode.category:
              if (category != null) {
                repository.updateCategory(
                  category.copyWith(
                    name: name,
                    iconKey: iconKey,
                    colorValue: colorValue,
                  ),
                );
              } else {
                repository.addCategory(
                  CategoryItem(
                    id: 'cat-$nowId',
                    key: name,
                    name: name,
                    iconKey: iconKey,
                    colorValue: colorValue,
                  ),
                );
              }
              if (analyticsViewModel != null) {
                final catKey = category?.key ?? name;
                final budgetId =
                    existingBudget?.id ?? 'budget-${catKey.toLowerCase()}';
                if (limitAmount > 0) {
                  analyticsViewModel!.saveBudget(
                    BudgetLimit(
                      id: budgetId,
                      category: catKey,
                      limitAmount: limitAmount,
                    ),
                  );
                } else {
                  analyticsViewModel!.deleteBudget(budgetId);
                }
              }
            case CategoryTagManagerMode.tag:
              if (tag != null) {
                repository.updateTag(
                  tag.copyWith(name: name, iconKey: iconKey),
                );
              } else {
                repository.addTag(
                  TagItem(id: 'tag-$nowId', name: name, iconKey: iconKey),
                );
              }
            case CategoryTagManagerMode.wallet:
              if (wallet != null) {
                repository.updateWallet(
                  wallet.copyWith(
                    name: name,
                    iconKey: iconKey,
                    colorValue: colorValue,
                  ),
                );
              } else {
                repository.addWallet(
                  WalletItem(
                    id: 'wallet-$nowId',
                    name: name,
                    iconKey: iconKey,
                    colorValue: colorValue,
                  ),
                );
              }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CashFlowHeader(
        title: _title,
        subtitle: 'Thêm, sửa, xóa và chọn biểu tượng',
        showBackButton: true,
        actions: [
          CashFlowHeaderAction(
            icon: Icons.add_rounded,
            tooltip: 'Thêm mới',
            highlighted: true,
            onPressed: () => _openEditor(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: repository,
        builder: (context, _) {
          if (_isWallet) {
            final wallets = repository.currentWallets;
            if (wallets.isEmpty) {
              return EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Chưa có ví / ngân hàng nào',
                action: FilledButton(
                  onPressed: () => _openEditor(context),
                  child: const Text('Thêm ví / ngân hàng'),
                ),
              );
            }
            return ListView.separated(
              padding: AppSpacing.pagePadding,
              itemCount: wallets.length,
              separatorBuilder: (_, _) => const AppGap.xs(),
              itemBuilder: (context, idx) {
                final item = wallets[idx];
                final color = Color(item.colorValue);
                return AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs + 2,
                  ),
                  child: Row(
                    children: [
                      WalletAvatar(
                        walletName: item.name,
                        iconKey: item.iconKey,
                        color: color,
                        size: 40,
                      ),
                      const AppGap.sm(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  BankNotificationParser.supportsAutoSync(
                                        item.name,
                                      )
                                      ? Icons.bolt_rounded
                                      : Icons.edit_note_rounded,
                                  size: 14,
                                  color:
                                      BankNotificationParser.supportsAutoSync(
                                        item.name,
                                      )
                                      ? AppColors.incomeFor(context)
                                      : Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    BankNotificationParser.supportsAutoSync(
                                          item.name,
                                        )
                                        ? 'Hỗ trợ Auto-Sync thông báo'
                                        : 'Chỉ nhập thủ công',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color:
                                              BankNotificationParser.supportsAutoSync(
                                                item.name,
                                              )
                                              ? AppColors.incomeFor(context)
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sửa',
                        onPressed: () => _openEditor(context, wallet: item),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Xóa',
                        onPressed: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Xóa ví / ngân hàng?',
                            message:
                                'Bạn có chắc muốn xóa ví "${item.name}" khỏi danh sách?',
                          );
                          if (ok) {
                            await repository.deleteWallet(item.id);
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
          }

          if (_isCategory) {
            final items = repository.currentCategories;
            if (items.isEmpty) {
              return EmptyState(
                icon: Icons.category_outlined,
                title: 'Chưa có danh mục nào',
                action: FilledButton(
                  onPressed: () => _openEditor(context),
                  child: const Text('Thêm danh mục'),
                ),
              );
            }
            return ListView.separated(
              padding: AppSpacing.pagePadding,
              itemCount: items.length,
              separatorBuilder: (_, _) => const AppGap.xs(),
              itemBuilder: (context, idx) {
                final item = items[idx];
                final color = Color(item.colorValue);
                return AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs + 2,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(
                          AppIconCatalog.iconFor(item.iconKey),
                          color: color,
                          size: 20,
                        ),
                      ),
                      const AppGap.sm(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (analyticsViewModel != null)
                              ListenableBuilder(
                                listenable: analyticsViewModel!,
                                builder: (context, _) {
                                  final budget = analyticsViewModel!
                                      .state
                                      .budgets
                                      .where((b) => b.category == item.key)
                                      .firstOrNull;
                                  return Text(
                                    budget != null
                                        ? 'Hạn mức: ${CurrencyFormatter.formatVnd(budget.limitAmount)} / tháng'
                                        : 'Không có hạn mức',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: budget != null
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                          fontWeight: budget != null
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                        ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sửa',
                        onPressed: () =>
                            _openEditor(context, category: item),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Xóa',
                        onPressed: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Xóa danh mục?',
                            message:
                                'Bạn có chắc muốn xóa danh mục "${item.name}" (bao gồm hạn mức nếu có)?',
                          );
                          if (!ok) return;
                          await repository.deleteCategory(item.id);
                          final budget = analyticsViewModel?.state.budgets
                              .where((b) => b.category == item.key)
                              .firstOrNull;
                          if (budget != null) {
                            await analyticsViewModel?.deleteBudget(budget.id);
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
          }

          final tags = repository.currentTags;
          if (tags.isEmpty) {
            return EmptyState(
              icon: Icons.label_outline,
              title: 'Chưa có Tag nào',
              action: FilledButton(
                onPressed: () => _openEditor(context),
                child: const Text('Thêm Tag'),
              ),
            );
          }
          return ListView.separated(
            padding: AppSpacing.pagePadding,
            itemCount: tags.length,
            separatorBuilder: (_, _) => const AppGap.xs(),
            itemBuilder: (context, idx) {
              final item = tags[idx];
              final primary = Theme.of(context).colorScheme.primary;
              return AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs + 2,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        AppIconCatalog.iconFor(item.iconKey),
                        color: primary,
                        size: 20,
                      ),
                    ),
                    const AppGap.sm(),
                    Expanded(
                      child: Text(
                        '#${item.name}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sửa',
                      onPressed: () => _openEditor(context, tag: item),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                    IconButton(
                      tooltip: 'Xóa',
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Xóa Tag?',
                          message: 'Bạn có chắc muốn xóa Tag "#${item.name}"?',
                        );
                        if (ok) {
                          await repository.deleteTag(item.id);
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

class _CategoryTagEditorSheet extends StatefulWidget {
  const _CategoryTagEditorSheet({
    required this.mode,
    required this.initialName,
    required this.initialIconKey,
    required this.initialColorValue,
    required this.initialLimitAmount,
    required this.onSave,
  });

  final CategoryTagManagerMode mode;
  final String initialName;
  final String initialIconKey;
  final int initialColorValue;
  final int initialLimitAmount;
  final void Function(
    String name,
    String iconKey,
    int colorValue,
    int limitAmount,
  ) onSave;

  @override
  State<_CategoryTagEditorSheet> createState() =>
      _CategoryTagEditorSheetState();
}

class _CategoryTagEditorSheetState extends State<_CategoryTagEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _bankSearchController;
  late final TextEditingController _limitController;
  late String _iconKey;
  late int _colorValue;
  String _bankQuery = '';
  bool _onlyAutoSyncBanks = false;

  bool get _hasColor => widget.mode == CategoryTagManagerMode.category;
  bool get _hasIconPicker => widget.mode != CategoryTagManagerMode.wallet;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _bankSearchController = TextEditingController();
    _limitController = TextEditingController(
      text: widget.initialLimitAmount > 0
          ? CurrencyFormatter.formatThousands(widget.initialLimitAmount)
          : '0',
    );
    _iconKey = widget.initialIconKey;
    _colorValue = widget.initialColorValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bankSearchController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final limit = CurrencyFormatter.parseVnd(_limitController.text) ?? 0;
    widget.onSave(name, _iconKey, _colorValue, limit);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selectedColor = _hasColor ? Color(_colorValue) : scheme.primary;
    final isNew = widget.initialName.isEmpty;
    final sheetTitle = switch (widget.mode) {
      CategoryTagManagerMode.category =>
        isNew ? 'Thêm danh mục mới' : 'Sửa danh mục',
      CategoryTagManagerMode.tag => isNew ? 'Thêm Tag mới' : 'Sửa Tag',
      CategoryTagManagerMode.wallet =>
        isNew ? 'Thêm Ví / Ngân hàng' : 'Sửa Ví / Ngân hàng',
    };
    final hint = switch (widget.mode) {
      CategoryTagManagerMode.category => 'Tên danh mục (vd: Cà phê, Thú cưng)',
      CategoryTagManagerMode.tag => 'Tên Tag (vd: du lịch, cuối tuần)',
      CategoryTagManagerMode.wallet => 'Tên ví / ngân hàng (vd: BIDV, ACB)',
    };

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CashFlowSheetHeader(title: sheetTitle),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            if (widget.mode == CategoryTagManagerMode.wallet && isNew) ...[
              const AppGap.xs(),
              Builder(
                builder: (context) {
                  final autoSyncCount = BankCatalog.banks
                      .where(
                        (b) =>
                            BankNotificationParser.supportsAutoSync(b.shortName),
                      )
                      .length;
                  return Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        label: Text('Tất cả (${BankCatalog.banks.length})'),
                        selected: !_onlyAutoSyncBanks,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _onlyAutoSyncBanks = false),
                      ),
                      ChoiceChip(
                        avatar: Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: _onlyAutoSyncBanks
                              ? scheme.onPrimaryContainer
                              : AppColors.incomeFor(context),
                        ),
                        label: Text('Auto-Sync ($autoSyncCount)'),
                        selected: _onlyAutoSyncBanks,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _onlyAutoSyncBanks = true),
                      ),
                    ],
                  );
                },
              ),
              const AppGap.xs(),
              TextField(
                controller: _bankSearchController,
                onChanged: (v) => setState(() => _bankQuery = v.trim()),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Tìm nhanh ngân hàng (vd: VCB, BIDV, MB...)',
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
              const AppGap.xs(),
              Builder(
                builder: (context) {
                  final q = _bankQuery.toLowerCase();
                  final filtered = BankCatalog.banks.where((b) {
                    final supports = BankNotificationParser.supportsAutoSync(
                      b.shortName,
                    );
                    if (_onlyAutoSyncBanks && !supports) return false;
                    if (q.isEmpty) return true;
                    return b.shortName.toLowerCase().contains(q) ||
                        b.code.toLowerCase().contains(q) ||
                        b.name.toLowerCase().contains(q);
                  }).toList()
                    ..sort((a, b) {
                      final sa = BankNotificationParser.supportsAutoSync(
                        a.shortName,
                      );
                      final sb = BankNotificationParser.supportsAutoSync(
                        b.shortName,
                      );
                      if (sa == sb) return 0;
                      return sa ? -1 : 1;
                    });
                  final gridHeight =
                      (MediaQuery.sizeOf(context).height * 0.46).clamp(216.0, 420.0);
                  return SizedBox(
                    height: gridHeight,
                    child: GridView.builder(
                      padding: const EdgeInsets.all(2),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.0,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, idx) {
                        final bank = filtered[idx];
                        final supportsSync =
                            BankNotificationParser.supportsAutoSync(
                              bank.shortName,
                            );
                        final selected =
                            _nameController.text.trim().toLowerCase() ==
                            bank.shortName.toLowerCase();
                        final isLight =
                            Theme.of(context).brightness == Brightness.light;
                        final tileBg = selected
                            ? scheme.primary.withValues(alpha: 0.1)
                            : (isLight
                                  ? AppColors.lightCard
                                  : AppColors.darkCard);
                        final tileBorder = selected
                            ? scheme.primary
                            : (isLight
                                  ? AppColors.lightCardBorder
                                  : AppColors.darkCardBorder);
                        return InkWell(
                          onTap: () => setState(() {
                            _nameController.text = bank.shortName;
                            _iconKey = 'creditCard';
                          }),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: tileBg,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: tileBorder,
                                width: selected ? 1.8 : 1,
                              ),
                              boxShadow: selected
                                  ? AppShadows.card(isLight)
                                  : AppShadows.subtle(isLight),
                            ),
                            child: Stack(
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(2),
                                        child: Image.asset(
                                          bank.assetPath,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      bank.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                if (supportsSync)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: AppColors.incomeFor(context)
                                            .withValues(alpha: 0.16),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.bolt_rounded,
                                        size: 11,
                                        color: AppColors.incomeFor(context),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
            const AppGap.sm(),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                prefixIcon: Icon(
                  AppIconCatalog.iconFor(_iconKey),
                  color: selectedColor,
                ),
              ),
            ),
            if (widget.mode == CategoryTagManagerMode.wallet)
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _nameController,
                builder: (context, value, _) {
                  final typed = value.text.trim();
                  if (typed.isEmpty) return const SizedBox.shrink();
                  final supported =
                      BankNotificationParser.supportsAutoSync(typed);
                  final statusColor = supported
                      ? AppColors.incomeFor(context)
                      : scheme.onSurfaceVariant;
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: supported
                            ? statusColor.withValues(alpha: 0.1)
                            : scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            supported
                                ? Icons.bolt_rounded
                                : Icons.edit_note_rounded,
                            size: 16,
                            color: statusColor,
                          ),
                          const AppGap.xs(),
                          Expanded(
                            child: Text(
                              supported
                                  ? 'Hỗ trợ tự động đọc biến động số dư'
                                  : 'Chỉ nhập thủ công (chưa hỗ trợ đọc thông báo)',
                              style: textTheme.labelSmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (widget.mode == CategoryTagManagerMode.category) ...[
              const AppGap.sm(),
              TextField(
                controller: _limitController,
                keyboardType: TextInputType.number,
                inputFormatters: const [VndThousandsInputFormatter()],
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Hạn mức tháng (VNĐ)',
                  hintText: '0 = không có hạn mức',
                  prefixIcon: Icon(Icons.speed_rounded, size: 18),
                  suffixText: '₫',
                ),
              ),
            ],
            if (_hasColor) ...[
              const AppGap.sm(),
              Text('Chọn màu sắc', style: textTheme.labelMedium),
              const AppGap.xs(),
              Wrap(
                spacing: AppSpacing.xs,
                children: AppIconCatalog.paletteColorValues.map((val) {
                  final isSelected = val == _colorValue;
                  return InkWell(
                    onTap: () => setState(() => _colorValue = val),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(val),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? scheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
            if (_hasIconPicker) ...[
              const AppGap.sm(),
              Text(
                'Chọn biểu tượng (${AppIconCatalog.entries.length} icon)',
                style: textTheme.labelMedium,
              ),
              const AppGap.xs(),
              SizedBox(
                height: 196,
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: AppIconCatalog.entries.length,
                  itemBuilder: (context, idx) {
                    final entry = AppIconCatalog.entries[idx];
                    final isSelected = entry.key == _iconKey;
                    final isLight =
                        Theme.of(context).brightness == Brightness.light;
                    return InkWell(
                      onTap: () => setState(() => _iconKey = entry.key),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? selectedColor.withValues(alpha: 0.14)
                              : (isLight
                                    ? AppColors.lightCard
                                    : AppColors.darkCard),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: isSelected
                                ? selectedColor
                                : (isLight
                                      ? AppColors.lightCardBorder
                                      : AppColors.darkCardBorder),
                            width: isSelected ? 1.8 : 1,
                          ),
                          boxShadow: AppShadows.subtle(isLight),
                        ),
                        child: Icon(
                          entry.icon,
                          size: 20,
                          color: isSelected
                              ? selectedColor
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const AppGap.md(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Lưu'),
              ),
            ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
