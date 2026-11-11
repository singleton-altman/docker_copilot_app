import 'package:docker_copilot_app/utils/yaml_highlighter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<YamlToken> tokenize(String line) => tokenizeYamlLine(line);

  test('tokens always reconstruct the original line', () {
    const lines = [
      '',
      'services:',
      '  image: nginx:1.25',
      '  ports:',
      '    - "8080:80"',
      '  environment: # comment',
      '  enabled: true',
      '- name: web',
      '  command: ["--flag", "value"]',
    ];

    for (final line in lines) {
      expect(tokenize(line).map((token) => token.text).join(), line);
    }
  });

  test('classifies keys, strings, literals and comments', () {
    final tokens = tokenize('  image: "nginx:1.25" # pinned');

    expect(tokens[0].type, YamlTokenType.plain);
    expect(tokens[1].text, 'image');
    expect(tokens[1].type, YamlTokenType.key);
    expect(tokens.any((token) => token.type == YamlTokenType.string), isTrue);
    expect(tokens.last.type, YamlTokenType.comment);
    expect(tokens.last.text, '# pinned');
  });

  test('classifies list markers and literal values', () {
    final list = tokenize('    - 8080:80');
    final literal = tokenize('  restart: true');

    expect(list.any((token) => token.type == YamlTokenType.marker), isTrue);
    expect(
      literal.any((token) => token.type == YamlTokenType.literal),
      isTrue,
    );
  });

  test('does not treat hashes inside quotes as comments', () {
    final tokens = tokenize('  value: "a#b"');

    expect(tokens.any((token) => token.type == YamlTokenType.comment), isFalse);
  });
}
