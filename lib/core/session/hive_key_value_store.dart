import 'package:docker_copilot_app/core/session/key_value_store.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HiveKeyValueStore implements KeyValueStore {
  HiveKeyValueStore(this._box);

  final Box<dynamic> _box;

  @override
  Object? read(String key) => _box.get(key);

  @override
  Future<void> write(String key, Object? value) => _box.put(key, value);

  @override
  Future<void> remove(String key) => _box.delete(key);
}
