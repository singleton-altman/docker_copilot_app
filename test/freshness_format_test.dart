import 'package:docker_copilot_app/utils/freshness_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 11, 18, 30);

  test('formats today and yesterday with local wall-clock time', () {
    expect(
      formatFreshnessTime(DateTime(2026, 11, 11, 9, 5), now: now),
      '今天 09:05',
    );
    expect(
      formatFreshnessTime(DateTime(2026, 11, 10, 23, 59), now: now),
      '昨天 23:59',
    );
  });

  test('formats older timestamps with month and day', () {
    expect(
      formatFreshnessTime(DateTime(2026, 11, 8, 7, 3), now: now),
      '11-08 07:03',
    );
  });

  test('distinguishes a never-successful refresh', () {
    expect(formatFreshnessTime(null, now: now), '尚未成功刷新');
  });
}
