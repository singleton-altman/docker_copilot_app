import 'dart:async';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/view/dc_compose_job_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcComposeHistoryScreen extends StatefulWidget {
  const DcComposeHistoryScreen({super.key});

  @override
  State<DcComposeHistoryScreen> createState() => _DcComposeHistoryScreenState();
}

class _DcComposeHistoryScreenState extends State<DcComposeHistoryScreen> {
  final controller = Get.find<DcController>();
  late final coordinator = controller.composeTasks;

  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => coordinator.refreshActive(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await coordinator.loadHistory();
      if (!mounted) return;
      setState(() => _error = null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '执行历史',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Obx(() {
        final jobs = coordinator.jobs;
        if (jobs.isEmpty && coordinator.isRefreshing.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: _load,
          color: theme.colorScheme.primary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null || coordinator.historyUnavailable.value)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_outlined,
                          size: 18, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error ?? '执行历史暂不可用，保留已知状态',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (jobs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 64),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history_toggle_off,
                        size: 44,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '暂无执行记录',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '部署或执行 compose 后会出现在这里',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...jobs.map((job) => _buildJobCard(job, theme)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildJobCard(DcComposeJob job, ThemeData theme) {
    final color = composeStatusColor(job.status, theme);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(() => DcComposeJobDetailScreen(job: job)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      job.filename,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                        color: theme.textTheme.titleMedium?.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      composeStatusLabel(job.status),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${composeActionLabel(job.action)} · ${job.createdAt}',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              if (job.result?.output.trim().isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(
                  job.result!.output.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: theme.textTheme.bodyMedium?.color
                        ?.withValues(alpha: 0.75),
                  ),
                ),
              ],
              if (job.configSha256.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'sha256 ${job.configSha256.substring(0, job.configSha256.length < 12 ? job.configSha256.length : 12)}',
                  style: TextStyle(
                    fontSize: 10,
                    fontFamily: 'monospace',
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String composeStatusLabel(String status) {
  switch (status) {
    case 'queued':
      return '排队中';
    case 'running':
      return '执行中';
    case 'succeeded':
      return '成功';
    case 'failed':
      return '失败';
    case 'interrupted':
      return '结果待核验';
    case 'not_found':
      return '待确认';
    case 'submitting':
      return '正在提交';
    case 'submission_unknown':
      return '提交未知';
    default:
      return status.isEmpty ? '未知' : status;
  }
}

String composeActionLabel(String action) {
  switch (action) {
    case 'deploy':
      return '拉取并启动';
    case 'up':
      return '启动';
    case 'down':
      return '停止并移除';
    case 'restart':
      return '重启';
    case 'pull':
      return '拉取镜像';
    default:
      return action;
  }
}

Color composeStatusColor(String status, ThemeData theme) {
  switch (status) {
    case 'succeeded':
      return Colors.green;
    case 'failed':
      return theme.colorScheme.error;
    case 'interrupted':
    case 'not_found':
    case 'submission_unknown':
      return Colors.orange;
    case 'queued':
    case 'running':
    case 'submitting':
      return theme.colorScheme.primary;
    default:
      return theme.textTheme.bodySmall?.color ?? theme.colorScheme.primary;
  }
}
