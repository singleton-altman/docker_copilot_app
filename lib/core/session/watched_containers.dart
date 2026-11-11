class WatchedContainersData {
  const WatchedContainersData({required this.ids, required this.names});

  final List<String> ids;
  final Map<String, String> names;
}

WatchedContainersData decodeWatchedContainers(dynamic raw) {
  final ids = <String>[];
  final names = <String, String>{};
  if (raw is! List) return WatchedContainersData(ids: ids, names: names);

  for (final item in raw) {
    String? id;
    String? name;
    if (item is String) {
      id = item;
    } else if (item is Map) {
      id = item['id']?.toString();
      name = item['name']?.toString();
    }
    if (id == null || id.isEmpty || ids.contains(id)) continue;
    ids.add(id);
    if (name != null && name.trim().isNotEmpty) {
      names[id] = name.trim();
    }
  }
  return WatchedContainersData(ids: ids, names: names);
}

List<Map<String, String>> encodeWatchedContainers(
  Iterable<String> ids,
  Map<String, String> names,
) {
  return ids
      .map(
        (id) => {
          'id': id,
          if (names[id]?.isNotEmpty == true) 'name': names[id]!,
        },
      )
      .toList(growable: false);
}
