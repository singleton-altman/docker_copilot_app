import 'dart:math';

class ServerProfile {
  const ServerProfile({
    required this.id,
    required this.host,
    required this.securityKey,
    this.name = '',
    this.avatarPath = '',
    this.createdAt,
    this.lastUsedAt,
  });

  final String id;
  final String host;
  final String securityKey;
  final String name;
  final String avatarPath;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;

  String get displayName => name.trim().isNotEmpty ? name.trim() : host;

  ServerProfile copyWith({
    String? host,
    String? securityKey,
    String? name,
    String? avatarPath,
    DateTime? lastUsedAt,
  }) {
    return ServerProfile(
      id: id,
      host: host ?? this.host,
      securityKey: securityKey ?? this.securityKey,
      name: name ?? this.name,
      avatarPath: avatarPath ?? this.avatarPath,
      createdAt: createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'host': host,
        'name': name,
        'logoPath': avatarPath,
        'createdAt': createdAt?.toIso8601String(),
        'lastUsedAt': lastUsedAt?.toIso8601String(),
      };

  Map<String, dynamic> toJsonWithSecret() => {
        ...toJson(),
        'securityKey': securityKey,
      };

  factory ServerProfile.fromJson(Map<String, dynamic> json) {
    return ServerProfile(
      id: json['id'] as String? ?? newServerId(),
      host: json['host'] as String? ?? '',
      securityKey: json['securityKey'] as String? ?? '',
      name: json['name'] as String? ?? '',
      avatarPath: (json['logoPath'] ?? json['avatarPath']) as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      lastUsedAt: DateTime.tryParse(json['lastUsedAt'] as String? ?? ''),
    );
  }
}

String newServerId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex =
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
