import 'package:dio/dio.dart';
import 'package:docker_copilot_app/model/docker_tag_model.dart';

/// Docker Tag 错误类型
class DockerTagError implements Exception {
  final String message;
  final dynamic underlyingError;

  DockerTagError(this.message, [this.underlyingError]);

  @override
  String toString() => message;
}

/// Docker Tag 获取服务
class DockerTagService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
  ));

  /// 从 Docker Hub 获取镜像的所有 tags（详细信息）
  /// 
  /// [imageName] 镜像名称（如 "nginx" 或 "username/imagename"）
  /// [pageSize] 每页返回的数量（默认 100）
  Future<List<DockerHubTag>> fetchDockerHubTags(
    String imageName, {
    int pageSize = 100,
  }) async {
    try {
      // 解析镜像名称
      final components = imageName.split('/');
      final String namespace;
      final String repository;

      if (components.length == 1) {
        // 官方镜像（如 "nginx"）
        namespace = 'library';
        repository = components[0];
      } else if (components.length == 2) {
        // 用户镜像（如 "username/imagename"）
        namespace = components[0];
        repository = components[1];
      } else {
        throw DockerTagError('镜像名称格式无效: $imageName');
      }

      // 构建 URL
      final url =
          'https://hub.docker.com/v2/repositories/$namespace/$repository/tags?page_size=$pageSize';

      // 发送请求
      final response = await _dio.get(url);

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        final tagResponse = DockerHubTagsResponse.fromJson(response.data);
        return tagResponse.results;
      } else {
        throw DockerTagError('HTTP 错误: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw DockerTagError('网络超时，请检查网络连接', e);
      } else if (e.response != null) {
        throw DockerTagError('HTTP 错误: ${e.response?.statusCode}', e);
      } else {
        throw DockerTagError('网络错误: ${e.message}', e);
      }
    } catch (e) {
      if (e is DockerTagError) rethrow;
      throw DockerTagError('获取标签失败: ${e.toString()}', e);
    }
  }

  /// 从 Docker Registry API v2 获取镜像的所有 tags（仅名称）
  /// 
  /// [imageName] 镜像名称
  /// [registry] Registry 地址（默认为 Docker Hub）
  Future<List<String>> fetchRegistryTags(
    String imageName, {
    String registry = 'registry.hub.docker.com',
  }) async {
    try {
      // 处理官方镜像名称
      var name = imageName;
      final isDockerHub = registry == 'registry.hub.docker.com' || registry.contains('docker.io');

      if (isDockerHub && !imageName.contains('/')) {
        name = 'library/$imageName';
      }

      // 构建 URL
      final url = 'https://$registry/v2/$name/tags/list';

      // 如果是 Docker Hub，需要获取 token
      final headers = <String, String>{};
      if (isDockerHub) {
        try {
          final token = await _getRegistryToken(imageName: name);
          headers['Authorization'] = 'Bearer $token';
        } catch (e) {
          // Token 获取失败，尝试匿名访问
          print('Failed to get token, trying anonymous access: $e');
        }
      }

      // 发送请求
      final response = await _dio.get(
        url,
        options: Options(headers: headers),
      );

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        final tagResponse = DockerRegistryTagsResponse.fromJson(response.data);
        return tagResponse.tags;
      } else if (response.statusCode == 401 && !isDockerHub) {
        throw DockerTagError('私有仓库需要认证');
      } else {
        throw DockerTagError('HTTP 错误: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw DockerTagError('网络超时，请检查网络连接', e);
      } else if (e.response != null) {
        throw DockerTagError('HTTP 错误: ${e.response?.statusCode}', e);
      } else {
        throw DockerTagError('网络错误: ${e.message}', e);
      }
    } catch (e) {
      if (e is DockerTagError) rethrow;
      throw DockerTagError('获取标签失败: ${e.toString()}', e);
    }
  }

  /// 获取 Docker Registry 访问 token
  Future<String> _getRegistryToken({required String imageName}) async {
    try {
      final url =
          'https://auth.docker.io/token?service=registry.docker.io&scope=repository:$imageName:pull';

      final response = await _dio.get(url);

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        final json = response.data as Map<String, dynamic>;
        final token = json['token'] as String?;
        if (token == null) {
          throw DockerTagError('认证失败: token 为空');
        }
        return token;
      } else {
        throw DockerTagError('认证失败: HTTP ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw DockerTagError('获取 token 失败: ${e.message}', e);
    } catch (e) {
      throw DockerTagError('获取 token 失败: ${e.toString()}', e);
    }
  }

  /// 获取镜像的详细信息（星标、下载次数、作者等）
  Future<DockerImageInfo> fetchImageInfo(String imageName) async {
    try {
      // 解析镜像名称
      final components = imageName.split('/');
      final String namespace;
      final String repository;

      if (components.length == 1) {
        // 官方镜像（如 "nginx"）
        namespace = 'library';
        repository = components[0];
      } else if (components.length == 2) {
        // 用户镜像（如 "username/imagename"）
        namespace = components[0];
        repository = components[1];
      } else {
        throw DockerTagError('镜像名称格式无效: $imageName');
      }

      // 构建 URL
      final url = 'https://hub.docker.com/v2/repositories/$namespace/$repository';

      // 发送请求
      final response = await _dio.get(url);

      if (response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300) {
        return DockerImageInfo.fromJson(response.data);
      } else {
        throw DockerTagError('HTTP 错误: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw DockerTagError('网络超时，请检查网络连接', e);
      } else if (e.response != null) {
        throw DockerTagError('HTTP 错误: ${e.response?.statusCode}', e);
      } else {
        throw DockerTagError('网络错误: ${e.message}', e);
      }
    } catch (e) {
      if (e is DockerTagError) rethrow;
      throw DockerTagError('获取镜像信息失败: ${e.toString()}', e);
    }
  }

  /// 提取常用的 tags（从详细列表中提取）
  List<String> extractCommonTags(List<DockerHubTag> tags) {
    final commonPatterns = ['latest', 'stable', 'alpine', 'slim'];
    final result = <String>[];

    // 添加常见标签
    for (final pattern in commonPatterns) {
      final tag = tags.firstWhere(
        (t) => t.name == pattern,
        orElse: () => DockerHubTag(name: ''),
      );
      if (tag.name.isNotEmpty) {
        result.add(tag.name);
      }
    }

    // 添加版本号标签（如 1.25, 2.0 等）
    final versionPattern = RegExp(r'^\d+\.\d+$');
    final versionTags = tags
        .where((tag) => versionPattern.hasMatch(tag.name))
        .take(5)
        .map((tag) => tag.name)
        .toList();

    result.addAll(versionTags);

    return result;
  }
}
