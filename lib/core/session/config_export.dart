import 'dart:convert';

import 'package:docker_copilot_app/core/session/server_profile.dart';

class ImportedServer {
  const ImportedServer({
    required this.idV2,
    required this.server,
    required this.displayName,
    required this.avatarPath,
  });

  final String idV2;
  final String server;
  final String displayName;
  final String avatarPath;
}

/// 与 Swift 客户端兼容的配置导出格式；永不包含 password/token/securityKey。
String exportServerConfig(List<ServerProfile> servers, {DateTime? now}) {
  final payload = {
    'users': servers
        .map(
          (profile) => {
            'idV2': profile.id,
            'server': profile.host,
            'serverDisplayName': profile.displayName,
            'logoPath': profile.avatarPath,
            'type': 0,
          },
        )
        .toList(),
    'version': '1.0',
    'exportDate': (now ?? DateTime.now()).toUtc().toIso8601String(),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

List<ImportedServer> parseServerConfig(String source) {
  final decoded = jsonDecode(source);
  final rawUsers = decoded is Map ? decoded['users'] : decoded;
  if (rawUsers is! List) {
    throw const FormatException('配置 JSON 缺少 users 数组');
  }

  final result = <ImportedServer>[];
  for (final raw in rawUsers) {
    if (raw is! Map) continue;
    final server = raw['server']?.toString().trim() ?? '';
    if (server.isEmpty) continue;
    result.add(
      ImportedServer(
        idV2: raw['idV2']?.toString() ?? '',
        server: server,
        displayName: raw['serverDisplayName']?.toString().trim() ?? '',
        avatarPath: raw['logoPath']?.toString() ?? '',
      ),
    );
  }
  if (result.isEmpty) {
    throw const FormatException('配置中没有可导入的服务器');
  }
  return result;
}
