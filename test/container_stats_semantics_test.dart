import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/utils/container_stats_semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a complete screen-reader description for resource metrics', () {
    final text = containerStatsSemantics(
      DcContainerStatsModel.fromJson({
        'id': 'web',
        'cpuPercent': 12.5,
        'memoryUsage': 1024,
        'memoryLimit': 2048,
        'memoryPercent': 50,
        'netRx': 100,
        'netTx': 200,
        'netRxRate': 1.5,
        'netTxRate': 2.5,
        'blockRead': 300,
        'blockWrite': 400,
        'pids': 7,
      }),
    );

    expect(text, contains('CPU 12.5%'));
    expect(text, contains('内存'));
    expect(text, contains('50.0%'));
    expect(text, contains('网络下行'));
    expect(text, contains('累计下行'));
    expect(text, contains('磁盘读取'));
    expect(text, contains('进程数 7'));
  });
}
