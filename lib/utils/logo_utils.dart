/// Logo 工具类，用于根据容器名称或镜像名称匹配对应的 logo
class LogoUtils {
  /// 所有可用的 logo 文件名（不含扩展名）
  static const List<String> _logoNames = [
    'audiobookshelf',
    'byte-muse',
    'code-server',
    'cookiecloud',
    'docker-copilot',
    'embyserver',
    'fndesk',
    'fntv',
    'it-tools',
    'iyuu',
    'jellyfin',
    'lucky',
    'mdc-ng',
    'media-saber',
    'moviepilot',
    'mt-photos',
    'mysql',
    'next-chat',
    'one-api',
    'one-hub',
    'postgres',
    'qbittorrent',
    'qd',
    'qinglong',
    'redis',
    'rich-dog',
    'sub-store',
    'sun-panel',
    'transmission',
  ];

  /// 支持的图片格式
  static const List<String> _imageExtensions = ['.png', '.jpg', '.webp', '.svg'];

  /// 镜像名称别名映射（用于处理常见的命名变体）
  static const Map<String, String> _imageAliases = {
    'postgresql': 'postgres',
    'postgresql-server': 'postgres',
    'postgres-db': 'postgres',
    'qbit': 'qbittorrent',
    'qbit-torrent': 'qbittorrent',
    'qbittorrent-nox': 'qbittorrent',
    'code-server': 'code-server',
    'codeserver': 'code-server',
    'caddy': 'code-server', // 某些情况下 code-server 可能被误识别
    'jellyfin-server': 'jellyfin',
    'emby-server': 'embyserver',
    'emby': 'embyserver',
    'iyuuplus': 'iyuu',
    'iyuu-plus': 'iyuu',
    'substore': 'sub-store',
    'substore-proxy': 'sub-store',
    'sub-store-proxy': 'sub-store',
    'onedev': 'one-hub',
    'onedev-server': 'one-hub',
    'one-dev': 'one-hub',
    'openai': 'one-api',
    'oneapi': 'one-api',
    'one-api-server': 'one-api',
    'nextcloud': 'next-chat', // 注意：这个可能需要根据实际情况调整
    'next-chat-server': 'next-chat',
    'chatgpt': 'next-chat',
    'chatgpt-next': 'next-chat',
    'media-saber': 'media-saber',
    'mediasaber': 'media-saber',
    'movie-pilot': 'moviepilot',
    'moviepilot-server': 'moviepilot',
    'mtphotos': 'mt-photos',
    'mt-photos-server': 'mt-photos',
    'sunpanel': 'sun-panel',
    'sun-panel-server': 'sun-panel',
    'mdcng': 'mdc-ng',
    'mdc-ng-server': 'mdc-ng',
    'richdog': 'rich-dog',
    'rich-dog-server': 'rich-dog',
    'qinglong-server': 'qinglong',
    'ql': 'qinglong',
    'qinglong-plus': 'qinglong',
    'transmission-daemon': 'transmission',
    'transmission-server': 'transmission',
    'transmission-web': 'transmission',
  };

  /// 根据容器名称或镜像名称获取 logo 路径
  /// 
  /// 匹配规则：
  /// 1. 首先尝试匹配容器名称
  /// 2. 如果失败，尝试从镜像名称中提取关键词进行匹配
  /// 3. 如果都失败，返回 null
  static String? getLogoPath(String? containerName, String? imageName) {
    // 清理输入，转换为小写并移除特殊字符
    final cleanContainerName = _cleanName(containerName);
    final cleanImageName = _cleanName(imageName);

    // 1. 尝试匹配容器名称
    if (cleanContainerName != null) {
      final matchedLogo = _findMatchingLogo(cleanContainerName);
      if (matchedLogo != null) {
        return matchedLogo;
      }
    }

    // 2. 尝试从镜像名称中提取关键词
    if (cleanImageName != null) {
      // 提取镜像名称中的关键词（通常是镜像名，不包含标签和仓库路径）
      final imageKeywords = _extractKeywords(cleanImageName);
      for (final keyword in imageKeywords) {
        final matchedLogo = _findMatchingLogo(keyword);
        if (matchedLogo != null) {
          return matchedLogo;
        }
      }
    }

    return null;
  }

  /// 清理名称，移除特殊字符并转换为小写
  static String? _cleanName(String? name) {
    if (name == null || name.isEmpty) return null;
    return name.toLowerCase().trim();
  }

  /// 从镜像名称中提取关键词
  /// 例如：library/mysql:latest -> [mysql]
  ///      docker.io/redis:alpine -> [redis]
  static List<String> _extractKeywords(String imageName) {
    // 移除仓库路径和标签
    String name = imageName;
    
    // 移除标签（:latest, :alpine 等）
    if (name.contains(':')) {
      name = name.split(':').first;
    }
    
    // 移除仓库路径（docker.io/, library/ 等）
    if (name.contains('/')) {
      name = name.split('/').last;
    }
    
    // 移除可能的版本号或特殊后缀
    name = name.replaceAll(RegExp(r'[^a-z0-9-]'), '-');
    
    return [name];
  }

  /// 查找匹配的 logo
  static String? _findMatchingLogo(String name) {
    // 1. 检查别名映射
    final normalizedName = _normalizeName(name);
    for (final entry in _imageAliases.entries) {
      if (normalizedName.contains(_normalizeName(entry.key)) || 
          name.contains(entry.key)) {
        return _getLogoPathWithExtension(entry.value);
      }
    }

    // 2. 直接匹配
    for (final logoName in _logoNames) {
      if (name.contains(logoName) || logoName.contains(name)) {
        return _getLogoPathWithExtension(logoName);
      }
    }

    // 3. 模糊匹配：处理常见的命名变体
    for (final logoName in _logoNames) {
      final normalizedLogoName = _normalizeName(logoName);
      if (normalizedName.contains(normalizedLogoName) || 
          normalizedLogoName.contains(normalizedName)) {
        return _getLogoPathWithExtension(logoName);
      }
    }

    return null;
  }

  /// 标准化名称，处理常见的命名变体
  static String _normalizeName(String name) {
    return name
        .replaceAll('-', '')
        .replaceAll('_', '')
        .replaceAll(' ', '')
        .toLowerCase();
  }

  /// 获取带扩展名的 logo 路径
  /// 按优先级尝试：png, jpg, webp, svg
  static String? _getLogoPathWithExtension(String logoName) {
    // 已知的扩展名映射
    final extensionMap = {
      'byte-muse': '.jpg',
      'it-tools': '.webp',
      'qbittorrent': '.webp',
      'sub-store': '.webp',
      'qinglong': '.svg',
      'rich-dog': '.svg',
    };

    // 如果知道确切的扩展名，直接返回
    if (extensionMap.containsKey(logoName)) {
      return 'assets/logos/$logoName${extensionMap[logoName]}';
    }

    // 否则按优先级尝试
    for (final ext in _imageExtensions) {
      final path = 'assets/logos/$logoName$ext';
      // 注意：这里无法在运行时检查文件是否存在，所以返回第一个可能的路径
      // 实际使用时，widget 会处理加载失败的情况
      if (ext == '.png') {
        return path; // 默认返回 png
      }
    }

    return 'assets/logos/$logoName.png'; // 默认返回 png
  }

  /// 获取所有可用的 logo 路径（用于调试或测试）
  static List<String> getAllLogoPaths() {
    return _logoNames
        .map((name) => _getLogoPathWithExtension(name))
        .whereType<String>()
        .toList();
  }
}
