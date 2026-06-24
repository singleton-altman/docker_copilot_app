/// Docker Hub Tag 模型
class DockerHubTag {
  final String name;
  final int? fullSize;
  final String? lastUpdated;

  DockerHubTag({
    required this.name,
    this.fullSize,
    this.lastUpdated,
  });

  factory DockerHubTag.fromJson(Map<String, dynamic> json) {
    return DockerHubTag(
      name: json['name'] as String,
      fullSize: json['full_size'] as int?,
      lastUpdated: json['last_updated'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'full_size': fullSize,
      'last_updated': lastUpdated,
    };
  }

  /// 格式化文件大小
  String get formattedSize {
    if (fullSize == null) return 'Unknown';
    final size = fullSize!;
    if (size >= 1000000000) {
      return '${(size / 1000000000).toStringAsFixed(1)}GB';
    } else if (size >= 1000000) {
      return '${(size / 1000000).toStringAsFixed(1)}MB';
    } else if (size >= 1000) {
      return '${(size / 1000).toStringAsFixed(1)}KB';
    } else {
      return '$size B';
    }
  }

  /// 格式化更新时间
  String get formattedDate {
    if (lastUpdated == null) return 'Unknown';
    try {
      final date = DateTime.parse(lastUpdated!);
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
          '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return lastUpdated!;
    }
  }
}

/// Docker Hub Tags 响应模型
class DockerHubTagsResponse {
  final int count;
  final String? next;
  final String? previous;
  final List<DockerHubTag> results;

  DockerHubTagsResponse({
    required this.count,
    this.next,
    this.previous,
    required this.results,
  });

  factory DockerHubTagsResponse.fromJson(Map<String, dynamic> json) {
    return DockerHubTagsResponse(
      count: json['count'] as int,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: (json['results'] as List)
          .map((e) => DockerHubTag.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Docker Registry Tags 响应模型
class DockerRegistryTagsResponse {
  final String name;
  final List<String> tags;

  DockerRegistryTagsResponse({
    required this.name,
    required this.tags,
  });

  factory DockerRegistryTagsResponse.fromJson(Map<String, dynamic> json) {
    return DockerRegistryTagsResponse(
      name: json['name'] as String,
      tags: (json['tags'] as List).map((e) => e as String).toList(),
    );
  }
}

/// Docker 镜像信息模型
class DockerImageInfo {
  final String name;
  final String namespace;
  final String? repository;
  final String? description;
  final int starCount;
  final int pullCount;
  final String? lastUpdated;
  final String? user;
  final bool isPrivate;
  final String? affiliation;

  DockerImageInfo({
    required this.name,
    required this.namespace,
    this.repository,
    this.description,
    required this.starCount,
    required this.pullCount,
    this.lastUpdated,
    this.user,
    required this.isPrivate,
    this.affiliation,
  });

  factory DockerImageInfo.fromJson(Map<String, dynamic> json) {
    return DockerImageInfo(
      name: json['name'] as String,
      namespace: json['namespace'] as String,
      repository: json['repository'] as String?,
      description: json['description'] as String?,
      starCount: json['star_count'] as int? ?? 0,
      pullCount: json['pull_count'] as int? ?? 0,
      lastUpdated: json['last_updated'] as String?,
      user: json['user'] as String?,
      isPrivate: json['is_private'] as bool? ?? false,
      affiliation: json['affiliation'] as String?,
    );
  }

  /// 格式化的下载次数
  String get formattedPullCount => _formatLargeNumber(pullCount);

  /// 格式化的星标数
  String get formattedStarCount => _formatLargeNumber(starCount);

  /// 作者/发布者信息
  String get publisher => user ?? namespace;

  /// Docker Hub 页面地址
  String get dockerHubURL => 'https://hub.docker.com/r/$namespace/$name';

  String _formatLargeNumber(int number) {
    if (number >= 1000000000) {
      return '${(number / 1000000000).toStringAsFixed(1)}B';
    } else if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else {
      return number.toString();
    }
  }
}
