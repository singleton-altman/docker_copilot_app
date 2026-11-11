import 'package:dio/dio.dart';

/// 客户端统一错误分类。页面只负责把 [ApiErrorKind] 映射成文案和操作，
/// 不再直接解析 DioException 或拼接原始错误字符串。
enum ApiErrorKind {
  network,
  timeout,
  unauthorized,
  business,
  decode,
  unsupported,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.businessCode,
  });

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final int? businessCode;

  bool get isUnauthorized => kind == ApiErrorKind.unauthorized;
  bool get isUnsupported => kind == ApiErrorKind.unsupported;

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final serverMessage = _serverMessage(error);

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException(
          kind: ApiErrorKind.timeout,
          message: '请求超时，请检查网络或服务端是否繁忙',
          statusCode: status,
        );
      case DioExceptionType.badCertificate:
        return ApiException(
          kind: ApiErrorKind.network,
          message: '证书校验失败，请检查服务端证书',
          statusCode: status,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          kind: ApiErrorKind.network,
          message: '无法连接到服务端，请检查地址与网络',
          statusCode: status,
        );
      case DioExceptionType.badResponse:
        if (status == 401 || status == 403) {
          return ApiException(
            kind: ApiErrorKind.unauthorized,
            message: serverMessage ?? '登录状态已失效，请重新登录',
            statusCode: status,
          );
        }
        if (status == 404 || status == 405) {
          return ApiException(
            kind: ApiErrorKind.unsupported,
            message: serverMessage ?? '服务端不支持该接口，请升级服务端',
            statusCode: status,
          );
        }
        return ApiException(
          kind: ApiErrorKind.business,
          message: serverMessage ?? '服务端返回异常状态码 ${status ?? '-'}',
          statusCode: status,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          kind: ApiErrorKind.cancelled,
          message: '请求已取消',
        );
      case DioExceptionType.unknown:
        return ApiException(
          kind: ApiErrorKind.network,
          message: serverMessage ?? '网络请求失败，请稍后重试',
          statusCode: status,
        );
    }
  }

  factory ApiException.decode(Object error) => const ApiException(
        kind: ApiErrorKind.decode,
        message: '服务端返回的数据无法解析，请确认服务端版本是否匹配',
      );

  factory ApiException.business(int code, String? message) => ApiException(
        kind: ApiErrorKind.business,
        message: message?.trim().isNotEmpty == true ? message! : '操作失败',
        businessCode: code,
      );

  static String? _serverMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['msg'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }
    return null;
  }

  @override
  String toString() => message;
}
