import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcUpdateRecordsScreen extends StatefulWidget {
  const DcUpdateRecordsScreen({super.key});

  @override
  State<DcUpdateRecordsScreen> createState() => _DcUpdateRecordsScreenState();
}

class _DcUpdateRecordsScreenState extends State<DcUpdateRecordsScreen> {
  final controller = Get.find<DcController>();

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await controller.loadUpdateRecords();
      if (!mounted) return;
      setState(() => _loading = false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '更新记录读取失败';
        _loading = false;
      });
    }
  }

  Future<void> _cancel(DcContainerUpdateRecordModel record) async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '中断更新',
      content: '将中断 ${record.containerName} 的更新。'
          '镜像拉取阶段会立即停止；若容器已被改动，会按服务端策略恢复。',
      confirmText: '中断',
    );
    if (confirmed != true) return;
    try {
      final message =
          await controller.cancelContainerUpdate(record.containerName);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已请求中断', message);
      await _load();
      await controller.getContainers();
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('中断失败', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '更新记录',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(theme, isDark),
    );
  }

  Widget _buildBody(ThemeData theme, bool isDark) {
    if (_loading && controller.updateRecords.isEmpty) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (_error != null && controller.updateRecords.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('重试')),
          ],
        ),
      );
    }
    if (controller.updateRecords.isEmpty) {
      return Center(
        child: Text(
          '暂无更新记录',
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }

    return Obx(
      () => RefreshIndicator(
        onRefresh: _load,
        color: theme.colorScheme.primary,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.updateRecords.length,
          itemBuilder: (context, index) {
            final record = controller.updateRecords[index];
            return _buildRecordCard(record, theme, isDark);
          },
        ),
      ),
    );
  }

  Widget _buildRecordCard(
    DcContainerUpdateRecordModel record,
    ThemeData theme,
    bool isDark,
  ) {
    final isRunning = record.status == 'running';
    final isFailed = record.status == 'failed' || record.error.isNotEmpty;
    final color = isFailed
        ? theme.colorScheme.error
        : isRunning
            ? theme.colorScheme.primary
            : Colors.green;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.containerName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.textTheme.titleMedium?.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${record.phase} · ${record.status}',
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
            '${record.originalImage} → ${record.imageNameAndTag}',
            style: TextStyle(
              fontSize: 12,
              fontFamily: 'monospace',
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${record.createdAt}  ·  ${record.updatedAt}',
            style: TextStyle(
              fontSize: 11,
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
          if (record.error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                record.error,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
          if (record.canCancel) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _cancel(record),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('中断更新'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
