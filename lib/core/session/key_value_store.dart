/// 最小键值存储接口。生产实现走 Hive，测试使用内存实现。
abstract class KeyValueStore {
  Object? read(String key);

  Future<void> write(String key, Object? value);

  Future<void> remove(String key);
}
