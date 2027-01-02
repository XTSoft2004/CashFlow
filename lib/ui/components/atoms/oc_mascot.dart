import 'package:flutter/widgets.dart';

/// Still poses of Ốc, the hermit-crab mascot, one per screen state.
enum OcPose {
  autoSync('auto_sync'),
  cameraDenied('camera_denied'),
  deleteAll('delete_all'),
  emptyAnalytics('empty_analytics'),
  emptyBudget('empty_budget'),
  emptyCategory('empty_category'),
  emptyDay('empty_day'),
  emptyMap('empty_map'),
  emptyRecurring('empty_recurring'),
  emptyReview('empty_review'),
  emptyTag('empty_tag'),
  emptyTransactions('empty_transactions'),
  emptyWallet('empty_wallet'),
  errorLoad('error_load'),
  firstEntry('first_entry'),
  lock('lock'),
  moodExceeded('mood_exceeded'),
  moodHidden('mood_hidden'),
  moodNone('mood_none'),
  moodSafe('mood_safe'),
  moodWarning('mood_warning'),
  permissionDone('permission_done'),
  permissionHero('permission_hero'),
  qrWaiting('qr_waiting'),
  restoreCsv('restore_csv'),
  saveSuccess('save_success'),
  splash('splash');

  const OcPose(this._file);

  final String _file;

  String get asset => 'assets/mascot/$_file.webp';
}

/// Decorative still image of Ốc. Hidden from screen readers because the text
/// beside it always carries the meaning.
class OcMascot extends StatelessWidget {
  const OcMascot(this.pose, {super.key, this.size = 160});

  final OcPose pose;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      pose.asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
    );
  }
}
