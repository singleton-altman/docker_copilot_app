import 'dart:async';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/utils/container_stats_semantics.dart';
import 'package:docker_copilot_app/utils/byte_format.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ContainerStatsWidget extends StatefulWidget {
  const ContainerStatsWidget({
    super.key,
    required this.containerId,
    this.enabled = true,
    this.refreshInterval = const Duration(seconds: 5),
  });

  final String containerId;
  final bool enabled;
  final Duration refreshInterval;

  @override
  State<ContainerStatsWidget> createState() => _ContainerStatsWidgetState();
}

class _ContainerStatsWidgetState extends State<ContainerStatsWidget> {
  final controller = Get.find<DcController>();

  Timer? _timer;
  DcContainerStatsModel? _stats;
  String? _error;
  bool _loading = true;
  bool _inFlight = false;

  @override
  void initState() {
    super.initState();
    _syncPolling();
  }

  @override
  void didUpdateWidget(covariant ContainerStatsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.containerId != widget.containerId) {
      _syncPolling();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncPolling() {
    _timer?.cancel();
    _timer = null;
    if (!widget.enabled) {
      if (mounted) {
        setState(() {
          _loading = false;
          _stats = null;
          _error = null;
        });
      }
      return;
    }
    _load();
    _timer = Timer.periodic(widget.refreshInterval, (_) => _load());
  }

  Future<void> _load() async {
    if (_inFlight) return;
    _inFlight = true;
    try {
      final stats = await controller.getContainerStatsFor(widget.containerId);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.isUnsupported ? '服务端版本过低，暂不支持资源指标' : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '资源指标读取失败';
        _loading = false;
      });
    } finally {
      _inFlight = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final stats = _stats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? theme.cardColor.withValues(alpha: 0.6)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.speed_outlined,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                '资源占用',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const Spacer(),
              if (widget.enabled)
                Text(
                  '5s 刷新',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodyMedium?.color
                        ?.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!widget.enabled)
            Text(
              '容器未运行，资源指标不可用',
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodyMedium?.color,
              ),
            )
          else if (stats != null)
            Semantics(
              label: containerStatsSemantics(stats),
              excludeSemantics: true,
              child: _StatsBody(stats: stats, theme: theme),
            )
          else if (_error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _load,
                  child: const Text('重试'),
                ),
              ],
            )
          else if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else
            Text(
              '暂无资源指标',
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.stats, required this.theme});

  final DcContainerStatsModel stats;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _row('CPU', '${stats.cpuPercent.toStringAsFixed(1)}%'),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '内存',
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            const Spacer(),
            Text(
              '${formatBytes(stats.memoryUsage)} / ${formatBytes(stats.memoryLimit)}'
              '  ${stats.memoryPercent.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: stats.clampedMemoryPercent / 100,
            minHeight: 5,
            backgroundColor: theme.dividerColor.withValues(alpha: 0.2),
          ),
        ),
        const SizedBox(height: 10),
        _row(
          '网络速率',
          '↓${formatRate(stats.netRxRate)}  ↑${formatRate(stats.netTxRate)}',
        ),
        const SizedBox(height: 8),
        _row(
          '累计流量',
          '↓${formatBytes(stats.netRx)}  ↑${formatBytes(stats.netTx)}',
        ),
        const SizedBox(height: 8),
        _row(
          '磁盘 IO',
          '${formatBytes(stats.blockRead)} / ${formatBytes(stats.blockWrite)}',
        ),
        const SizedBox(height: 8),
        _row('进程数', '${stats.pids}'),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: theme.textTheme.bodyMedium?.color,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }
}
