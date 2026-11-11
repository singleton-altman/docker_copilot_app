import 'package:docker_copilot_app/core/diagnostics/crash_log_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('redacts credentials and preserves diagnostic text', () {
    final text = sanitizeCrashText(
      'Authorization: Bearer secret-value\n'
      'securityKey=abc123 request failed\n'
      'password: hunter2',
    );

    expect(text, contains('Authorization: <redacted>'));
    expect(text, contains('securityKey=<redacted>'));
    expect(text, contains('password: <redacted>'));
    expect(text, isNot(contains('secret-value')));
    expect(text, isNot(contains('abc123')));
    expect(text, isNot(contains('hunter2')));
    expect(text, contains('request failed'));
  });

  test('caps oversized messages', () {
    final text = sanitizeCrashText('x' * 20, maxLength: 10);

    expect(text, '${'x' * 10}…');
  });

  test('serializes and restores a crash entry', () {
    const entry = CrashLogEntry(
      time: '2026-11-11T00:00:00Z',
      source: 'FlutterError',
      message: 'boom',
      stack: 'stack',
    );

    final restored = CrashLogEntry.fromStored(entry.toStored());

    expect(restored?.time, entry.time);
    expect(restored?.source, entry.source);
    expect(restored?.message, entry.message);
    expect(restored?.stack, entry.stack);
  });
}
