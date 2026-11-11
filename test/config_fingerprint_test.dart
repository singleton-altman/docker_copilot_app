import 'package:docker_copilot_app/utils/config_fingerprint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('computes the standard SHA-256 vector', () {
    expect(
      sha256Hex('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });

  test('matches fingerprints case-insensitively and trims whitespace', () {
    const content = 'services:\n  web:\n    image: nginx\n';
    final fingerprint = sha256Hex(content);

    expect(contentMatchesFingerprint(content, fingerprint), isTrue);
    expect(
      contentMatchesFingerprint(content, '  ${fingerprint.toUpperCase()} '),
      isTrue,
    );
    expect(
        contentMatchesFingerprint('$content# changed\n', fingerprint), isFalse);
    expect(contentMatchesFingerprint(content, ''), isFalse);
  });
}
