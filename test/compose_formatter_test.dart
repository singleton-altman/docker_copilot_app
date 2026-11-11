import 'package:docker_copilot_app/utils/compose_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes indentation and quotes port mappings', () {
    final result = formatCompose('''
services:
    web:
        image: nginx:1.25
        ports:
            - 8080:80
''');

    expect(result.ok, isTrue);
    expect(
      result.content,
      'services:\n'
      '  web:\n'
      '    image: nginx:1.25\n'
      '    ports:\n'
      '      - "8080:80"\n',
    );
  });

  test('preserves comments and quoted values', () {
    final result = formatCompose('''
# top comment
services:
  web:
    image: "nginx:1.25"
    labels:
      - "traefik.rule=Host(`app.example.com`)"
''');

    expect(result.ok, isTrue);
    expect(result.content, contains('# top comment'));
    expect(result.content, contains('image: "nginx:1.25"'));
    expect(
      result.content,
      contains('- "traefik.rule=Host(`app.example.com`)"'),
    );
  });

  test('rejects empty content and missing services', () {
    expect(formatCompose('   ').ok, isFalse);
    final missing = formatCompose('version: "3"\nweb:\n  image: nginx\n');
    expect(missing.ok, isFalse);
    expect(missing.message, contains('services'));
  });

  test('does not split colons inside quoted values', () {
    final result = formatCompose('''
services:
  web:
    environment:
      URL: "http://example.com:8080"
''');

    expect(result.ok, isTrue);
    expect(result.content, contains('URL: "http://example.com:8080"'));
  });
}
