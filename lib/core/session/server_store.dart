import 'dart:convert';

import 'package:docker_copilot_app/core/session/key_value_store.dart';
import 'package:docker_copilot_app/core/session/secret_store.dart';
import 'package:docker_copilot_app/core/session/server_profile.dart';
import 'package:docker_copilot_app/core/session/server_url.dart';

class ServerStore {
  ServerStore(this._store, this._secretStore);

  static const serversKey = 'dc_servers_v1';
  static const activeIdKey = 'dc_active_server_id';
  static const legacyHostKey = 'dc_config_key';
  static const legacySecretKey = 'dc_config_value';

  final KeyValueStore _store;
  final SecretStore _secretStore;
  var _secretAvailable = true;

  String _secretKey(String id) => 'server:$id';

  Future<List<ServerProfile>> loadAll() async {
    final decoded = _decode(_store.read(serversKey));
    if (decoded.isNotEmpty) {
      return _resolveSecrets(decoded);
    }

    final migrated = await _migrateLegacy();
    return migrated == null ? <ServerProfile>[] : [migrated];
  }

  Future<ServerProfile?> active() async {
    final profiles = await loadAll();
    if (profiles.isEmpty) return null;

    final activeId = _store.read(activeIdKey);
    if (activeId is String) {
      for (final profile in profiles) {
        if (profile.id == activeId) return profile;
      }
    }
    return null;
  }

  Future<ServerProfile> upsert({
    String? id,
    required String host,
    required String securityKey,
    String? name,
  }) async {
    final profiles = await loadAll();
    final normalizedHost = normalizeServerHost(host);
    final byId = id == null ? -1 : profiles.indexWhere((item) => item.id == id);
    final byHost = profiles.indexWhere((item) => item.host == normalizedHost);
    final index = byId >= 0 ? byId : byHost;
    final existing = index >= 0 ? profiles[index] : null;

    final profile = ServerProfile(
      id: existing?.id ?? id ?? newServerId(),
      host: normalizedHost,
      securityKey: securityKey,
      name: name ?? existing?.name ?? '',
      avatarPath: existing?.avatarPath ?? '',
      createdAt: existing?.createdAt ?? DateTime.now(),
      lastUsedAt: DateTime.now(),
    );

    if (_secretAvailable) {
      try {
        await _secretStore.write(_secretKey(profile.id), securityKey);
      } catch (_) {
        _secretAvailable = false;
      }
    }
    if (index >= 0) {
      profiles[index] = profile;
    } else {
      profiles.add(profile);
    }

    await _writeAll(profiles);
    await _activate(profile);
    return profile;
  }

  Future<ServerProfile?> setActive(String id) async {
    final profiles = await loadAll();
    for (final profile in profiles) {
      if (profile.id == id) {
        final updated = profile.copyWith(lastUsedAt: DateTime.now());
        final index = profiles.indexOf(profile);
        profiles[index] = updated;
        await _writeAll(profiles);
        await _activate(updated);
        return updated;
      }
    }
    return null;
  }

  /// 导入纯配置：按 host 合并；不覆盖已有密钥，新配置密钥为空。
  Future<ServerProfile> importProfile({
    String? id,
    required String host,
    String name = '',
    String avatarPath = '',
  }) async {
    final profiles = await loadAll();
    final normalizedHost = normalizeServerHost(host);
    final index = profiles.indexWhere((item) => item.host == normalizedHost);
    if (index >= 0) {
      final existing = profiles[index];
      final updated = existing.copyWith(
        name: name.isEmpty ? existing.name : name,
        avatarPath: avatarPath.isEmpty ? existing.avatarPath : avatarPath,
      );
      profiles[index] = updated;
      await _writeAll(profiles);
      return updated;
    }

    final importedId =
        id != null && id.isNotEmpty && !profiles.any((item) => item.id == id)
            ? id
            : newServerId();
    final profile = ServerProfile(
      id: importedId,
      host: normalizedHost,
      securityKey: '',
      name: name,
      avatarPath: avatarPath,
      createdAt: DateTime.now(),
      lastUsedAt: DateTime.now(),
    );
    profiles.add(profile);
    await _writeAll(profiles);
    return profile;
  }

