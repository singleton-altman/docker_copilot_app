String containerLogExportFilename(String containerName, DateTime time) {
  final safeName = containerName
      .split('')
      .map((char) => RegExp(r'[A-Za-z0-9._-]').hasMatch(char) ? char : '-')
      .join();
  final name =
      RegExp(r'[A-Za-z0-9]').hasMatch(safeName) ? safeName : 'container';
  final timestamp = time.toUtc();
  final suffix = [
    timestamp.year.toString().padLeft(4, '0'),
    timestamp.month.toString().padLeft(2, '0'),
    timestamp.day.toString().padLeft(2, '0'),
    timestamp.hour.toString().padLeft(2, '0'),
    timestamp.minute.toString().padLeft(2, '0'),
    timestamp.second.toString().padLeft(2, '0'),
  ].join();
  return '$name-$suffix.log';
}
