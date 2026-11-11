import 'package:docker_copilot_app/core/session/config_export.dart';
import 'package:docker_copilot_app/core/session/server_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final profiles = [
    const ServerProfile(
      id: 'id-1',
      host: 'https://nas.example',
      securityKey: 'super-secret',
      name: '家里 NAS',
      avatarPath: '/avatars/nas.jpg',
    ),
    const ServerProfile(
      id: 'id-2',
      host: 'https://vps.example',
      securityKey: 'another-secret',
      name: '',
    ),
  ];

  test('exports Swift-compatible config without credentials', () {
    final json = exportServerConfig(
      profiles,
      now: DateTime.utc(2026, 11, 11, 12),
    );

    expect(json, contains('"version": "1.0"'));
    expect(json, contains('"idV2": "id-1"'));
    expect(json, contains('"server": "https://nas.example"'));
    expect(json, contains('"serverDisplayName": "家里 NAS"'));
    expect(json, contains('"logoPath": "/avatars/nas.jpg"'));
    expect(json, contains('"exportDate": "2026-11-11T12:00:00.000Z"'));
    expect(json, isNot(contains('super-secret')));
    expect(json, isNot(contains('another-secret')));
    expect(json, isNot(contains('securityKey')));
    expect(json, isNot(contains('password')));
    expect(json, isNot(contains('token')));
  });

  test('parses wrapped and legacy top-level-array configs', () {
    final wrapped = parseServerConfig('''
{"users":[
  {"idV2":"a","server":"https://a.example","serverDisplayName":"A","logoPath":"/a.jpg"},
  {"server":"https://b.example"}
]}
''');
    final legacy = parseServerConfig('''
[{"server":"https://legacy.example","password":"ignored"}]
''');

    expect(wrapped, hasLength(2));
    expect(wrapped.first.idV2, 'a');
    expect(wrapped.first.displayName, 'A');
    expect(wrapped.first.avatarPath, '/a.jpg');
    expect(wrapped.last.idV2, isEmpty);
    expect(legacy.single.server, 'https://legacy.example');
  });

  test('rejects malformed or empty configs', () {
    expect(() => parseServerConfig('{"foo":1}'), throwsFormatException);
    expect(
      () => parseServerConfig('{"users":[]}'),
      throwsFormatException,
    );
    expect(
      () => parseServerConfig('[{"server":"   "}]'),
      throwsFormatException,
    );
  });
}
