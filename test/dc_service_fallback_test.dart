import 'package:dio/dio.dart';
import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBackend {
  FakeBackend({
    this.unsupported = const {},
    this.businessFailure = const {},
  });

  final Set<String> unsupported;
  final Set<String> businessFailure;
  final List<RequestOptions> requests = [];

  Dio get dio {
    final client = Dio(BaseOptions(baseUrl: 'https://test.invalid/api/'));
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final key = '${options.method} ${options.path}';
          if (unsupported.contains(key)) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 404,
                  data: {'msg': 'route not found'},
                ),
                type: DioExceptionType.badResponse,
              ),
            );
            return;
          }
          final body = businessFailure.contains(key)
              ? {'code': 500, 'msg': 'business failure', 'data': null}
              : {'code': 200, 'msg': 'ok', 'data': null};
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: body,
            ),
          );
        },
      ),
    );
    return client;
  }
}

void main() {
  test('restore uses the new JSON body route first', () async {
    final backend = FakeBackend();
    final service = DcService(dio: backend.dio);

    await service.restoreBackup('backup.json');

    expect(backend.requests, hasLength(1));
    expect(backend.requests.single.method, 'POST');
    expect(backend.requests.single.path, 'container/backups/restore');
    expect(backend.requests.single.data, {'filename': 'backup.json'});
  });

  test('restore falls back only when the new route is unsupported', () async {
    final backend = FakeBackend(
      unsupported: const {'POST container/backups/restore'},
    );
    final service = DcService(dio: backend.dio);

    await service.restoreBackup('backup.json');

    expect(
      backend.requests.map((request) => request.path),
      [
        'container/backups/restore',
        'container/backups/backup.json/restore',
      ],
    );
  });

  test('restore does not fall back on a business error', () async {
    final backend = FakeBackend(
      businessFailure: const {'POST container/backups/restore'},
    );
    final service = DcService(dio: backend.dio);

    await expectLater(
      service.restoreBackup('backup.json'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiErrorKind.business,
        ),
      ),
    );
    expect(backend.requests, hasLength(1));
  });

  test('delete falls back to the legacy path on 404 or 405', () async {
    final backend = FakeBackend(
      unsupported: const {'DELETE container/backups'},
    );
    final service = DcService(dio: backend.dio);

    await service.deleteBackupV2(filename: 'backup.json');

    expect(
      backend.requests.map((request) => '${request.method} ${request.path}'),
      [
        'DELETE container/backups',
        'DELETE container/backups/backup.json',
      ],
    );
  });
}
