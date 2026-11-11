import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/model/dc_mcp_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('container model decodes image ID and compose labels', () {
    final container = DcContainerListModel.fromJson({
      'id': 'abc',
      'status': 'running',
      'name': 'web',
      'usingImage': 'sha256:deadbeef',
      'createImage': 'sha256:deadbeef',
      'createTime': 'now',
      'runningTime': 'Up 1 hour',
      'haveUpdate': true,
      'usingImageIsID': true,
      'composeProject': 'media',
      'composeService': 'web',
    });
    final legacy = DcContainerListModel.fromJson({
      'id': 'abc',
      'status': 'running',
      'name': 'web',
      'usingImage': 'sha256:deadbeef',
      'createImage': 'sha256:deadbeef',
      'createTime': 'now',
      'runningTime': 'Up 1 hour',
      'haveUpdate': false,
    });

    expect(container.usingImageIsID, isTrue);
    expect(container.usingImageIsIdResolved, isTrue);
    expect(container.composeProject, 'media');
    expect(container.composeService, 'web');
    expect(legacy.usingImageIsID, isFalse);
    expect(legacy.usingImageIsIdResolved, isTrue);
    expect(legacy.composeProject, isEmpty);
  });

  test('stats decode full and partial payloads', () {
    final full = DcContainerStatsModel.fromJson({
      'id': 'abc',
      'name': 'web',
      'state': 'running',
      'cpuPercent': 12.5,
      'memoryUsage': 1024,
      'memoryLimit': 2048,
      'memoryPercent': 50.0,
      'netRx': 10,
      'netTx': 20,
      'netRxRate': 1.5,
      'netTxRate': 2.5,
      'blockRead': 3,
      'blockWrite': 4,
      'pids': 7,
    });
    final partial = DcContainerStatsModel.fromJson({'id': 'abc'});

    expect(full.name, 'web');
    expect(full.clampedMemoryPercent, 50);
    expect(partial.cpuPercent, 0);
    expect(partial.memoryLimit, 0);
  });

  test('container logs decode', () {
    final logs = DcContainerLogsModel.fromJson({
      'id': 'abc',
      'logs': 'line1\nline2',
      'lineCount': 2,
      'timestamps': true,
    });

    expect(logs.lineCount, 2);
    expect(logs.timestamps, isTrue);
    expect(logs.logs, contains('line2'));
  });

  test('update records decode with optional error', () {
    final record = DcContainerUpdateRecordModel.fromJson({
      'id': 'task',
      'containerName': 'web',
      'originalImage': 'nginx:1.25',
      'imageNameAndTag': 'nginx:1.26',
      'phase': 'pulling',
      'status': 'running',
      'canCancel': true,
      'createdAt': '2026-11-11 10:00:00',
      'updatedAt': '2026-11-11 10:00:01',
    });

    expect(record.isRunning, isTrue);
    expect(record.canCancel, isTrue);
    expect(record.error, isEmpty);
  });

  test('compose job decodes nested result and services', () {
    final data = DcComposeJobData.fromJson({
      'done': true,
      'status': 'succeeded',
      'result': {
        'id': 'job',
        'filename': 'web.yaml',
        'action': 'deploy',
        'success': true,
        'output': 'ok',
        'finishedAt': '2026-11-11T10:00:02Z',
        'configSha256': 'abc123',
        'steps': [
          {'stage': 'pull', 'status': 'success', 'message': 'pulled'},
        ],
        'services': [
          {'name': 'web', 'state': 'running', 'health': 'healthy'},
        ],
      },
      'job': {
        'id': 'job',
        'filename': 'web.yaml',
        'action': 'deploy',
        'status': 'succeeded',
        'createdAt': '2026-11-11T10:00:00Z',
        'configSha256': 'abc123',
      },
    });

    expect(data.done, isTrue);
    expect(data.job?.isTerminal, isTrue);
    expect(data.result?.steps.single.stage, 'pull');
    expect(data.result?.services.single.isHealthy, isTrue);
    expect(data.result?.configSha256, 'abc123');
  });

  test('compose history tolerates old payload without jobs', () {
    final data = DcComposeHistoryData.fromJson({
      'results': [
        {
          'success': true,
          'output': 'done',
          'finishedAt': '2026-11-11T10:00:00Z',
        },
      ],
    });

    expect(data.results, hasLength(1));
    expect(data.jobs, isEmpty);
    expect(data.results.single.success, isTrue);
  });

  test('compose files and trash decode', () {
    final files = DcComposeFilesData.fromJson({
      'dir': '/data/stacks',
      'files': [
        {'name': 'web.yaml', 'size': 12, 'updatedAt': 'now'},
        {'name': '.env', 'size': 3, 'updatedAt': 'now', 'isEnv': true},
      ],
    });
    final trash = DcComposeTrashData.fromJson({
      'items': [
        {'name': 'old.yaml.1', 'deletedAt': 'now', 'original': 'old.yaml'},
      ],
    });

    expect(files.dir, '/data/stacks');
    expect(files.files, hasLength(2));
    expect(files.files.last.isEnv, isTrue);
    expect(trash.items.single.original, 'old.yaml');
  });

  test('MCP config tolerates missing access key', () {
    final config = DcMcpConfigModel.fromJson({
      'enabled': true,
      'endpoint': '/mcp',
    });

    expect(config.enabled, isTrue);
    expect(config.hasAccessKey, isFalse);
    expect(config.endpoint, '/mcp');
  });
}
