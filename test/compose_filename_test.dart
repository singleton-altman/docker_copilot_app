import 'package:docker_copilot_app/utils/compose_filename.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts single-level compose and dotenv names', () {
    expect(isValidComposeFilename('app.yaml'), isTrue);
    expect(isValidComposeFilename('app.yml'), isTrue);
    expect(isValidComposeFilename('.env'), isTrue);
    expect(isValidComposeFilename('.env.production'), isTrue);
    expect(isValidComposeFilename('my-stack_2.yaml'), isTrue);
  });

  test('rejects paths, nested names and unsupported extensions', () {
    expect(isValidComposeFilename(''), isFalse);
    expect(isValidComposeFilename('sub/app.yaml'), isFalse);
    expect(isValidComposeFilename(r'sub\app.yaml'), isFalse);
    expect(isValidComposeFilename('../app.yaml'), isFalse);
    expect(isValidComposeFilename('app.json'), isFalse);
    expect(isValidComposeFilename('app yaml'), isFalse);
  });

  test('sanitizes imported filenames without allowing paths', () {
    expect(sanitizeComposeImportFilename('/tmp/my app.yaml'), 'my-app.yaml');
    expect(sanitizeComposeImportFilename(r'C:\tmp\stack.yml'), 'stack.yml');
    expect(sanitizeComposeImportFilename('../应用.yaml'), '--.yaml');
    expect(sanitizeComposeImportFilename('app.json'), '');
  });

  test('only compose YAML files are importable', () {
    expect(isImportableComposeFilename('app.yaml'), isTrue);
    expect(isImportableComposeFilename('APP.YML'), isTrue);
    expect(isImportableComposeFilename('.env'), isFalse);
    expect(isImportableComposeFilename('app.json'), isFalse);
  });
}
