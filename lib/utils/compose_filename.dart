bool isValidComposeFilename(String input) {
  final value = input.trim();
  if (value.isEmpty) return false;
  if (value.contains('/') || value.contains(r'\')) return false;
  if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(value)) return false;
  final lower = value.toLowerCase();
  return lower.endsWith('.yml') ||
      lower.endsWith('.yaml') ||
      lower.startsWith('.env');
}

bool isImportableComposeFilename(String input) {
  final lower = input.trim().toLowerCase();
  return lower.endsWith('.yml') || lower.endsWith('.yaml');
}

String sanitizeComposeImportFilename(String raw) {
  final base = raw.split(RegExp(r'[/\\]')).last.trim();
  final buffer = StringBuffer();
  for (final rune in base.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(RegExp(r'[A-Za-z0-9._-]').hasMatch(char) ? char : '-');
  }
  final sanitized = buffer.toString();
  return isValidComposeFilename(sanitized) ? sanitized : '';
}
