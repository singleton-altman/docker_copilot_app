List<String> splitLogLines(String raw) {
  if (raw.isEmpty) return <String>[];
  final lines = raw.split('\n');
  if (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return lines;
}

List<String> filterLogLines(String raw, String query) {
  final lines = splitLogLines(raw);
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return lines;
  return lines.where((line) => line.toLowerCase().contains(needle)).toList();
}
