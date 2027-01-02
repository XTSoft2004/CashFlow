const _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

/// "Hôm nay" for today, otherwise the weekday name.
String dayLabel(DateTime day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return day.year == today.year &&
          day.month == today.month &&
          day.day == today.day
      ? 'Hôm nay'
      : _weekdays[day.weekday - 1];
}