  Future<void> updateAvatar(String id, String avatarPath) async {
    final profiles = await loadAll();
    final index = profiles.indexWhere((item) => item.id == id);
    if (index < 0) return;
    profiles[index] = profiles[index].copyWith(avatarPath: avatarPath);
    await _writeAll(profiles);
  }

  Future<void> remove(String id) async {
    final profiles = await loadAll();
    final removed = profiles.where((item) => item.id == id).toList();
    if (removed.isEmpty) return;

    profiles.removeWhere((item) => item.id == id);
    await _writeAll(profiles);
    if (_secretAvailable) {
      try {
        await _secretStore.delete(_secretKey(id));
      } catch (_) {
        _secretAvailable = false;
      }
    }

    final activeId = _store.read(activeIdKey);
    if (activeId == id) {
      await clearActive();
    }
  }

  Future<void> clearActive() async {
    await _store.remove(activeIdKey);
    await _store.remove(legacyHostKey);
    await _store.remove(legacySecretKey);
  }

  Future<ServerProfile?> _migrateLegacy() async {
    final host = _store.read(legacyHostKey);
    final securityKey = _store.read(legacySecretKey);
    if (host is! String ||
        host.trim().isEmpty ||
        securityKey is! String ||
        securityKey.isEmpty) {
      return null;
    }

    final profile = ServerProfile(
      id: newServerId(),
      host: normalizeServerHost(host),
      securityKey: securityKey,
      createdAt: DateTime.now(),
      lastUsedAt: DateTime.now(),
    );
    if (_secretAvailable) {
      try {
        await _secretStore.write(_secretKey(profile.id), securityKey);
      } catch (_) {
        _secretAvailable = false;
      }
    }
    await _writeAll([profile]);
    await _activate(profile);
    if (_secretAvailable) {
      await _store.remove(legacySecretKey);
    }
    return profile;
  }

  Future<void> _activate(ServerProfile profile) async {
    await _store.write(activeIdKey, profile.id);
    await _store.write(legacyHostKey, profile.host);
    if (_secretAvailable) {
      await _store.remove(legacySecretKey);
    }
  }

  Future<void> _writeAll(List<ServerProfile> profiles) {
    final encoded = jsonEncode(
      profiles
          .map(
            (item) =>
                _secretAvailable ? item.toJson() : item.toJsonWithSecret(),
          )
          .toList(),
    );
    return _store.write(serversKey, encoded);
  }

  List<ServerProfile> _decode(Object? raw) {
    if (raw is! String || raw.isEmpty) return <ServerProfile>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <ServerProfile>[];
      return decoded
          .whereType<Map>()
          .map(
              (item) => ServerProfile.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.id.isNotEmpty && item.host.isNotEmpty)
          .toList();
    } catch (_) {
      return <ServerProfile>[];
    }
  }

  Future<List<ServerProfile>> _resolveSecrets(
    List<ServerProfile> profiles,
  ) async {
    var migrated = false;
    final resolved = <ServerProfile>[];
    for (final profile in profiles) {
      if (!_secretAvailable) {
        resolved.add(profile);
        continue;
      }
      String? secret;
      try {
        secret = await _secretStore.read(_secretKey(profile.id));
      } catch (_) {
        _secretAvailable = false;
        resolved.add(profile);
        continue;
      }
      if ((secret == null || secret.isEmpty) &&
          profile.securityKey.isNotEmpty) {
        secret = profile.securityKey;
        try {
          await _secretStore.write(_secretKey(profile.id), secret);
          migrated = true;
        } catch (_) {
          _secretAvailable = false;
        }
      }
      resolved.add(profile.copyWith(securityKey: secret ?? ''));
    }
    if (migrated) {
      await _writeAll(resolved);
    }
    return resolved;
  }
}
