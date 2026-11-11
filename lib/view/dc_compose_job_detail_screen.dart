import 'dart:async';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/view/dc_compose_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcComposeJobDetailScreen extends StatefulWidget {
  const DcComposeJobDetailScreen({super.key, required this.job});

  final DcComposeJob job;

  @override
  State<DcComposeJobDetailScreen> createState() =>
      _DcComposeJobDetailScreenState();
}

class _DcComposeJobDetailScreenState extends State<DcComposeJobDetailScreen> {
  final controller = Get.find<DcController>();
  late DcComposeJob _job = widget.job;
  Timer? _timer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refresh(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final updated = await controller.composeTasks.refreshJob(_job.id);
      if (!mounted) return;
      if (updated != null) {
        setState(() => _job = updated);
      }
      if (_job.isTerminal || _job.status == 'submission_unknown') {
        _timer?.cancel();
      }
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final result = _job.result;
    final color = composeStatusColor(_job.status, theme);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '执行详情',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _job.filename.isEmpty ? '未知文件' : _job.filename,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        composeStatusLabel(_job.status),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${composeActionLabel(_job.action)} · ${_job.action}',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_job.createdAt}'
                  '${_job.startedAt.isEmpty ? '' : ' · 开始 ${_job.startedAt}'}'
                  '${_job.updatedAt.isEmpty ? '' : ' · 更新 ${_job.updatedAt}'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
                if (_job.configSha256.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '配置指纹 ${_job.configSha256.substring(0, _job.configSha256.length < 12 ? _job.configSha256.length : 12)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_job.status == 'interrupted' ||
              _job.status == 'not_found' ||
              _job.status == 'submission_unknown') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _job.status == 'submission_unknown'
                    ? '提交响应未确认。请先刷新执行历史核验，不要重复提交。'
                    : '执行结果不确定或尚未查询到。请核验实际容器/镜像状态，不要自动重试。',
                style: const TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ),
          ],
          if (result != null && result.steps.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '执行阶段',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.titleMedium?.color,
              ),
            ),
            const SizedBox(height: 8),
            ...result.steps.map((step) => _buildStep(step, theme)),
          ],
          if (result != null && result.services.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '服务状态',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.titleMedium?.color,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: result.services.map((service) {
                final serviceColor = service.isUnhealthy
                    ? theme.colorScheme.error
                    : service.isHealthy
                        ? Colors.green
                        : theme.colorScheme.primary;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: serviceColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: serviceColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '${service.name} · ${service.state}'
                    '${service.health.isEmpty ? '' : ' · ${service.health}'}',
                    style: TextStyle(fontSize: 11, color: serviceColor),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            '完整输出',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.textTheme.titleMedium?.color,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF111111) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
            ),
            child: SelectableText(
              result?.output.trim().isNotEmpty == true
                  ? result!.output.trim()
                  : '暂无输出',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                fontFamily: 'monospace',
                color: result?.success == false
                    ? theme.colorScheme.error
                    : theme.textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(DcComposeJobStep step, ThemeData theme) {
    final color = step.status == 'success'
        ? Colors.green
        : step.status == 'warning'
            ? Colors.orange
            : step.status == 'error'
                ? theme.colorScheme.error
                : theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${step.stage} · ${step.status}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (step.message.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    step.message,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
