import 'package:docker_copilot_app/utils/log_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates safe filenames and keeps the .log extension', () {
    expect(
      containerLogExportFilename(
          'web/proxy', DateTime.utc(2026, 11, 11, 12, 34, 5)),
      'web-proxy-20261111123405.log',
    );
    expect(
      containerLogExportFilename('   ', DateTime.utc(2026, 11, 11)),
      'container-20261111000000.log',
    );
  });
}
