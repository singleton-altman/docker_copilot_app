import 'package:dio/dio.dart';
import 'package:docker_copilot_app/core/diagnostics/redacting_log_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('request log never contains query, headers or body', () {
    final messages = <String>[];
    final interceptor = RedactingLogInterceptor(sink: messages.add);
    final options = RequestOptions(
      path: '/api/auth',
      method: 'POST',
      queryParameters: {'secretKey': 'query-secret'},
      data: {'secretKey': 'body-secret'},
      headers: {
        'Authorization': 'Bearer jwt-token',
        'X-Private': 'header-secret',
      },
    );

    interceptor.onRequest(options, RequestInterceptorHandler());

    final output = messages.join('\n');
    expect(output, contains('POST /api/auth'));
    expect(output, isNot(contains('query-secret')));
    expect(output, isNot(contains('body-secret')));
    expect(output, isNot(contains('jwt-token')));
    expect(output, isNot(contains('header-secret')));
    expect(output, isNot(contains('Authorization')));
  });

  test('response log only contains status, path and metadata', () {
    final messages = <String>[];
    final interceptor = RedactingLogInterceptor(sink: messages.add);
    final options = RequestOptions(path: '/api/containers', method: 'GET');

    interceptor.onResponse(
      Response(
        requestOptions: options,
        statusCode: 200,
        data: {'msg': 'response-secret'},
      ),
      ResponseInterceptorHandler(),
    );

    final output = messages.join('\n');
    expect(output, contains('200 /api/containers'));
    expect(output, isNot(contains('response-secret')));
  });
}
