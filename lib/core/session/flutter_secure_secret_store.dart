import 'package:docker_copilot_app/core/session/secret_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class FlutterSecureSecretStore implements SecretStore {
  FlutterSecureSecretStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _prefix = 'dc_server_secret_';

  final FlutterSecureStorage _storage;

  String _key(String key) => '$_prefix$key';

  @override
  Future<String?> read(String key) => _storage.read(key: _key(key));

  @override
  Future<void> write(String key, String value) {
    return _storage.write(key: _key(key), value: value);
  }

  @override
  Future<void> delete(String key) => _storage.delete(key: _key(key));
}
