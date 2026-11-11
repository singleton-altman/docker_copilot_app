String formatFreshnessTime(DateTime? value, {DateTime? now}) {
  if (value == null) return '尚未成功刷新';
  final local = value.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final time = '${_two(local.hour)}:${_two(local.minute)}';
  final today = DateTime(reference.year, reference.month, reference.day);
  final target = DateTime(local.year, local.month, local.day);
  final dayDiff = today.difference(target).inDays;
  if (dayDiff == 0) return '今天 $time';
  if (dayDiff == 1) return '昨天 $time';
  return '${_two(local.month)}-${_two(local.day)} $time';
}

String _two(int value) => value.toString().padLeft(2, '0');
