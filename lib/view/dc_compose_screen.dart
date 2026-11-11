import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/utils/byte_format.dart';
import 'package:docker_copilot_app/utils/compose_filename.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/view/dc_compose_file_screen.dart';
import 'package:docker_copilot_app/view/dc_compose_history_screen.dart';
import 'package:docker_copilot_app/view/dc_compose_trash_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class DcComposeScreen extends StatefulWidget {
  const DcComposeScreen({super.key});

  @override
  State<DcComposeScreen> createState() => _DcComposeScreenState();
}

class _DcComposeScreenState extends State<DcComposeScreen> {
  final controller = Get.find<DcController>();
  late final coordinator = controller.composeTasks;

  Timer? _timer;
  List<DcComposeFileInfo> _files = const [];
  String _dir = '';
  bool _loading = true;
  bool _importing = false;
  String? _error;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _refresh();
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

  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await controller.service.getComposeFiles();
      if (!mounted) return;
      setState(() {
        _files = data.files;
        _dir = data.dir;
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
        _error = 'Compose 文件读取失败';
        _loading = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    try {
      await coordinator.loadHistory();
      if (!mounted) return;
      setState(() => _historyError = null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _historyError = e.toString());
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_loadFiles(), _loadHistory()]);
  }

  Future<void> _createFile() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('新建 Compose 文件'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如 app.yaml 或 .env',
            helperText: '仅支持单层 .yml / .yaml / .env 文件名',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final value = nameController.text.trim();
              if (_isValidName(value)) {
                Navigator.of(context).pop(value);
              }
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || !mounted) return;

    final content = name.endsWith('.env') ? '' : 'services:\n';
    try {
      await controller.service.saveComposeFile(name, content);
      await _loadFiles();
      if (!mounted) return;
      await Get.to(() => DcComposeFileScreen(filename: name));
      await _loadFiles();
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('创建失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('创建失败', e.toString());
    }
  }

  Future<void> _importFile() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final result = await FilePicker.pickFiles(
        dialogTitle: '导入 Compose 文件',
        type: FileType.custom,
        allowedExtensions: const ['yml', 'yaml'],
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final picked = result.files.single;
      final filename = sanitizeComposeImportFilename(picked.name);
      if (!isImportableComposeFilename(filename)) {
        DialogUtils.showErrorSnackbar(
          '文件名无效',
          '仅支持 .yml 或 .yaml，且文件名只能包含字母、数字、点、下划线和短横线',
        );
        return;
      }

      final bytes = picked.bytes ??
          (picked.path == null ? null : await File(picked.path!).readAsBytes());
      if (bytes == null) {
        DialogUtils.showErrorSnackbar('导入失败', '无法读取所选文件');
        return;
      }
      if (bytes.length > 1 << 20) {
        DialogUtils.showErrorSnackbar('导入失败', '文件过大（上限 1MB）');
        return;
      }
      final String content;
      try {
        content = utf8.decode(bytes);
      } on FormatException {
        if (!mounted) return;
        DialogUtils.showErrorSnackbar('导入失败', '文件不是 UTF-8 文本');
        return;
      }
      if (!mounted) return;

      final exists = _files.any((file) => file.name == filename);
      if (exists) {
        final confirmed = await DialogUtils.showConfirmDialog(
          context: context,
          title: '覆盖已有文件？',
          content: '$filename 已存在，导入会覆盖服务端当前内容。',
          confirmText: '覆盖导入',
          cancelText: '取消',
        );
        if (confirmed != true || !mounted) return;
      }

      await controller.service.validateCompose(filename, content);
      await controller.service.saveComposeFile(filename, content);
      await _loadFiles();
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar(
        exists ? '已覆盖导入' : '已导入',
        filename,
      );
    } on MissingPluginException {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导入失败', '当前平台不支持文件选择');
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导入失败', e.message);
    } on FormatException {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导入失败', '文件不是 UTF-8 文本');
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导入失败', e.toString());
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  bool _isValidName(String value) {
    if (!isValidComposeFilename(value)) {
      DialogUtils.showErrorSnackbar(
        '文件名无效',
        '仅支持单层 .yml / .yaml / .env，且不能包含路径分隔符',
      );
      return false;
    }
    return true;
  }

  Future<void> _openTrash() async {
    await Get.to(() => const DcComposeTrashScreen());
    if (mounted) await _loadFiles();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Compose',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: '新建或导入',
            enabled: !_loading && !_importing,
            onSelected: (value) {
              if (value == 'new') {
                _createFile();
              } else {
                _importFile();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'new', child: Text('新建文件')),
              PopupMenuItem(value: 'import', child: Text('从文件导入')),
            ],
            icon: _importing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
          ),
          IconButton(
            tooltip: '回收站',
            onPressed: _openTrash,
            icon: const Icon(Icons.delete_outline),
          ),
          IconButton(
            tooltip: '执行历史',
            onPressed: () => Get.to(() => const DcComposeHistoryScreen()),
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: '刷新',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(theme, isDark),
    );
  }

  Widget _buildBody(ThemeData theme, bool isDark) {
    if (_loading && _files.isEmpty && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _files.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _refresh, child: const Text('重试')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      color: theme.colorScheme.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? theme.cardColor : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.folder_outlined,
                    size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dir.isEmpty ? '/data/stacks' : _dir,
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: 'monospace',
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_files.length} 个文件 · 单层目录',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Obx(() {
                  final active =
                      coordinator.jobs.where((job) => job.isActive).length;
                  if (active == 0) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$active 进行中',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          if (_historyError != null ||
              coordinator.historyUnavailable.value) ...[
            const SizedBox(height: 10),
            Container(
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
                      _historyError ?? '执行历史暂不可用，保留已知状态',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadHistory,
                    child: const Text('重试'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_files.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 44,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '暂无 compose 文件',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '把 .yml / .yaml 放到服务器 /data/stacks',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._files.map((file) => _buildFileCard(file, theme, isDark)),
        ],
      ),
    );
  }

  Widget _buildFileCard(
    DcComposeFileInfo file,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? theme.cardColor : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          await Get.to(() => DcComposeFileScreen(filename: file.name));
          if (mounted) await _loadFiles();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color:
                      (file.isEnv ? Colors.orange : theme.colorScheme.primary)
                          .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  file.isEnv ? Icons.tune : Icons.description_outlined,
                  size: 20,
                  color: file.isEnv ? Colors.orange : theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                        color: theme.textTheme.titleMedium?.color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatBytes(file.size)} · ${file.updatedAt}',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
