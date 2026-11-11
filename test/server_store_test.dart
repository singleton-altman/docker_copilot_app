import 'package:docker_copilot_app/core/session/key_value_store.dart';
import 'package:docker_copilot_app/core/session/secret_store.dart';
import 'package:docker_copilot_app/core/session/server_store.dart';
import 'package:docker_copilot_app/core/session/server_url.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object?> values = {};

  @override
  Object? read(String key) => values[key];

  @override
  Future<void> write(String key, Object? value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};
  bool failWrites = false;
  bool failReads = false;

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('secure storage unavailable');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('secure storage unavailable');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failWrites) throw StateError('secure storage unavailable');
    values.remove(key);
  }
}

ServerStore newStore([
  MemoryKeyValueStore? storage,
  MemorySecretStore? secrets,
]) {
  return ServerStore(
    storage ?? MemoryKeyValueStore(),
    secrets ?? MemorySecretStore(),
  );
}

void main() {
  test('migrates legacy single-server config', () async {
    final storage = MemoryKeyValueStore();
    final secrets = MemorySecretStore();
    await storage.write(ServerStore.legacyHostKey, 'example.com');
    await storage.write(ServerStore.legacySecretKey, 'legacy-secret');
    final store = newStore(storage, secrets);

    final profiles = await store.loadAll();
    final active = await store.active();

    expect(profiles, hasLength(1));
    expect(profiles.single.host, 'https://example.com');
    expect(profiles.single.securityKey, 'legacy-secret');
    expect(active?.id, profiles.single.id);
    expect(secrets.values.values, contains('legacy-secret'));
    expect(storage.values[ServerStore.legacySecretKey], isNull);
    expect(storage.values[ServerStore.serversKey],
        isNot(contains('legacy-secret')));
  });

  test('upsert same host updates the existing profile and keeps its id',
      () async {
    final store = newStore();

    final first = await store.upsert(
      host: 'example.com',
      securityKey: 'first',
    );
    final second = await store.upsert(
      host: 'https://example.com/',
      securityKey: 'second',
    );

    final profiles = await store.loadAll();
    expect(profiles, hasLength(1));
    expect(second.id, first.id);
    expect(profiles.single.securityKey, 'second');
    expect((await store.active())?.id, first.id);
  });

  test('adding a server activates it and keeps previous profiles', () async {
    final store = newStore();

    await store.upsert(host: 'a.example', securityKey: 'a-secret');
    final second = await store.upsert(
      host: 'b.example',
      securityKey: 'b-secret',
    );

    expect(await store.loadAll(), hasLength(2));
    expect((await store.active())?.id, second.id);
  });

  test('removing the active server clears the active pointer', () async {
    final store = newStore();

    await store.upsert(
      host: 'a.example',
      securityKey: 'a-secret',
    );
    final second = await store.upsert(
      host: 'b.example',
      securityKey: 'b-secret',
    );

    await store.remove(second.id);

    expect(await store.loadAll(), hasLength(1));
    expect(await store.active(), isNull);
  });

  test('setActive restores an explicit active server', () async {
    final store = newStore();
    final first = await store.upsert(
      host: 'a.example',
      securityKey: 'a-secret',
    );
    await store.upsert(host: 'b.example', securityKey: 'b-secret');
    await store.clearActive();
    expect(await store.active(), isNull);

    await store.setActive(first.id);

    expect((await store.active())?.id, first.id);
  });

  test('corrupt profile data falls back to legacy config', () async {
    final storage = MemoryKeyValueStore();
    await storage.write(ServerStore.serversKey, 'not-json');
    await storage.write(ServerStore.legacyHostKey, 'legacy.example');
    await storage.write(ServerStore.legacySecretKey, 'legacy-secret');
    final store = newStore(storage, MemorySecretStore());

    final profiles = await store.loadAll();

    expect(profiles, hasLength(1));
    expect(profiles.single.host, 'https://legacy.example');
  });

  test('stores secrets outside the Hive profile JSON', () async {
    final storage = MemoryKeyValueStore();
    final secrets = MemorySecretStore();
    final store = newStore(storage, secrets);

    final profile = await store.upsert(
      host: 'example.com',
      securityKey: 'super-secret',
    );

    expect(secrets.values['server:${profile.id}'], 'super-secret');
    expect(
      storage.values[ServerStore.serversKey],
      isNot(contains('super-secret')),
    );
  });

  test('migrates a legacy securityKey from profile JSON', () async {
    final storage = MemoryKeyValueStore();
    final secrets = MemorySecretStore();
    final store = newStore(storage, secrets);
    final created = await store.upsert(
      host: 'example.com',
      securityKey: 'legacy-json-secret',
    );
    // 模拟旧版本：把密钥重新写回 profile JSON。
    await storage.write(
      ServerStore.serversKey,
      '[{"id":"${created.id}","host":"https://example.com","securityKey":"legacy-json-secret"}]',
    );
    secrets.values.clear();
    final reloaded = newStore(storage, secrets);

    final profiles = await reloaded.loadAll();

    expect(profiles.single.securityKey, 'legacy-json-secret');
    expect(secrets.values['server:${created.id}'], 'legacy-json-secret');
    expect(
      storage.values[ServerStore.serversKey],
      isNot(contains('legacy-json-secret')),
    );
  });

  test('removing a server deletes its secret', () async {
    final secrets = MemorySecretStore();
    final store = newStore(MemoryKeyValueStore(), secrets);
    final profile = await store.upsert(
      host: 'example.com',
      securityKey: 'secret',
    );

    await store.remove(profile.id);

    expect(secrets.values, isEmpty);
  });

  test('falls back to Hive secrets when secure storage is unavailable',
      () async {
    final storage = MemoryKeyValueStore();
    final failing = MemorySecretStore()..failWrites = true;
    final store = newStore(storage, failing);

    await store.upsert(host: 'example.com', securityKey: 'fallback-secret');

    expect(
      storage.values[ServerStore.serversKey],
      contains('fallback-secret'),
    );

    final reload = newStore(storage, MemorySecretStore()..failReads = true);
    final profiles = await reload.loadAll();
    expect(profiles.single.securityKey, 'fallback-secret');
  });

  test('importProfile merges by host and preserves existing secret', () async {
    final secrets = MemorySecretStore();
    final store = newStore(MemoryKeyValueStore(), secrets);
    final existing = await store.upsert(
      host: 'example.com',
      securityKey: 'keep-me',
    );

    final imported = await store.importProfile(
      id: 'imported-id',
      host: 'https://example.com/',
      name: '导入名称',
    );
    final reloaded = await store.loadAll();

    expect(imported.id, existing.id);
    expect(reloaded.single.name, '导入名称');
    expect(reloaded.single.securityKey, 'keep-me');
    expect(secrets.values['server:${existing.id}'], 'keep-me');
  });

  test('importProfile creates a new server without credentials', () async {
    final secrets = MemorySecretStore();
    final store = newStore(MemoryKeyValueStore(), secrets);

    final imported = await store.importProfile(
      id: 'imported-id',
      host: 'new.example',
      name: '新服务器',
    );
    final reloaded = await store.loadAll();

    expect(imported.id, 'imported-id');
    expect(reloaded.single.securityKey, isEmpty);
    expect(reloaded.single.name, '新服务器');
    expect(secrets.values, isEmpty);
  });

  group('normalizeServerHost', () {
    test('adds https when scheme is missing', () {
      expect(normalizeServerHost('example.com'), 'https://example.com');
    });

    test('keeps http and strips trailing slash', () {
      expect(
        normalizeServerHost('http://192.168.1.2:12712/'),
        'http://192.168.1.2:12712',
      );
    });

    test('strips the web manager path', () {
      expect(
        normalizeServerHost('https://example.com/manager'),
        'https://example.com',
      );
      expect(
        normalizeServerHost('https://example.com/manager/'),
        'https://example.com',
      );
    });

    test('normalizes scheme case and manager subpaths', () {
      expect(
        normalizeServerHost('HTTPS://Example.com/manager/dashboard'),
        'https://example.com/dashboard',
      );
    });

    test('keeps custom reverse-proxy subpaths', () {
      expect(
        normalizeServerHost('https://example.com/docker/'),
        'https://example.com/docker',
      );
    });

    test('drops query and fragment', () {
      expect(
        normalizeServerHost('https://example.com/api?token=secret#frag'),
        'https://example.com/api',
      );
    });

    test('returns empty input unchanged', () {
      expect(normalizeServerHost('   '), '');
    });

    test('rejects unsupported schemes and invalid hosts', () {
      expect(normalizeServerHost('ftp://example.com'), '');
      expect(normalizeServerHost('file:///tmp/socket'), '');
      expect(normalizeServerHost('https://bad host'), '');
    });
  });
}
