import 'package:dio/dio.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RequestOptions options() => RequestOptions(path: '/api/containers');

  test('maps connection timeout to timeout', () {
    final error = DioException(
      requestOptions: options(),
      type: DioExceptionType.connectionTimeout,
    );

    final mapped = ApiException.fromDio(error);

    expect(mapped.kind, ApiErrorKind.timeout);
    expect(mapped.message, contains('超时'));
  });

  test('maps 401 to unauthorized and keeps server message', () {
    final error = DioException(
      requestOptions: options(),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options(),
        statusCode: 401,
        data: {'msg': '登录状态已失效'},
      ),
    );

    final mapped = ApiException.fromDio(error);

    expect(mapped.kind, ApiErrorKind.unauthorized);
    expect(mapped.isUnauthorized, isTrue);
    expect(mapped.message, '登录状态已失效');
    expect(mapped.statusCode, 401);
  });

  test('maps 404 to unsupported', () {
    final error = DioException(
      requestOptions: options(),
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: options(), statusCode: 404),
    );

    final mapped = ApiException.fromDio(error);

    expect(mapped.kind, ApiErrorKind.unsupported);
    expect(mapped.isUnsupported, isTrue);
  });

  test('maps business response without exposing raw payload', () {
    final mapped = ApiException.business(400, '文件名不能为空');

    expect(mapped.kind, ApiErrorKind.business);
    expect(mapped.businessCode, 400);
    expect(mapped.toString(), '文件名不能为空');
  });
}
