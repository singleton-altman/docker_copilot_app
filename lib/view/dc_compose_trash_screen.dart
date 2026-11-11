import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcComposeTrashScreen extends StatefulWidget {
  const DcComposeTrashScreen({super.key});

  @override
  State<DcComposeTrashScreen> createState() => _DcComposeTrashScreenState();
}

class _DcComposeTrashScreenState extends State<DcComposeTrashScreen> {
  final controller = Get.find<DcController>();

  List<DcComposeTrashItem> _items = const [];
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
      final data = await controller.service.getComposeTrash();
      if (!mounted) return;
      setState(() {
        _items = data.items;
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
        _error = '回收站读取失败';
        _loading = false;
      });
    }
  }

  Future<void> _restore(DcComposeTrashItem item) async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '恢复文件',
      content: '把 ${item.original} 恢复到 stacks 目录。',
      confirmText: '恢复',
    );
    if (confirmed != true) return;
    try {
      await controller.service.restoreCompose(item.name);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已恢复', item.original);
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('恢复失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('恢复失败', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '回收站',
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
    if (_items.isEmpty) {
      return Center(
        child: Text(
          '回收站为空',
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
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
              Icon(Icons.delete_outline,
                  size: 20, color: theme.colorScheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.original,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                        color: theme.textTheme.titleSmall?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '删除于 ${item.deletedAt}',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _restore(item),
                child: const Text('恢复'),
              ),
            ],
          ),
        );
      },
    );
  }
}
