import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/debt_detail_sheet.dart';
import 'package:cash_flow/ui/features/debt/views/debt_form_sheet.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_card.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';

/// Who owes the user and whom the user owes.
class DebtBookScreen extends StatefulWidget {
  const DebtBookScreen({
    super.key,
    required this.viewModel,
    required this.settingsViewModel,
    required this.categoryTagRepository,
    this.initialDirection,
  });

  final DebtViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final CategoryTagRepository categoryTagRepository;

  /// Side to open on; by default the one with the most pressing loan.
  final DebtDirection? initialDirection;

  @override
  State<DebtBookScreen> createState() => _DebtBookScreenState();
}

class _DebtBookScreenState extends State<DebtBookScreen>
    with WidgetsBindingObserver {
  DebtDirection? _picked;

  DebtDirection get _direction =>
      _picked ??
      widget.viewModel.state.open.firstOrNull?.direction ??
      DebtDirection.lent;

  @override
  void initState() {
    super.initState();
    _picked = widget.initialDirection;
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      await widget.viewModel.load();
      await widget.viewModel.checkNotifications();
      // The forms show wallet balances.
      await widget.settingsViewModel.refreshEntries();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system settings, where notifications may now be on.
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.checkNotifications();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _add() async {
    final saved = await showDebtForm(
      context,
      viewModel: widget.viewModel,
      settingsViewModel: widget.settingsViewModel,
      categoryTagRepository: widget.categoryTagRepository,
      direction: _direction,
    );
    if (saved == null || !mounted) return;
    setState(() => _picked = saved.direction);
    OcReaction.show(context, OcMotion.write, message: 'Ốc ghi vào sổ rồi');
  }

  void _open(Debt debt) {
    // Paying off the last loan on one side must not flip to the other.
    _picked = _direction;
    showDebtDetail(
      context,
      debtId: debt.id,
      viewModel: widget.viewModel,
      settingsViewModel: widget.settingsViewModel,
      categoryTagRepository: widget.categoryTagRepository,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Sổ vay nợ',
        subtitle: 'Không tính vào thu chi',
        showBackButton: true,
        actions: [
          CashFlowHeaderAction(
            icon: LucideIcons.plus,
            tooltip: 'Ghi khoản vay',
            onPressed: _add,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          if (state.isLoading) {
            return const Center(
              child: OcMotionPlayer(OcMotion.walk, size: 120, loop: true),
            );
          }
          if (state.failed && state.debts.isEmpty) {
            return LoadErrorState(
              title: 'Không mở được sổ vay nợ',
              onRetry: widget.viewModel.load,
            );
          }
          if (state.debts.isEmpty) {
            return EmptyState(
              pose: OcPose.emptyReview,
              title: 'Chưa có khoản vay nào',
              subtitle:
                  'Ghi lại ai nợ bạn và bạn nợ ai. Hẹn ngày trả thì Ốc nhắc '
                  'giúp.',
              action: FilledButton.icon(
                onPressed: _add,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Ghi khoản vay'),
              ),
            );
          }
          final direction = _direction;
          final open = state.open
              .where((d) => d.direction == direction)
              .toList();
          final settled = state.settled
              .where((d) => d.direction == direction)
              .toList();
          final hasReminders = state.open.any((d) => d.dueDate != null);
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Row(
                children: [
                  for (final d in DebtDirection.values) ...[
                    if (d != DebtDirection.values.first) const AppGap.sm(),
                    Expanded(
                      child: _SideCard(
                        direction: d,
                        total: state.outstanding(d),
                        selected: d == direction,
                        onTap: () => setState(() => _picked = d),
                      ),
                    ),
                  ],
                ],
              ),
              if (hasReminders && !state.notificationsAllowed) ...[
                const AppGap.sm(),
                _NotificationsOff(
                  onAllow: () =>
                      widget.viewModel.allowNotifications(openSettings: true),
                ),
              ],
              const AppGap.md(),
              if (open.isEmpty)
                _NothingOpen(direction: direction)
              else
                for (final debt in open)
                  Padding(
                    key: ValueKey(debt.id),
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: DebtCard(debt: debt, onTap: () => _open(debt)),
                  ),
              if (settled.isNotEmpty) ...[
                const AppGap.md(),
                const SectionHeader(title: 'Đã xong'),
                const AppGap.xs(),
                for (final debt in settled)
                  Padding(
                    key: ValueKey(debt.id),
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: DebtCard(debt: debt, onTap: () => _open(debt)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Total of one side; tapping it lists that side below.
class _SideCard extends StatelessWidget {
  const _SideCard({
    required this.direction,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final DebtDirection direction;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLent = direction == DebtDirection.lent;
    return Semantics(
      button: true,
      selected: selected,
      child: AppCard(
        onTap: onTap,
        backgroundColor: selected ? AppColors.goldSoft : null,
        borderColor: selected ? null : AppColors.borderFor(context),
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLent ? 'Người khác nợ bạn' : 'Bạn nợ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium,
            ),
            const AppGap.xxs(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                CurrencyFormatter.formatVnd(total),
                style: textTheme.titleLarge?.copyWith(
                  color: total == 0 ? null : debtColor(context, direction),
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NothingOpen extends StatelessWidget {
  const _NothingOpen({required this.direction});

  final DebtDirection direction;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const OcMascot(OcPose.emptyReview, size: 132),
      Text(
        direction == DebtDirection.lent
            ? 'Không ai nợ bạn'
            : 'Bạn không nợ ai',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );
}

class _NotificationsOff extends StatelessWidget {
  const _NotificationsOff({required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: AppColors.warningFor(context),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.bellOff,
            size: 18,
            color: AppColors.warningFor(context),
          ),
          const AppGap.sm(),
          Expanded(
            child: Text(
              'Thông báo đang tắt, Ốc chưa nhắc hạn được.',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          TextButton(onPressed: onAllow, child: const Text('Bật')),
        ],
      ),
    );
  }
}
