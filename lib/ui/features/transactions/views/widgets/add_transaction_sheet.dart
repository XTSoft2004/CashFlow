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
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';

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
  });

  final ValueChanged<CashEntry> onSave;
  final CategoryTagRepository? categoryTagRepository;
  final CashEntry? initialEntry;
  final int? initialAmount;
  final String? initialTitle;
  final String? initialWallet;
  final String? initialNote;
  final CashEntrySource initialSource;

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
          ? CurrencyFormatter.formatThousands(initialAmountValue)
          : '',
    );
    _noteController = TextEditingController(
      text: e?.note ?? widget.initialNote ?? '',
    );
    _selectedTags = Set<String>.from(e?.tags ?? const []);
    _type = e?.type ?? CashEntryType.expense;
    _category = e?.category ?? 'Food';
    _wallet = e?.walletName ?? widget.initialWallet ?? 'Tiền mặt';
    _photoPaths = List<String>.from(e?.photoPaths ?? const []);
    _attachLocation = e?.hasLocation ?? true;
    _latitude = e?.latitude;
    _longitude = e?.longitude;
    _locationNameController = TextEditingController(
      text: e?.locationName ?? '',
    );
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
    } catch (_) {
      // Ignore if picker is unavailable on current platform.
    }
  }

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
    final amount = CurrencyFormatter.parseVnd(_amountController.text);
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
    Navigator.of(context).pop();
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
    final activeTypeColor = _type == CashEntryType.income
        ? AppColors.incomeFor(context)
        : AppColors.expenseFor(context);
    final parsedAmount =
        CurrencyFormatter.parseVnd(_amountController.text) ?? 0;
    final showBudgetHeadsUp =
        _type == CashEntryType.expense && parsedAmount >= 1500000;
    final isEditing = widget.initialEntry != null;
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
                // 1. Hero Amount & Title Card
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<CashEntryType>(
                          style: SegmentedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            selectedBackgroundColor: activeTypeColor.withValues(
                              alpha: 0.14,
                            ),
                            selectedForegroundColor: activeTypeColor,
                          ),
                          segments: const [
                            ButtonSegment(
                              value: CashEntryType.expense,
                              label: Text('Chi tiêu'),
                              icon: Icon(Icons.north_east_rounded, size: 15),
                            ),
                            ButtonSegment(
                              value: CashEntryType.income,
                              label: Text('Thu nhập'),
                              icon: Icon(Icons.south_west_rounded, size: 15),
                            ),
                          ],
                          selected: {_type},
                          onSelectionChanged: (s) =>
                              setState(() => _type = s.first),
                        ),
                      ),
                      const AppGap.xs(),
                      TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [VndThousandsInputFormatter()],
                        onChanged: (_) => setState(() {
                          _validationError = null;
                        }),
                        style: textTheme.headlineSmall?.copyWith(
                          color: activeTypeColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '0',
                          suffixText: '₫',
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
                  child: TextField(
                    controller: _noteController,
                    maxLines: 2,
                    minLines: 1,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Ghi chú thêm (tùy chọn)',
                      prefixIcon: Icon(Icons.notes_outlined, size: 18),
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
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
                              color: scheme.primary.withValues(alpha: 0.05),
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
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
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
              ],
            ),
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
        ? scheme.primary.withValues(alpha: isLight ? 0.12 : 0.22)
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
