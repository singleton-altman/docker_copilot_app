import 'dart:convert';
import 'dart:io';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/utils/log_filter.dart';
import 'package:docker_copilot_app/utils/log_export.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class DcContainerLogsScreen extends StatefulWidget {
  const DcContainerLogsScreen({
    super.key,
    required this.containerId,
    required this.containerName,
  });

  final String containerId;
  final String containerName;

  @override
  State<DcContainerLogsScreen> createState() => _DcContainerLogsScreenState();
}

class _DcContainerLogsScreenState extends State<DcContainerLogsScreen> {
  static const _tailOptions = [100, 300, 1000, 5000];

  final controller = Get.find<DcController>();
  final searchController = TextEditingController();

  int _tail = 300;
  bool _timestamps = false;
  String _query = '';
  bool _loading = true;
  bool _exporting = false;
  String? _error;
  DcContainerLogsModel? _logs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final logs = await controller.getContainerLogs(
        widget.containerId,
        tail: _tail,
        timestamps: _timestamps,
      );
      if (!mounted) return;
      setState(() {
        _logs = logs;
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
        _error = '日志读取失败';
        _loading = false;
      });
    }
  }

  List<String> get _lines {
    return filterLogLines(_logs?.logs ?? '', _query);
  }

  Future<void> _copyVisible() async {
    final lines = _lines;
    if (lines.isEmpty) {
      DialogUtils.showWarningSnackbar('提示', '当前没有可复制的日志');
      return;
    }
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (!mounted) return;
    DialogUtils.showSuccessSnackbar('提示', '已复制 ${lines.length} 行日志');
  }

  Future<void> _exportLogs() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      var content = _logs?.logs ?? '';
      try {
        final fullLogs = await controller.getContainerLogs(
          widget.containerId,
          tail: 50000,
          timestamps: _timestamps,
        );
        content = fullLogs.logs;
      } catch (_) {
        // 导出失败时退回当前已加载内容，保证仍可导出。
      }
      if (content.isEmpty) {
        if (!mounted) return;
        DialogUtils.showWarningSnackbar('提示', '没有可导出的日志');
        return;
      }

      final filename = containerLogExportFilename(
        widget.containerName,
        DateTime.now(),
      );
      final path = await FilePicker.saveFile(
        dialogTitle: '导出容器日志',
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: const ['log'],
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if (path == null) return;
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File(path).writeAsString(content);
      }
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已导出', filename);
    } on MissingPluginException {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导出失败', '当前平台不支持文件保存');
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导出失败', e.toString());
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lines = _lines;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.containerName,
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
          IconButton(
            tooltip: '复制当前视图',
            onPressed: _copyVisible,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: '导出日志',
            onPressed: _exporting ? null : _exportLogs,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? theme.cardColor : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _tail,
                          isDense: true,
                          items: _tailOptions
                              .map(
                                (value) => DropdownMenuItem<int>(
                                  value: value,
                                  child: Text('$value 行'),
                                ),
                              )
                              .toList(),
                          onChanged: _loading
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  setState(() => _tail = value);
                                  _load();
                                },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '时间戳',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                    const SizedBox(width: 6),
                    CupertinoSwitch(
                      value: _timestamps,
                      activeTrackColor: theme.colorScheme.primary,
                      onChanged: _loading
                          ? null
                          : (value) {
                              setState(() => _timestamps = value);
                              _load();
                            },
                    ),
                    const Spacer(),
                    Text(
                      '${lines.length}/${_logs?.lineCount ?? 0} 行',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textTheme.bodyMedium?.color
                            ?.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: '搜索日志内容...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                    isDense: true,
                    filled: true,
                    fillColor: isDark ? theme.cardColor : Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loading && _logs == null)
            const Expanded(
              child: Center(child: CupertinoActivityIndicator()),
            )
          else if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 40,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('重试'),
                    ),
                  ],
                ),
              ),
            )
          else if (lines.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  _query.isEmpty ? '暂无日志' : '没有匹配的日志',
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF111111) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.2),
                  ),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: lines.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 38,
                            child: Text(
                              '${index + 1}',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: theme.textTheme.bodyMedium?.color
                                    ?.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SelectableText(
                              lines[index],
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                fontFamily: 'monospace',
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
