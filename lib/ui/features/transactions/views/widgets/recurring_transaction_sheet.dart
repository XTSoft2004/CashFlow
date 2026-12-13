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
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calculator_keypad.dart';

/// Dedicated modal bottom sheet for creating or editing a recurring schedule.
class RecurringTransactionSheet extends StatefulWidget {
  const RecurringTransactionSheet({
    super.key,
    required this.templateService,
    this.categoryTagRepository,
    this.initialTemplate,
    this.onRecordFirstEntry,
  });

  final TemplateService? templateService;
  final CategoryTagRepository? categoryTagRepository;
  final TransactionTemplate? initialTemplate;
  final Future<void> Function(CashEntry entry)? onRecordFirstEntry;

  @override
  State<RecurringTransactionSheet> createState() =>
      _RecurringTransactionSheetState();
}

class _RecurringTransactionSheetState extends State<RecurringTransactionSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  static final Listenable _noopListenable = ChangeNotifier();

  late CashEntryType _type;
  late String _category;
  late String _wallet;
  late RecurringFrequency _frequency;
  late int _weekday;
  late int _dayOfMonth;
  late int _monthOfYear;
  late TimeOfDay _time;
  bool _recordNow = false;
  bool _showCalculator = false;
  String? _validationError;

  static const _quickAmounts = [
    (label: '50k', value: 50000),
    (label: '100k', value: 100000),
    (label: '200k', value: 200000),
    (label: '500k', value: 500000),
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.initialTemplate;
    final now = DateTime.now();
    _amountController = TextEditingController(
      text: t != null
          ? CurrencyFormatter.formatThousands(t.amount, separator: '.')
          : '',
    );
    _titleController = TextEditingController(text: t?.title ?? '');
    _noteController = TextEditingController(text: t?.note ?? '');
    _type = t?.type ?? CashEntryType.expense;
    _category = t?.category ?? 'Food';
    _wallet = t?.walletName ?? 'Tiền mặt';
    _frequency = t?.frequency ?? RecurringFrequency.monthly;
    _weekday = t?.weekday ?? now.weekday;
    _dayOfMonth = t?.dayOfMonth ?? now.day;
    _monthOfYear = t?.monthOfYear ?? now.month;
    _time = TimeOfDay(hour: t?.hour ?? 0, minute: t?.minute ?? 0);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _evaluateCalculator() {
    final evaluated = CurrencyFormatter.evaluateExpression(_amountController.text);
    setState(() {
      if (evaluated != null && evaluated > 0) {
        _amountController.text = CurrencyFormatter.formatThousands(
          evaluated,
          separator: '.',
        );
      }
      _showCalculator = false;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  Future<void> _pickMonthDay() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chọn ngày trong tháng',
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(1),
                    child: const Text('Đầu tháng'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(31),
                    child: const Text('Cuối tháng'),
                  ),
                ],
              ),
              const AppGap.xs(),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 31,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                itemBuilder: (_, idx) {
                  final day = idx + 1;
                  final selected = _dayOfMonth == day;
                  final scheme = Theme.of(ctx).colorScheme;
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () => Navigator.of(ctx).pop(day),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primary
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: 0.6,
                              ),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        '$day',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          color: selected ? scheme.onPrimary : scheme.onSurface,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _dayOfMonth = picked);
    }
  }

  Future<void> _pickYearDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        now.year,
        _monthOfYear,
        _dayOfMonth.clamp(1, 28),
      ),
      firstDate: DateTime(now.year, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _monthOfYear = picked.month;
        _dayOfMonth = picked.day;
      });
    }
  }

  TransactionTemplate _buildSchedule({
    required String id,
    required String title,
    required int amount,
    required String? note,
    required DateTime now,
  }) {
    final base = TransactionTemplate(
      id: id,
      title: title,
      amount: amount,
      type: _type,
      category: _category,
      walletName: _wallet,
      note: note,
      isRecurring: true,
      frequency: _frequency,
      weekday: _frequency == RecurringFrequency.weekly ? _weekday : null,
      dayOfMonth:
          _frequency == RecurringFrequency.monthly ||
              _frequency == RecurringFrequency.yearly
          ? _dayOfMonth
          : null,
      monthOfYear:
          _frequency == RecurringFrequency.yearly ? _monthOfYear : null,
      hour: _time.hour,
      minute: _time.minute,
      lastRunAt: _recordNow ? now : widget.initialTemplate?.lastRunAt,
    );
    return base.copyWith(nextRunAt: base.nextAfter(now));
  }

  Future<void> _submit() async {
    final evaluated = CurrencyFormatter.evaluateExpression(_amountController.text);
    final amount =
        evaluated ??
        int.tryParse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    if (amount <= 0) {
      setState(() => _validationError = 'Vui lòng nhập số tiền hợp lệ');
      return;
    }

    final rawTitle = _titleController.text.trim();
    final title = rawTitle.isEmpty
        ? AppColors.categoryLabel(_category)
        : rawTitle;
    final note = _noteController.text.trim().isEmpty
        ? null
        : _noteController.text.trim();
    final now = DateTime.now();
    final existing = widget.initialTemplate;
    final schedule = _buildSchedule(
      id: existing?.id ?? 'tpl-${now.microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      note: note,
      now: now,
    );

    await widget.templateService?.saveTemplate(schedule);
    if (existing == null && _recordNow && widget.onRecordFirstEntry != null) {
      await widget.onRecordFirstEntry!(
        CashEntry(
          id: 'rec-first-${now.microsecondsSinceEpoch}',
          title: title,
          amount: amount,
          type: _type,
          category: _category,
          occurredAt: now,
          walletName: _wallet,
          note: note ?? 'Giao dịch định kỳ (${_frequency.label})',
          source: CashEntrySource.manual,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialTemplate != null;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final borderColor = AppColors.borderFor(context);
    final softBg = isLight
        ? AppColors.lightSoftSurface
        : AppColors.darkSoftSurface;
    final activeTypeColor = _type == CashEntryType.income
        ? AppColors.incomeFor(context)
        : AppColors.expenseFor(context);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.9,
      child: Column(
        children: [
          CashFlowSheetHeader(
            title: isEditing
                ? 'Sửa giao dịch định kỳ'
                : 'Tạo giao dịch định kỳ',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs + 2,
                AppSpacing.md,
                AppSpacing.md,
              ),
              children: [
                // 1. Type, Amount & Title
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: softBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            _TypeTab(
                              label: 'Chi tiêu',
                              icon: LucideIcons.arrowUpRight,
                              selected: _type == CashEntryType.expense,
                              activeColor: AppColors.expenseFor(context),
                              onTap: () => setState(
                                () => _type = CashEntryType.expense,
                              ),
                            ),
                            _TypeTab(
                              label: 'Thu nhập',
                              icon: LucideIcons.arrowDownLeft,
                              selected: _type == CashEntryType.income,
                              activeColor: AppColors.incomeFor(context),
                              onTap: () => setState(() {
                                _type = CashEntryType.income;
                                _category = 'Salary';
                              }),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                      TextField(
                        controller: _amountController,
                        readOnly: true,
                        showCursor: true,
                        onTap: () => setState(() => _showCalculator = true),
                        style: textTheme.headlineSmall?.copyWith(
                          color: activeTypeColor,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: InputDecoration(
                          hintText: '0',
                          filled: true,
                          fillColor: softBg,
                          suffixIcon: IconButton(
                            tooltip: 'Bàn phím tính tiền',
                            onPressed: () => setState(
                              () => _showCalculator = !_showCalculator,
                            ),
                            icon: Icon(
                              LucideIcons.calculator,
                              color: scheme.primary,
                            ),
                          ),
                          suffixText: '₫',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const AppGap.xs(),
                      Wrap(
                        spacing: 6,
                        children: _quickAmounts.map((q) {
                          return ActionChip(
                            label: Text(q.label),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() {
                              _amountController.text =
                                  CurrencyFormatter.formatThousands(
                                    q.value,
                                    separator: '.',
                                  );
                              _validationError = null;
                            }),
                          );
                        }).toList(),
                      ),
                      const AppGap.xs(),
                      TextField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          hintText: 'Tên khoản định kỳ (vd: Tiền nhà, Lương...)',
                          prefixIcon: const Icon(LucideIcons.penLine, size: 16),
                          filled: true,
                          fillColor: softBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const AppGap.sm(),

                // 2. Schedule Configuration Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.repeat,
                            size: 16,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Lịch tự động lặp',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const AppGap.sm(),
                      _buildFrequencyBar(context),
                      if (_frequency != RecurringFrequency.daily) ...[
                        const AppGap.xs(),
                        _buildDetailPicker(context),
                      ],
                      const AppGap.xs(),
                      _buildRowShell(
                        context,
                        icon: LucideIcons.clock,
                        label: 'Giờ tự ghi',
                        onTap: _pickTime,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
                              style: textTheme.labelLarge?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              LucideIcons.chevronRight,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                      const AppGap.xs(),
                      _buildNextRunBanner(context),
                      if (!isEditing) ...[
                        const AppGap.xs(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ghi nhận ngay khoản đầu tiên hôm nay',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            AppSwitch(
                              value: _recordNow,
                              onChanged: (v) => setState(() => _recordNow = v),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const AppGap.sm(),

                // 3. Category & Wallet Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Danh mục',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const AppGap.xs(),
                      AnimatedBuilder(
                        animation:
                            widget.categoryTagRepository ?? _noopListenable,
                        builder: (context, _) {
                          final categories =
                              widget.categoryTagRepository?.currentCategories ??
                              InMemoryCategoryTagRepository.defaultCategories;
                          return GridView.count(
                            padding: EdgeInsets.zero,
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 2.75,
                            children: categories.map((cat) {
                              final selected = _category == cat.key;
                              final color = Color(cat.colorValue);
                              return InkWell(
                                onTap: () =>
                                    setState(() => _category = cat.key),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                                child: AnimatedContainer(
                                  duration: AppDurations.fast,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? color.withValues(alpha: 0.14)
                                        : softBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? color
                                          : Colors.transparent,
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        AppIconCatalog.assetFor(cat.iconKey) ??
                                            'assets/icons/tag.png',
                                        width: 16,
                                        height: 16,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, _, _) => Icon(
                                          AppIconCatalog.iconFor(cat.iconKey),
                                          size: 14,
                                          color: color,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          cat.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.labelSmall?.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selected
                                                ? color
                                                : scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const AppGap.sm(),
                      Text(
                        'Ví / Tài khoản',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const AppGap.xs(),
                      AnimatedBuilder(
                        animation:
                            widget.categoryTagRepository ?? _noopListenable,
                        builder: (context, _) {
                          final wallets =
                              widget.categoryTagRepository?.currentWallets ??
                              InMemoryCategoryTagRepository.defaultWallets;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: wallets.map((w) {
                              final selected = _wallet == w.name;
                              return InkWell(
                                onTap: () => setState(() => _wallet = w.name),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: AnimatedContainer(
                                  duration: AppDurations.fast,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs + 2,
                                    vertical: AppSpacing.xxs + 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.primary.withValues(
                                            alpha: isLight ? 0.12 : 0.22,
                                          )
                                        : softBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? scheme.primary
                                          : borderColor,
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      WalletAvatar(
                                        walletName: w.name,
                                        iconKey: w.iconKey,
                                        color: Color(w.colorValue),
                                        size: 24,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        w.name,
                                        style: textTheme.labelMedium?.copyWith(
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: selected
                                              ? scheme.primary
                                              : scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const AppGap.sm(),

                // 4. Optional Note
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.stickyNote,
                            size: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Ghi chú',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const AppGap.xs(),
                      TextField(
                        controller: _noteController,
                        minLines: 3,
                        maxLines: 3,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: InputDecoration(
                          hintText: 'Nhập ghi chú (không bắt buộc)...',
                          filled: true,
                          fillColor: softBg,
                          contentPadding: const EdgeInsets.all(AppSpacing.sm),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_showCalculator)
            CalculatorKeypad(
              expression: _amountController.text,
              onExpressionChanged: (next) => setState(() {
                _amountController.text = next;
                _validationError = null;
              }),
              onDone: _evaluateCalculator,
            ),
          Container(
            decoration: BoxDecoration(
              color: isLight ? AppColors.lightCard : AppColors.darkCard,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs + 2,
                  AppSpacing.md,
                  MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xs + 2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_validationError != null) ...[
                      Text(
                        _validationError!,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.expenseFor(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const AppGap.xxs(),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.check_rounded),
                        label: Text(
                          isEditing
                              ? 'Cập nhật lịch định kỳ'
                              : 'Lưu giao dịch định kỳ',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrequencyBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final trackBg = isLight
        ? AppColors.lightSoftSurface
        : AppColors.darkSoftSurface;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: RecurringFrequency.values.map((f) {
          final selected = _frequency == f;
          final shortLabel = switch (f) {
            RecurringFrequency.daily => 'Ngày',
            RecurringFrequency.weekly => 'Tuần',
            RecurringFrequency.monthly => 'Tháng',
            RecurringFrequency.yearly => 'Năm',
          };
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onTap: () => setState(() => _frequency = f),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? (isLight ? Colors.white : AppColors.darkCard)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  boxShadow: selected ? AppShadows.subtle(isLight) : null,
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shortLabel,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRowShell(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: isLight
              ? AppColors.lightSoftSurface
              : AppColors.darkSoftSurface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: scheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailPicker(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    switch (_frequency) {
      case RecurringFrequency.daily:
        return const SizedBox.shrink();
      case RecurringFrequency.weekly:
        const weekdays = [
          (1, 'T2'),
          (2, 'T3'),
          (3, 'T4'),
          (4, 'T5'),
          (5, 'T6'),
          (6, 'T7'),
          (7, 'CN'),
        ];
        return Row(
          children: weekdays.map((entry) {
            final selected = _weekday == entry.$1;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: entry.$1 < 7 ? 4 : 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => setState(() => _weekday = entry.$1),
                  child: AnimatedContainer(
                    duration: AppDurations.fast,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary
                          : (isLight
                                ? AppColors.lightSoftSurface
                                : AppColors.darkSoftSurface),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      entry.$2,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected
                            ? scheme.onPrimary
                            : scheme.onSurface,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      case RecurringFrequency.monthly:
        final dayText = _dayOfMonth == 31
            ? 'Ngày 31 (Cuối tháng)'
            : 'Ngày $_dayOfMonth';
        return _buildRowShell(
          context,
          icon: LucideIcons.calendar,
          label: 'Ngày lặp hằng tháng',
          onTap: _pickMonthDay,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dayText,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronRight,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        );
      case RecurringFrequency.yearly:
        final dateText =
            '${_dayOfMonth.toString().padLeft(2, '0')} tháng ${_monthOfYear.toString().padLeft(2, '0')}';
        return _buildRowShell(
          context,
          icon: LucideIcons.calendarDays,
          label: 'Ngày lặp hằng năm',
          onTap: _pickYearDate,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dateText,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronRight,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        );
    }
  }

  Widget _buildNextRunBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final preview = _buildSchedule(
      id: 'preview',
      title: '',
      amount: 0,
      note: null,
      now: now,
    );
    final next = preview.nextRunAt ?? now;
    const wdNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final wd = wdNames[(next.weekday - 1).clamp(0, 6)];
    final dd = next.day.toString().padLeft(2, '0');
    final mm = next.month.toString().padLeft(2, '0');
    final hh = next.hour.toString().padLeft(2, '0');
    final min = next.minute.toString().padLeft(2, '0');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.calendarClock, size: 14, color: scheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Lần lặp tiếp theo: $wd, $dd/$mm/${next.year} · $hh:$min',
              style: textTheme.labelSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (isLight ? Colors.white : AppColors.darkCard)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            boxShadow: selected ? AppShadows.subtle(isLight) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? activeColor : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
