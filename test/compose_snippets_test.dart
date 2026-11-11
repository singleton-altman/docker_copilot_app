import 'package:docker_copilot_app/utils/compose_snippets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final nginx = composeSnippets.firstWhere((item) => item.id == 'svc-nginx');
  final volume = composeSnippets.firstWhere(
    (item) => item.id == 'frag-volume-rel',
  );

  test('inserts a service template into an empty document', () {
    final result = insertComposeSnippet('', nginx);

    expect(result.startsWith('services:\n  nginx:'), isTrue);
    expect(result, contains('image: nginx:alpine'));
  });

  test('appends a fragment with exactly one blank line', () {
    final result = insertComposeSnippet(
      'services:\n  web:\n    image: nginx\n\n',
      volume,
    );

    expect(
      result,
      'services:\n  web:\n    image: nginx\n\n    volumes:\n      - ./data:/data',
    );
  });

  test('warns when a non-empty document lacks services', () {
    expect(composeSnippetWarning(''), isNull);
    expect(composeSnippetWarning('services:\n  web:'), isNull);
    expect(composeSnippetWarning('version: "3"'), isNotNull);
  });

  test('groups snippets deterministically', () {
    final groups = groupedComposeSnippets();

    expect(groups.first.$1, '服务模板');
    expect(groups.any((entry) => entry.$1 == '路径与卷'), isTrue);
    expect(groups.any((entry) => entry.$1 == '环境与配置'), isTrue);
  });
}
