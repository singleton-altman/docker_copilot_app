import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final service = DcService();

  test('container runtime endpoints resolve correctly', () {
    expect(
      service.debugResolve(DcAction.containerStats).path,
      'container/stats',
    );
    expect(
      service.debugResolve(DcAction.containerStats).method,
      'GET',
    );
    expect(
      service.debugResolve(DcAction.containerLogs, info: 'abc').path,
      'container/abc/logs',
    );
    expect(
      service.debugResolve(DcAction.containerCancelUpdate, info: 'abc').path,
      'container/abc/update/cancel',
    );
    expect(
      service.debugResolve(DcAction.containerCancelUpdate, info: 'abc').method,
      'POST',
    );
    expect(
      service.debugResolve(DcAction.containerUpdates).path,
      'container/updates',
    );
  });

  test('compose endpoints resolve correctly', () {
    expect(
      service.debugResolve(DcAction.composeFiles).path,
      'compose/files',
    );
    expect(
      service.debugResolve(DcAction.composeFile).path,
      'compose/file',
    );
    expect(
      service.debugResolve(DcAction.composeSave).method,
      'PUT',
    );
    expect(
      service.debugResolve(DcAction.composeDelete).method,
      'DELETE',
    );
    expect(
      service.debugResolve(DcAction.composeValidate).method,
      'POST',
    );
    expect(
      service.debugResolve(DcAction.composeJob).path,
      'compose/job',
    );
    expect(
      service.debugResolve(DcAction.composeHistory).path,
      'compose/history',
    );
  });

  test('MCP endpoints resolve correctly', () {
    expect(service.debugResolve(DcAction.mcpConfig).path, 'mcp/config');
    expect(service.debugResolve(DcAction.mcpConfig).method, 'GET');
    expect(service.debugResolve(DcAction.mcpConfigSave).path, 'mcp/config');
    expect(service.debugResolve(DcAction.mcpConfigSave).method, 'POST');
  });
}
