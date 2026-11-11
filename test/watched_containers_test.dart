import 'package:docker_copilot_app/core/session/watched_containers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodes legacy id-only lists', () {
    final data = decodeWatchedContainers(['a', 'b', 'a', '']);

    expect(data.ids, ['a', 'b']);
    expect(data.names, isEmpty);
  });

  test('decodes id and name records and tolerates malformed entries', () {
    final data = decodeWatchedContainers([
      {'id': 'a', 'name': 'web'},
      {'name': 'missing-id'},
      {'id': 'b', 'name': '  db  '},
      'c',
    ]);

    expect(data.ids, ['a', 'b', 'c']);
    expect(data.names, {'a': 'web', 'b': 'db'});
  });

  test('encodes names only when present', () {
    final encoded = encodeWatchedContainers(
      ['a', 'b'],
      {'a': 'web', 'b': ''},
    );

    expect(encoded, [
      {'id': 'a', 'name': 'web'},
      {'id': 'b'},
    ]);
  });
}
