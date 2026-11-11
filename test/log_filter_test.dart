import 'package:docker_copilot_app/utils/log_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits lines and drops the trailing empty line', () {
    expect(splitLogLines('a\nb\n'), ['a', 'b']);
    expect(splitLogLines('a\nb'), ['a', 'b']);
    expect(splitLogLines(''), isEmpty);
  });

  test('filters case-insensitively and preserves order', () {
    const raw = 'INFO starting\nERROR failed\ninfo ready\n';

    expect(filterLogLines(raw, 'info'), ['INFO starting', 'info ready']);
    expect(filterLogLines(raw, 'ERROR'), ['ERROR failed']);
    expect(filterLogLines(raw, '   '),
        ['INFO starting', 'ERROR failed', 'info ready']);
    expect(filterLogLines(raw, 'missing'), isEmpty);
  });
}
