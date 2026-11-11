import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/utils/byte_format.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcComposeVersionsScreen extends StatefulWidget {
  const DcComposeVersionsScreen({super.key, required this.filename});

  final String filename;

  @override
  State<DcComposeVersionsScreen> createState() =>
      _DcComposeVersionsScreenState();
}

class _DcComposeVersionsScreenState extends State<DcComposeVersionsScreen> {
  final controller = Get.find<DcController>();

  List<DcComposeVersion> _versions = const [];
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
      final data = await controller.service.getComposeVersions(widget.filename);
      if (!mounted) return;
      setState(() {
        _versions = data.versions;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '版本历史读取失败';
        _loading = false;
      });
    }
  }

  Future<void> _rollback(DcComposeVersion version) async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '回滚版本',
      content: '当前内容会先被备份，然后恢复到 ${version.createdAt} 的版本。',
      confirmText: '回滚',
    );
    if (confirmed != true) return;
    try {
      await controller.service.rollbackCompose(
        widget.filename,
        version.backupName,
      );
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已回滚', '文件内容已恢复');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('回滚失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('回滚失败', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '版本历史',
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
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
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
    if (_versions.isEmpty) {
      return Center(
        child: Text(
          '暂无版本记录',
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _versions.length,
      itemBuilder: (context, index) {
        final version = _versions[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_actionLabel(version.action)} · ${formatBytes(version.size)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleSmall?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      version.createdAt,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    if (version.backupName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        version.backupName,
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
              if (version.canRollback)
                TextButton(
                  onPressed: () => _rollback(version),
                  child: const Text('回滚'),
                ),
            ],
          ),
        );
      },
    );
  }

  String _actionLabel(String action) {
    switch (action) {
      case 'create':
        return '创建';
      case 'save':
        return '保存';
      case 'rollback':
        return '回滚';
      case 'delete':
        return '删除';
      case 'restore':
        return '恢复';
      default:
        return action;
    }
  }
}
