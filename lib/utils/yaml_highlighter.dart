enum YamlTokenType { plain, key, string, literal, comment, marker }

class YamlToken {
  const YamlToken(this.text, this.type);

  final String text;
  final YamlTokenType type;
}

List<YamlToken> tokenizeYamlLine(String line) {
  final tokens = <YamlToken>[];
  if (line.isEmpty) return tokens;

  var index = 0;
  while (index < line.length && (line[index] == ' ' || line[index] == '\t')) {
    index++;
  }
  if (index > 0) {
    tokens.add(YamlToken(line.substring(0, index), YamlTokenType.plain));
  }

  var rest = line.substring(index);
  if (rest.isEmpty) return tokens;
  if (rest.startsWith('#')) {
    tokens.add(YamlToken(rest, YamlTokenType.comment));
    return tokens;
  }

  if (rest.startsWith('- ') || rest == '-') {
    final length = rest.startsWith('- ') ? 2 : 1;
    tokens.add(YamlToken(rest.substring(0, length), YamlTokenType.marker));
    rest = rest.substring(length);
    if (rest.isEmpty) return tokens;
  }

  final colon = _firstColonIndex(rest);
  if (colon != null) {
    tokens.add(YamlToken(rest.substring(0, colon), YamlTokenType.key));
    tokens.add(const YamlToken(':', YamlTokenType.plain));
    rest = rest.substring(colon + 1);

    var valueStart = 0;
    while (valueStart < rest.length &&
        (rest[valueStart] == ' ' || rest[valueStart] == '\t')) {
      valueStart++;
    }
    if (valueStart > 0) {
      tokens.add(
        YamlToken(rest.substring(0, valueStart), YamlTokenType.plain),
      );
    }
    _addValue(tokens, rest.substring(valueStart));
    return tokens;
  }

  _addValue(tokens, rest);
  return tokens;
}

void _addValue(List<YamlToken> tokens, String value) {
  if (value.isEmpty) return;
  final commentIndex = _commentIndex(value);
  final main = commentIndex == null ? value : value.substring(0, commentIndex);
  if (main.isNotEmpty) {
    tokens.add(YamlToken(main, _scalarType(main)));
  }
  if (commentIndex != null) {
    tokens.add(
      YamlToken(value.substring(commentIndex), YamlTokenType.comment),
    );
  }
}

YamlTokenType _scalarType(String value) {
  final trimmed = value.trim();
  if (trimmed.startsWith('"') || trimmed.startsWith("'")) {
    return YamlTokenType.string;
  }
  if (trimmed.startsWith('[') ||
      trimmed.startsWith('{') ||
      trimmed.startsWith('|') ||
      trimmed.startsWith('>')) {
    return YamlTokenType.string;
  }
  if (RegExp(r'^(true|false|null|~|-?\d+(\.\d+)?)$').hasMatch(trimmed)) {
    return YamlTokenType.literal;
  }
  return YamlTokenType.plain;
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
      if (next == content.length ||
          content[next] == ' ' ||
          content[next] == '\t') {
        return i;
      }
    }
  }
  return null;
}

int? _commentIndex(String content) {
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
    if (char == '#' && (i == 0 || content[i - 1] == ' ')) {
      return i;
    }
  }
  return null;
}
