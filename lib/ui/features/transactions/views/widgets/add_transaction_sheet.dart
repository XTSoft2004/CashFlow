import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/reverse_geocoder.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calculator_keypad.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/molecules/app_segmented_control.dart';

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.onSave,
    this.categoryTagRepository,
    this.initialEntry,
    this.initialAmount,
    this.initialTitle,
    this.initialWallet,
    this.initialNote,
    this.initialSource = CashEntrySource.manual,
    this.initialType,
    this.initialCategory,
    this.templateService,
    this.learnedCategoryService,
    this.initialIsRecurring = false,
    this.saveLocation = true,
  });

  final ValueChanged<CashEntry> onSave;
  final CategoryTagRepository? categoryTagRepository;
  final CashEntry? initialEntry;
  final int? initialAmount;
  final String? initialTitle;
  final String? initialWallet;
  final String? initialNote;
  final CashEntrySource initialSource;
  final CashEntryType? initialType;
  final String? initialCategory;
  final TemplateService? templateService;
  final LearnedCategoryService? learnedCategoryService;
  final bool initialIsRecurring;

  /// Whether a new transaction starts with its location attached. An existing
  /// one keeps whatever it was saved with.
  final bool saveLocation;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _locationNameController;
  final ImagePicker _picker = ImagePicker();
  static final Listenable _noopListenable = ChangeNotifier();

  late CashEntryType _type;
  late String _category;
  late String _wallet;
  late Set<String> _selectedTags;
  late List<String> _photoPaths;
  late bool _attachLocation;
  double? _latitude;
  double? _longitude;
  bool _showCalculator = false;
  bool _isRecurring = false;
  RecurringFrequency _recurringFrequency = RecurringFrequency.monthly;
  late int _recurringWeekday;
  late int _recurringDayOfMonth;
  late int _recurringMonth;
  late TimeOfDay _recurringTime;
  bool _fetchingLocation = false;
  String? _locationError;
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
    final e = widget.initialEntry;
    _titleController = TextEditingController(
      text: e?.title ?? widget.initialTitle ?? '',
    );
    final initialAmountValue = e?.amount ?? widget.initialAmount;
    _amountController = TextEditingController(
      text: initialAmountValue != null
          ? CurrencyFormatter.formatThousands(initialAmountValue, separator: '.')
          : '',
    );
    _noteController = TextEditingController(
      text: e?.note ?? widget.initialNote ?? '',
    );
    _selectedTags = Set<String>.from(e?.tags ?? const []);
    _type = e?.type ?? widget.initialType ?? CashEntryType.expense;
    _category = e?.category ?? widget.initialCategory ?? 'Food';
    _wallet = e?.walletName ?? widget.initialWallet ?? 'Tiền mặt';
    _photoPaths = List<String>.from(e?.photoPaths ?? const []);
    _attachLocation = e?.hasLocation ?? widget.saveLocation;
    _latitude = e?.latitude;
    _longitude = e?.longitude;
    _locationNameController = TextEditingController(
      text: e?.locationName ?? '',
    );
    final initNow = DateTime.now();
    _isRecurring = widget.initialIsRecurring && e == null;
    _recurringWeekday = initNow.weekday;
    _recurringDayOfMonth = initNow.day;
    _recurringMonth = initNow.month;
    _recurringTime = const TimeOfDay(hour: 0, minute: 0);
    if (_attachLocation &&
        (_latitude == null || _longitude == null) &&
        !WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      Future.microtask(_fetchCurrentLocation);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _locationNameController.dispose();
    super.dispose();
  }

  void _applyTemplate(TransactionTemplate t) {
    setState(() {
      _titleController.text = t.title;
      _amountController.text = CurrencyFormatter.formatThousands(
        t.amount,
        separator: '.',
      );
      _type = t.type;
      _category = t.category;
      _wallet = t.walletName;
      if (t.note != null && t.note!.isNotEmpty) {
        _noteController.text = t.note!;
      }
      _validationError = null;
    });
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
      _validationError = null;
    });
  }

  Future<void> _pickMediaFromGallery() async {
    try {
      final files = await _picker.pickMultipleMedia(
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (files.isEmpty || !mounted) return;
      setState(() {
        _photoPaths.addAll(files.map((f) => f.path));
      });
      _celebratePhoto();
    } catch (_) {
      // Ignore if picker is unavailable on current platform.
    }
  }

  void _celebratePhoto() => OcReaction.show(
    context,
    OcMotion.photo,
    message: 'Đã đính kèm ảnh',
  );

  Future<void> _captureFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        _photoPaths.add(file.path);
      });
      _celebratePhoto();
    } catch (_) {
      // Ignore if camera is unavailable on current platform.
    }
  }

  Future<void> _fetchCurrentLocation() async {
    if (_fetchingLocation || !_attachLocation) return;
    setState(() {
      _fetchingLocation = true;
      _locationError = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _fetchingLocation = false;
          _locationError = 'Vui lòng bật GPS trên thiết bị.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _fetchingLocation = false;
          _locationError = 'Chưa được cấp quyền truy cập vị trí.';
        });
        return;
      }

      if (_latitude == null || _longitude == null) {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && mounted && _attachLocation) {
          final lastAddress = await ReverseGeocoder.reverse(
            lastKnown.latitude,
            lastKnown.longitude,
          );
          if (mounted && _attachLocation && _latitude == null) {
            setState(() {
              _latitude = lastKnown.latitude;
              _longitude = lastKnown.longitude;
              if (_locationNameController.text.trim().isEmpty) {
                _locationNameController.text = lastAddress;
              }
            });
          }
        }
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final address = await ReverseGeocoder.reverse(
        pos.latitude,
        pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _fetchingLocation = false;
        if (!_attachLocation) return;
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _locationNameController.text = address;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fetchingLocation = false;
        if (_latitude == null || _longitude == null) {
          _locationError = 'Không lấy được tọa độ GPS hiện tại.';
        }
      });
    }
  }

  Future<void> _submit() async {
    final amount =
        CurrencyFormatter.evaluateExpression(_amountController.text) ??
        CurrencyFormatter.parseVnd(_amountController.text);
    final rawTitle = _titleController.text.trim();
    if (amount == null || amount <= 0) {
      setState(() => _validationError = 'Vui lòng nhập số tiền lớn hơn 0.');
      return;
    }

    if (_attachLocation &&
        (_latitude == null || _longitude == null) &&
        !WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        final permission = await Geolocator.checkPermission();
        if (serviceEnabled &&
            (permission == LocationPermission.always ||
                permission == LocationPermission.whileInUse)) {
          final pos =
              await Geolocator.getLastKnownPosition() ??
              await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.medium,
                  timeLimit: Duration(seconds: 3),
                ),
              );
          _latitude = pos.latitude;
          _longitude = pos.longitude;
          if (_locationNameController.text.trim().isEmpty) {
            _locationNameController.text = await ReverseGeocoder.reverse(
              pos.latitude,
              pos.longitude,
            );
          }
        }
      } catch (_) {
        // Keep saving even if GPS is unavailable on this device.
      }
      if (!mounted) return;
    }

    final categories =
        widget.categoryTagRepository?.currentCategories ??
        InMemoryCategoryTagRepository.defaultCategories;
    final fallbackTitle =
        categories
            .where((c) => c.key == _category)
            .map((c) => c.name)
            .firstOrNull ??
        _category;
    final title = rawTitle.isEmpty ? fallbackTitle : rawTitle;

    final now = DateTime.now();
    final existing = widget.initialEntry;
    final tags = _selectedTags.toList();
    final locName = _locationNameController.text.trim();

    widget.onSave(
      CashEntry(
        id: existing?.id ?? 'entry-${now.microsecondsSinceEpoch}',
        title: title,
        amount: amount,
        type: _type,
        category: _category,
        occurredAt: existing?.occurredAt ?? now,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        photoPaths: List<String>.unmodifiable(_photoPaths),
        walletName: _wallet,
        toWalletName: _type == CashEntryType.transfer
            ? existing?.toWalletName
            : null,
        latitude: _attachLocation ? _latitude : null,
        longitude: _attachLocation ? _longitude : null,
        locationName: _attachLocation
            ? (locName.isEmpty && _latitude != null && _longitude != null
                  ? ReverseGeocoder.formatCoordinates(_latitude!, _longitude!)
                  : locName)
            : null,
        tags: tags,
        source: existing?.source ?? widget.initialSource,
      ),
    );
    if (_isRecurring && widget.templateService != null && existing == null) {
      final schedule = _buildRecurringSchedule(
        id: 'tpl-${now.microsecondsSinceEpoch}',
        title: title,
        amount: amount,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        now: now,
      );
      await widget.templateService!.saveTemplate(schedule);
      if (!mounted) return;
    }
    if (existing == null) _celebrateSave(amount);
    Navigator.of(context).pop();
  }

  // shortcut: fixed large-expense threshold, derive it from the user's own
  // spending when per-user statistics are available.
  static const _largeExpense = 5000000;

  void _celebrateSave(int amount) {
    final (motion, message) = switch (_type) {
      CashEntryType.income => (OcMotion.income, 'Tiền về rồi!'),
      CashEntryType.expense when amount >= _largeExpense => (
        OcMotion.expenseBig,
        'Khoản này nặng vỏ đấy!',
      ),
      CashEntryType.expense ||
      CashEntryType.transfer => (OcMotion.save, 'Đã cất vào vỏ'),
    };
    OcReaction.show(context, motion, message: message);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final borderColor = isLight
        ? AppColors.lightCardBorder
        : AppColors.darkCardBorder;
    final softBg = isLight
        ? AppColors.lightSoftSurface
        : AppColors.darkSoftSurface;
    final activeTypeColor = switch (_type) {
      CashEntryType.income => AppColors.incomeFor(context),
      CashEntryType.expense => AppColors.expenseFor(context),
      CashEntryType.transfer => scheme.primary,
    };
    final parsedAmount =
        CurrencyFormatter.evaluateExpression(_amountController.text) ?? 0;
    final hasExprOp = RegExp(r'[+\-×÷]').hasMatch(_amountController.text);
    final showBudgetHeadsUp =
        _type == CashEntryType.expense && parsedAmount >= 1500000;
    final isEditing = widget.initialEntry != null;
    final templates = widget.templateService?.templates ?? const [];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CashFlowSheetHeader(
            title: isEditing
                ? 'Chỉnh sửa giao dịch'
                : 'Thêm giao dịch chi tiết',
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
                if (!isEditing && templates.isNotEmpty) ...[
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: templates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final t = templates[idx];
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            t.isRecurring
                                ? LucideIcons.repeat
                                : LucideIcons.zap,
                            size: 13,
                            color: scheme.primary,
                          ),
                          label: Text(
                            '${t.title} · ${CurrencyFormatter.formatCompactVnd(t.amount)}',
                          ),
                          onPressed: () => _applyTemplate(t),
                        );
                      },
                    ),
                  ),
                  const AppGap.xs(),
                ],
                // 1. Hero Amount & Title Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSegmentedControl<CashEntryType>(
                        selected: _type,
                        onChanged: (type) => setState(() => _type = type),
                        options: [
                          const AppSegmentOption(
                            value: CashEntryType.expense,
                            label: 'Chi tiêu',
                            icon: LucideIcons.arrowUpRight,
                          ),
                          const AppSegmentOption(
                            value: CashEntryType.income,
                            label: 'Thu nhập',
                            icon: LucideIcons.arrowDownLeft,
                          ),
                          // New transfers have their own sheet; this keeps
                          // the type of one saved as a transaction earlier.
                          if (widget.initialEntry?.type ==
                              CashEntryType.transfer)
                            const AppSegmentOption(
                              value: CashEntryType.transfer,
                              label: 'Chuyển ví',
                              icon: LucideIcons.arrowLeftRight,
                            ),
                        ],
                      ),
                      const AppGap.xs(),
                      TextField(
                        controller: _amountController,
                        readOnly: true,
                        showCursor: true,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          setState(() => _showCalculator = true);
                        },
                        style: textTheme.headlineSmall?.copyWith(
                          color: activeTypeColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '0',
                          suffixText: '₫',
                          suffixIcon: IconButton(
                            tooltip: 'Bàn phím máy tính',
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              setState(
                                () => _showCalculator = !_showCalculator,
                              );
                            },
                            icon: Icon(
                              LucideIcons.calculator,
                              size: 18,
                              color: _showCalculator
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          suffixStyle: textTheme.titleMedium?.copyWith(
                            color: activeTypeColor,
                            fontWeight: FontWeight.w800,
                          ),
                          hintStyle: textTheme.headlineSmall?.copyWith(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs + 2,
                          ),
                        ),
                      ),
                      if (hasExprOp && parsedAmount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          '= ${CurrencyFormatter.formatVnd(parsedAmount)}',
                          style: textTheme.labelMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const AppGap.xs(),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _quickAmounts
                              .map(
                                (q) => Padding(
                                  padding: const EdgeInsets.only(
                                    right: AppSpacing.xs,
                                  ),
                                  child: ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    label: Text(q.label),
                                    onPressed: () => setState(() {
                                      _amountController.text =
                                          CurrencyFormatter.formatThousands(
                                            q.value,
                                            separator: '.',
                                          );
                                      _validationError = null;
                                    }),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const AppGap.xs(),
                      TextField(
                        controller: _titleController,
                        onChanged: (_) {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText:
                              'Tên giao dịch (không bắt buộc, vd: Cà phê)',
                          prefixIcon: Icon(Icons.edit_outlined, size: 18),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs + 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (showBudgetHeadsUp) ...[
                  const AppGap.xs(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningFor(context)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: AppColors.warningFor(context),
                        ),
                        const AppGap.xs(),
                        Expanded(
                          child: Text(
                            'Khoản chi lớn — kiểm tra hạn mức ${AppColors.categoryLabel(_category)}!',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.warningFor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const AppGap.sm(),
                // 2. Category & Wallet Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Danh mục',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (widget.categoryTagRepository != null)
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CategoryTagManagerScreen(
                                    mode: CategoryTagManagerMode.category,
                                    repository: widget.categoryTagRepository!,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Quản lý',
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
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
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? color.withValues(alpha: 0.16)
                                        : softBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? color
                                          : Colors.transparent,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        AppIconCatalog.assetFor(cat.iconKey) ??
                                            'assets/icons/tag.png',
                                        width: 22,
                                        height: 22,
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
                                                : FontWeight.w600,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ví / Tài khoản',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (widget.categoryTagRepository != null)
                            InkWell(
                              onTap: () async {
                                final repo = widget.categoryTagRepository!;
                                final beforeIds = repo.currentWallets
                                    .map((w) => w.id)
                                    .toSet();
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CategoryTagManagerScreen(
                                      mode: CategoryTagManagerMode.wallet,
                                      repository: repo,
                                    ),
                                  ),
                                );
                                if (!mounted) return;
                                final added = repo.currentWallets
                                    .where((w) => !beforeIds.contains(w.id))
                                    .lastOrNull;
                                if (added != null) {
                                  setState(() => _wallet = added.name);
                                }
                              },
                              child: Text(
                                'Thêm ví',
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const AppGap.xs(),
                      AnimatedBuilder(
                        animation:
                            widget.categoryTagRepository ?? _noopListenable,
                        builder: (context, _) {
                          final wallets =
                              widget.categoryTagRepository?.currentWallets ??
                              InMemoryCategoryTagRepository.defaultWallets;
                          final hasCurrentWallet = wallets.any(
                            (w) => w.name == _wallet,
                          );
                          return Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              ...wallets.map((w) {
                                final selected = _wallet == w.name;
                                final wColor = Color(w.colorValue);
                                return _WalletPill(
                                  name: w.name,
                                  iconKey: w.iconKey,
                                  color: wColor,
                                  selected: selected,
                                  onTap: () => setState(() => _wallet = w.name),
                                );
                              }),
                              if (!hasCurrentWallet && _wallet.isNotEmpty)
                                _WalletPill(
                                  name: _wallet,
                                  iconKey: 'wallet',
                                  color: AppColors.walletColor(_wallet),
                                  selected: true,
                                  onTap: () {},
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const AppGap.sm(),

                // 3. Note Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notes_outlined,
                            size: 16,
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
                          hintText: 'Ghi chú thêm (tùy chọn)...',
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
                const AppGap.sm(),

                // 4. Media Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const AppGap.xs(),
                          Expanded(
                            child: Text(
                              'Ảnh / Video (${_photoPaths.length})',
                              style: textTheme.titleSmall,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _captureFromCamera,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 15,
                            ),
                            label: const Text('Chụp ảnh'),
                          ),
                        ],
                      ),
                      const AppGap.xs(),
                      if (_photoPaths.isEmpty)
                        InkWell(
                          onTap: _pickMediaFromGallery,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                              horizontal: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightSoftSurface,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: scheme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 22,
                                  color: scheme.primary,
                                ),
                                const AppGap.xs(),
                                Flexible(
                                  child: Text(
                                    'Bấm vào đây để thêm ảnh / video',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 68,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _photoPaths.length + 1,
                            separatorBuilder: (_, _) => const AppGap.xs(),
                            itemBuilder: (context, idx) {
                              if (idx == _photoPaths.length) {
                                return InkWell(
                                  onTap: _pickMediaFromGallery,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: scheme.primary.withValues(
                                        alpha: 0.06,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                      border: Border.all(
                                        color: scheme.primary.withValues(
                                          alpha: 0.25,
                                        ),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.add_rounded,
                                      color: scheme.primary,
                                    ),
                                  ),
                                );
                              }
                              final path = _photoPaths[idx];
                              final lower = path.toLowerCase();
                              final isVideo =
                                  lower.endsWith('.mp4') ||
                                  lower.endsWith('.mov') ||
                                  lower.endsWith('.mkv') ||
                                  lower.endsWith('.webm');
                              final isRealFile =
                                  !kIsWeb &&
                                  !path.startsWith('receipt_') &&
                                  File(path).existsSync();
                              return Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      color: scheme.primary.withValues(
                                        alpha: 0.08,
                                      ),
                                      child: isVideo
                                          ? Icon(
                                              Icons.videocam_rounded,
                                              color: scheme.primary,
                                              size: 24,
                                            )
                                          : (isRealFile
                                                ? Image.file(
                                                    File(path),
                                                    fit: BoxFit.cover,
                                                  )
                                                : Icon(
                                                    Icons.receipt_long_rounded,
                                                    color: scheme.primary,
                                                  )),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: InkWell(
                                      onTap: () => setState(
                                        () => _photoPaths.removeAt(idx),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const AppGap.sm(),

                // 5. GPS Location & Map Card
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const AppGap.xs(),
                          Expanded(
                            child: Text(
                              'Vị trí GPS',
                              style: textTheme.titleSmall,
                            ),
                          ),
                          if (_attachLocation)
                            IconButton(
                              tooltip: 'Cập nhật vị trí đang đứng',
                              visualDensity: VisualDensity.compact,
                              onPressed: _fetchingLocation
                                  ? null
                                  : _fetchCurrentLocation,
                              icon: _fetchingLocation
                                  ? const OcMotionPlayer(
                                      OcMotion.pin,
                                      size: 32,
                                      loop: true,
                                    )
                                  : Icon(
                                      Icons.my_location_rounded,
                                      size: 18,
                                      color: scheme.primary,
                                    ),
                            ),
                          AppSwitch(
                            value: _attachLocation,
                            onChanged: (v) {
                              setState(() => _attachLocation = v);
                              if (v) {
                                _fetchCurrentLocation();
                              }
                            },
                          ),
                        ],
                      ),
                      if (_attachLocation) ...[
                        if (_locationError != null) ...[
                          Text(
                            _locationError!,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.warningFor(context),
                            ),
                          ),
                          const AppGap.xs(),
                        ],
                        TextField(
                          controller: _locationNameController,
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'Tên địa điểm (vd: WinMart, Quán cà phê)',
                            prefixIcon: Icon(Icons.place_outlined, size: 18),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs + 2,
                            ),
                          ),
                        ),
                        if (_latitude != null && _longitude != null) ...[
                          const AppGap.xs(),
                          if (MediaQuery.viewInsetsOf(context).bottom > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softSurfaceFor(context),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: AppColors.borderFor(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.mapPin,
                                    size: 15,
                                    color: scheme.primary,
                                  ),
                                  const AppGap.xs(),
                                  Expanded(
                                    child: Text(
                                      'GPS: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            CashFlowMapView(
                              key: ValueKey('$_latitude,$_longitude'),
                              height: 120,
                              interactive: false,
                              overlayBadgeText:
                                  '${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
                              markers: [
                                CashFlowMapMarker(
                                  id: 'current-pos',
                                  latitude: _latitude!,
                                  longitude: _longitude!,
                                  title: _locationNameController.text.isEmpty
                                      ? 'Vị trí đang đứng'
                                      : _locationNameController.text,
                                ),
                              ],
                            ),
                        ],
                      ],
                    ],
                  ),
                ),
                if (!isEditing && widget.templateService != null) ...[
                  const AppGap.sm(),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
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
                            Expanded(
                              child: Text(
                                'Giao dịch định kỳ',
                                style: textTheme.titleSmall,
                              ),
                            ),
                            AppSwitch(
                              value: _isRecurring,
                              onChanged: (v) =>
                                  setState(() => _isRecurring = v),
                            ),
                          ],
                        ),
                        if (_isRecurring) ...[
                          const AppGap.sm(),
                          _buildRecurringFrequencyBar(context),
                          const AppGap.xs(),
                          _buildRecurringDetailPicker(context),
                          const AppGap.xs(),
                          _buildRecurringTimeRow(context),
                          const AppGap.xs(),
                          _buildRecurringNextRunBanner(context),
                        ],
                      ],
                    ),
                  ),
                ],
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
                          isEditing ? 'Cập nhật giao dịch' : 'Lưu giao dịch',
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

  TransactionTemplate _buildRecurringSchedule({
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
      frequency: _recurringFrequency,
      weekday: _recurringFrequency == RecurringFrequency.weekly
          ? _recurringWeekday
          : null,
      dayOfMonth:
          _recurringFrequency == RecurringFrequency.monthly ||
              _recurringFrequency == RecurringFrequency.yearly
          ? _recurringDayOfMonth
          : null,
      monthOfYear: _recurringFrequency == RecurringFrequency.yearly
          ? _recurringMonth
          : null,
      hour: _recurringTime.hour,
      minute: _recurringTime.minute,
      lastRunAt: now,
    );
    return base.copyWith(nextRunAt: base.nextAfter(now));
  }

  Future<void> _pickRecurringTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _recurringTime,
    );
    if (picked != null && mounted) {
      setState(() => _recurringTime = picked);
    }
  }

  Future<void> _pickRecurringMonthDay() async {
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
                itemBuilder: (context, idx) {
                  final day = idx + 1;
                  final selected = _recurringDayOfMonth == day;
                  final scheme = Theme.of(ctx).colorScheme;
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () => Navigator.of(ctx).pop(day),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primary
                            : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        '$day',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          color: selected ? scheme.onPrimary : scheme.onSurface,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
      setState(() => _recurringDayOfMonth = picked);
    }
  }

  Future<void> _pickRecurringYearDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        now.year,
        _recurringMonth,
        _recurringDayOfMonth.clamp(1, 28),
      ),
      firstDate: DateTime(now.year, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _recurringMonth = picked.month;
        _recurringDayOfMonth = picked.day;
      });
    }
  }

  Widget _buildRecurringFrequencyBar(BuildContext context) {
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
          final selected = _recurringFrequency == f;
          final shortLabel = switch (f) {
            RecurringFrequency.daily => 'Ngày',
            RecurringFrequency.weekly => 'Tuần',
            RecurringFrequency.monthly => 'Tháng',
            RecurringFrequency.yearly => 'Năm',
          };
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onTap: () => setState(() => _recurringFrequency = f),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.lightCard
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

  Widget _buildRecurringRowShell(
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

  Widget _buildRecurringTimeRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final timeLabel =
        '${_recurringTime.hour.toString().padLeft(2, '0')}:${_recurringTime.minute.toString().padLeft(2, '0')}';
    return _buildRecurringRowShell(
      context,
      icon: LucideIcons.clock,
      label: 'Giờ tự ghi',
      onTap: _pickRecurringTime,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            timeLabel,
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

  Widget _buildRecurringDetailPicker(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    switch (_recurringFrequency) {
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
            final selected = _recurringWeekday == entry.$1;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: entry.$1 < 7 ? 4 : 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => setState(() => _recurringWeekday = entry.$1),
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
        final dayText = _recurringDayOfMonth == 31
            ? 'Ngày 31 (Cuối tháng)'
            : 'Ngày $_recurringDayOfMonth';
        return _buildRecurringRowShell(
          context,
          icon: LucideIcons.calendar,
          label: 'Ngày lặp hằng tháng',
          onTap: _pickRecurringMonthDay,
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
            '${_recurringDayOfMonth.toString().padLeft(2, '0')} tháng ${_recurringMonth.toString().padLeft(2, '0')}';
        return _buildRecurringRowShell(
          context,
          icon: LucideIcons.calendarDays,
          label: 'Ngày lặp hằng năm',
          onTap: _pickRecurringYearDate,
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

  Widget _buildRecurringNextRunBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final preview = _buildRecurringSchedule(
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
        color: AppColors.goldSoft,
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

class _WalletPill extends StatelessWidget {
  const _WalletPill({
    required this.name,
    required this.iconKey,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String iconKey;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bg = selected
        ? AppColors.goldSoft
        : (isLight ? AppColors.lightSoftSurface : AppColors.darkSoftSurface);
    final border = selected
        ? scheme.primary
        : (isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs + 2,
          vertical: AppSpacing.xxs + 2,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: border, width: selected ? 1.5 : 1),
          boxShadow: selected ? AppShadows.subtle(isLight) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            WalletAvatar(
              walletName: name,
              iconKey: iconKey,
              color: color,
              size: 28,
            ),
            const SizedBox(width: 8),
            Text(
              name,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? scheme.primary : scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
