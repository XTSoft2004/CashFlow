import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';

/// Shows a confirmation dialog before an action.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Xóa',
  String cancelLabel = 'Hủy',
  bool isDestructive = true,
  OcPose? pose,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AppDialog(
      title: title,
      pose: pose,
      icon: isDestructive ? LucideIcons.trash2 : LucideIcons.circleAlert,
      iconColor: isDestructive
          ? AppColors.expenseFor(ctx)
          : Theme.of(ctx).colorScheme.primary,
      content: Text(
        message,
        style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
            ),
      ),
      actions: [
        AppDialogAction(
          label: cancelLabel,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppDialogAction(
          label: confirmLabel,
          isPrimary: !isDestructive,
          isDestructive: isDestructive,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}
