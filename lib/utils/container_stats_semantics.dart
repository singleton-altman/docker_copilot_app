import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/utils/byte_format.dart';

String containerStatsSemantics(DcContainerStatsModel stats) {
  return [
    'CPU ${stats.cpuPercent.toStringAsFixed(1)}%',
    '内存 ${formatBytes(stats.memoryUsage)} / ${formatBytes(stats.memoryLimit)}，'
        '${stats.memoryPercent.toStringAsFixed(1)}%',
    '网络下行 ${formatRate(stats.netRxRate)}，上行 ${formatRate(stats.netTxRate)}',
    '累计下行 ${formatBytes(stats.netRx)}，上行 ${formatBytes(stats.netTx)}',
    '磁盘读取 ${formatBytes(stats.blockRead)}，写入 ${formatBytes(stats.blockWrite)}',
    '进程数 ${stats.pids}',
  ].join('，');
}
