class ComposeFormatResult {
  const ComposeFormatResult({
    required this.ok,
    required this.content,
    this.message,
  });

  final bool ok;
  final String content;
  final String? message;
}

const _indentUnit = '  ';

ComposeFormatResult formatCompose(String source) {
  if (source.trim().isEmpty) {
    return ComposeFormatResult(
      ok: false,
      content: source,
      message: '内容为空',
    );
  }

  final lines = source.split('\n');
  final output = <String>[];
  final indentStack = <int>[];
  var sawServices = false;
  var previousWasBlank = false;

  for (final raw in lines) {
    final trimmedRight = raw.replaceAll(RegExp(r'[ \t]+$'), '');
    if (trimmedRight.trim().isEmpty) {
      if (previousWasBlank || output.isEmpty) continue;
      output.add('');
      previousWasBlank = true;
      continue;
    }
    previousWasBlank = false;

    final content = trimmedRight.trim();
    final rawIndent = _indentationWidth(trimmedRight);

    while (indentStack.isNotEmpty && rawIndent < indentStack.last) {
      indentStack.removeLast();
    }
    if (indentStack.isEmpty || rawIndent > indentStack.last) {
      indentStack.add(rawIndent);
    }
    final level = indentStack.length - 1;

    if (content.startsWith('#')) {
      output.add('${_indentUnit * level}$content');
      continue;
    }

    if (content.startsWith('- ')) {
      final item = content.substring(2).trim();
      output.add('${_indentUnit * level}- ${_normalizeValue(item)}');
      continue;
    }
    if (content == '-') {
      output.add('${_indentUnit * level}-');
      continue;
    }

    final colonIndex = _firstColonIndex(content);
    if (colonIndex != null) {
      final key = content.substring(0, colonIndex).trim();
      final value = content.substring(colonIndex + 1).trim();
      if (level == 0 && key == 'services') sawServices = true;
      if (value.isEmpty) {
        output.add('${_indentUnit * level}$key:');
      } else {
        output.add(
          '${_indentUnit * level}$key: ${_normalizeValue(value)}',
        );
      }
      continue;
    }

    output.add('${_indentUnit * level}$content');
  }

  if (!sawServices) {
    return ComposeFormatResult(
      ok: false,
      content: source,
      message: '缺少 services 字段',
    );
  }

  while (output.isNotEmpty && output.last.isEmpty) {
    output.removeLast();
  }
  return ComposeFormatResult(
    ok: true,
    content: '${output.join('\n')}\n',
  );
}

int _indentationWidth(String line) {
  var width = 0;
  for (final rune in line.runes) {
    if (rune == 0x20) {
      width += 1;
    } else if (rune == 0x09) {
      width += 2;
    } else {
      break;
    }
  }
  return width;
}

int? _firstColonIndex(String content) {
  String? quote;
  for (var i = 0; i < content.length; i++) {
    final char = content[i];
    if (quote != null) {
      if (char == quote) quote = null;
      continue;
    }
    if (char == '"' || char == "'") {
      quote = char;
      continue;
    }
    if (char == ':') {
      final next = i + 1;
      if (next == content.length || content[next] == ' ') {
        return i;
      }
    }
  }
  return null;
}

String _normalizeValue(String value) {
  if (value.startsWith('"') ||
      value.startsWith("'") ||
      value.startsWith('[') ||
      value.startsWith('{') ||
      value.startsWith('|')) {
    return value;
  }
  if (RegExp(r'^[\[\]0-9a-fA-F.:]+:\d+$').hasMatch(value)) {
    return '"$value"';
  }
  return value;
}
