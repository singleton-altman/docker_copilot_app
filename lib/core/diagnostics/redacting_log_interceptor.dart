import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:docker_copilot_app/utils/logger.dart';

typedef DiagnosticSink = void Function(String message);

/// 只输出与排障有关、且不包含敏感内容的白名单元数据。
///
/// 禁止输出：query、header、请求体、响应体、Compose 内容、容器日志。
/// Debug 与 Release 使用同一边界，不能依赖编译条件放宽。
class RedactingLogInterceptor extends Interceptor {
  RedactingLogInterceptor({DiagnosticSink? sink})
      : _sink = sink ?? ((message) => log.d(message));

  static const _startedAtKey = '__dc_diag_started_at_us';

  final DiagnosticSink _sink;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startedAtKey] = DateTime.now().microsecondsSinceEpoch;
    _emit('→ ${options.method} ${_path(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final elapsed = _elapsed(response.requestOptions);
    final size = _responseSize(response.data);
    _emit(
      '← ${response.statusCode ?? '-'} ${_path(response.requestOptions.uri)}'
      '${elapsed == null ? '' : ' ${elapsed}ms'}'
      '${size == null ? '' : ' ${size}B'}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final elapsed = _elapsed(err.requestOptions);
    final status = err.response?.statusCode;
    _emit(
      '✕ ${err.requestOptions.method} ${_path(err.requestOptions.uri)}'
      ' status=${status ?? '-'} type=${err.type.name}'
      '${elapsed == null ? '' : ' ${elapsed}ms'}',
    );
    handler.next(err);
  }

  void _emit(String message) => _sink(message);

  String _path(Uri uri) => uri.path.isEmpty ? '/' : uri.path;

  int? _elapsed(RequestOptions options) {
    final started = options.extra[_startedAtKey];
    if (started is! int) return null;
    return ((DateTime.now().microsecondsSinceEpoch - started) / 1000).round();
  }

  int? _responseSize(Object? data) {
    if (data is String) return data.length;
    if (data is List<int>) return data.length;
    if (data is Map || data is List) {
      try {
        return jsonEncode(data).length;
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
