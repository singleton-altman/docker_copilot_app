import 'package:docker_copilot_app/utils/byte_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats bytes across units', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1023), '1023 B');
    expect(formatBytes(1024), '1.00 KB');
    expect(formatBytes(1024 * 1024), '1.00 MB');
    expect(formatBytes(1024 * 1024 * 1024), '1.00 GB');
  });

  test('formats rates', () {
    expect(formatRate(0), '0 B/s');
    expect(formatRate(0.5), '0 B/s');
    expect(formatRate(1024), '1.00 KB/s');
  });
}
