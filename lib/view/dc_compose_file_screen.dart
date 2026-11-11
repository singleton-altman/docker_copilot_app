import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/core/tasks/compose_task_coordinator.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/utils/compose_formatter.dart';
import 'package:docker_copilot_app/utils/compose_deploy_copy.dart';
import 'package:docker_copilot_app/utils/compose_snippets.dart';
import 'package:docker_copilot_app/utils/config_fingerprint.dart';
import 'package:docker_copilot_app/utils/editor_history.dart';
import 'package:docker_copilot_app/view/dc_compose_job_detail_screen.dart';
import 'package:docker_copilot_app/view/dc_compose_versions_screen.dart';
import 'package:docker_copilot_app/view/widgets/yaml_highlighting_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DcComposeFileScreen extends StatefulWidget {
  const DcComposeFileScreen({super.key, required this.filename});

  final String filename;

  @override
  State<DcComposeFileScreen> createState() => _DcComposeFileScreenState();
}

class _DcComposeFileScreenState extends State<DcComposeFileScreen> {
  final controller = Get.find<DcController>();
  late final coordinator = controller.composeTasks;
  final editor = YamlHighlightingController();
  final history = EditorHistory();

  String _savedContent = '';
  String _lastEditorText = '';
  int _lastSelectionBase = 0;
  int _lastSelectionExtent = 0;
  DateTime? _lastTypingAt;
  bool _applyingHistory = false;
  bool _loading = true;
  bool _saving = false;
  bool _validating = false;
  String? _error;

  bool get _dirty => editor.text != _savedContent;

  @override
  void initState() {
    super.initState();
    editor.addListener(_onEditorChanged);
    _load();
    _ensureHistory();
  }

  @override
  void dispose() {
    editor.removeListener(_onEditorChanged);
    editor.dispose();
    super.dispose();
  }

  void _onEditorChanged() {
    if (_applyingHistory) return;
    _recordTypingSnapshot();
    if (mounted) setState(() {});
  }

  void _recordTypingSnapshot() {
    final text = editor.text;
    final selection = editor.selection;
    if (text == _lastEditorText &&
        selection.baseOffset == _lastSelectionBase &&
        selection.extentOffset == _lastSelectionExtent) {
      return;
    }
    final now = DateTime.now();
    final startsNewGroup = _lastTypingAt == null ||
        now.difference(_lastTypingAt!) > const Duration(milliseconds: 700);
    if (startsNewGroup && text != _lastEditorText) {
      history.record(_snapshot());
    }
    _lastEditorText = text;
    _lastSelectionBase = selection.baseOffset;
    _lastSelectionExtent = selection.extentOffset;
    _lastTypingAt = now;
  }

  EditorSnapshot _snapshot() {
    return EditorSnapshot(
      text: editor.text,
      selectionBase: editor.selection.baseOffset,
      selectionExtent: editor.selection.extentOffset,
    );
  }

  void _replaceEditorContent(String text) {
    history.record(_snapshot());
    final selection = TextSelection.collapsed(offset: text.length);
    _applyingHistory = true;
    editor.value = TextEditingValue(text: text, selection: selection);
    _applyingHistory = false;
    _lastEditorText = text;
    _lastSelectionBase = selection.baseOffset;
    _lastSelectionExtent = selection.extentOffset;
    _lastTypingAt = null;
  }

  void _undo() {
    final snapshot = history.undo(_snapshot());
    if (snapshot != null) _restoreSnapshot(snapshot);
  }

  void _redo() {
    final snapshot = history.redo(_snapshot());
    if (snapshot != null) _restoreSnapshot(snapshot);
  }

  void _restoreSnapshot(EditorSnapshot snapshot) {
    final maxOffset = snapshot.text.length;
    final base = snapshot.selectionBase.clamp(0, maxOffset).toInt();
    final extent = snapshot.selectionExtent.clamp(0, maxOffset).toInt();
    final selection = TextSelection(baseOffset: base, extentOffset: extent);
    _applyingHistory = true;
    editor.value = TextEditingValue(text: snapshot.text, selection: selection);
    _applyingHistory = false;
    _lastEditorText = snapshot.text;
    _lastSelectionBase = base;
    _lastSelectionExtent = extent;
    _lastTypingAt = null;
    setState(() {});
  }

  Future<void> _ensureHistory() async {
    if (coordinator.hasLoadedHistory.value) return;
    try {
      await coordinator.loadHistory();
    } catch (_) {
      // 部署前会再次给出明确错误，不阻塞编辑。
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await controller.service.readComposeFile(widget.filename);
      if (!mounted) return;
      setState(() {
        _savedContent = data.content;
        _applyingHistory = true;
        editor.value = TextEditingValue(
          text: data.content,
          selection: const TextSelection.collapsed(offset: 0),
        );
        _applyingHistory = false;
        _lastEditorText = data.content;
        _lastSelectionBase = 0;
        _lastSelectionExtent = 0;
        _lastTypingAt = null;
        history.clear();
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
        _error = '文件读取失败';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await controller.service.saveComposeFile(
        widget.filename,
        editor.text,
      );
      if (!mounted) return;
      setState(() => _savedContent = editor.text);
      DialogUtils.showSuccessSnackbar('已保存', widget.filename);
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('保存失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('保存失败', e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _validate() async {
    if (_validating) return;
    setState(() => _validating = true);
    try {
      await controller.service.validateCompose(widget.filename, editor.text);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('校验通过', '结构与变量检查通过');
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('校验失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('校验失败', e.toString());
    } finally {
      if (mounted) setState(() => _validating = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '删除文件',
      content: '${widget.filename} 会被移入回收站，可以恢复。',
      confirmText: '删除',
    );
    if (confirmed != true) return;
    try {
      await controller.service.deleteComposeFile(widget.filename);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已删除', '文件已移入回收站');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('删除失败', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('删除失败', e.toString());
    }
  }

  Future<void> _deploy(String action) async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '执行 ${widget.filename}',
      content: composeActionDescription(
        action,
        savedContent: _savedContent,
        hasUnsavedChanges: _dirty,
      ),
      confirmText: '执行',
    );
    if (confirmed != true) return;

    if (!coordinator.hasLoadedHistory.value) {
      await _ensureHistory();
    }
    try {
      final job = await coordinator.submit(widget.filename, action);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已提交', '任务 ${job.id}');
      await Get.to(() => DcComposeJobDetailScreen(job: job));
    } on ComposeSubmissionException catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('提交未确认', e.message);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('提交失败', e.toString());
    }
  }

  Future<void> _openVersions() async {
    final changed = await Get.to<bool>(
      () => DcComposeVersionsScreen(filename: widget.filename),
    );
    if (changed == true) {
      await _load();
    }
  }

  Future<void> _showSnippets() async {
    final selected = await showModalBottomSheet<ComposeSnippet>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Text(
                        '插入片段',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final group in groupedComposeSnippets()) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: Text(
                            group.$1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        ...group.$2.map(
                          (snippet) => ListTile(
                            dense: true,
                            title: Text(snippet.title),
                            subtitle: Text(
                              snippet.body.split('\n').first.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                            onTap: () => Navigator.of(context).pop(snippet),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    final warning = composeSnippetWarning(editor.text);
    final updated = insertComposeSnippet(editor.text, selected);
    setState(() => _replaceEditorContent(updated));
    if (warning != null) {
      DialogUtils.showWarningSnackbar('提示', warning);
    }
  }

  void _format() {
    final result = formatCompose(editor.text);
    if (!result.ok) {
      DialogUtils.showErrorSnackbar('格式化失败', result.message ?? '内容无效');
      return;
    }
    setState(() => _replaceEditorContent(result.content));
    DialogUtils.showSuccessSnackbar('已格式化', '缩进和端口引号已规范化');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await DialogUtils.showConfirmDialog(
          context: context,
          title: '放弃修改？',
          content: '当前文件有未保存的修改。',
          confirmText: '放弃',
          cancelText: '继续编辑',
        );
        if (leave != true || !context.mounted) return;
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Row(
            children: [
              Flexible(
                child: Text(
                  widget.filename,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              if (_dirty)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: '撤销',
              onPressed: history.canUndo ? _undo : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: '重做',
              onPressed: history.canRedo ? _redo : null,
              icon: const Icon(Icons.redo),
            ),
            IconButton(
              tooltip: '保存',
              onPressed: _saving || _loading ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
            ),
            PopupMenuButton<String>(
              tooltip: '执行',
              onSelected: _deploy,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'deploy', child: Text('拉取最新并启动')),
                PopupMenuItem(value: 'up', child: Text('用本地镜像启动')),
                PopupMenuItem(value: 'restart', child: Text('重启')),
                PopupMenuItem(value: 'pull', child: Text('只拉取镜像')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'down', child: Text('停止并移除（破坏性）')),
              ],
              icon: const Icon(Icons.play_circle_outline),
            ),
            PopupMenuButton<String>(
              tooltip: '更多',
              onSelected: (value) {
                switch (value) {
                  case 'snippet':
                    _showSnippets();
                    break;
                  case 'format':
                    _format();
                    break;
                  case 'validate':
                    _validate();
                    break;
                  case 'versions':
                    _openVersions();
                    break;
                  case 'reload':
                    _load();
                    break;
                  case 'delete':
                    _delete();
                    break;
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'snippet', child: Text('插入片段')),
                PopupMenuItem(value: 'format', child: Text('格式化')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'validate', child: Text('校验内容')),
                PopupMenuItem(value: 'versions', child: Text('版本历史')),
                PopupMenuItem(value: 'reload', child: Text('重新读取')),
                PopupMenuDivider(),
                PopupMenuItem(value: 'delete', child: Text('删除到回收站')),
              ],
            ),
          ],
        ),
        body: _buildBody(theme, isDark),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, bool isDark) {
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

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          color: theme.colorScheme.primary.withValues(alpha: 0.06),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _dirty ? '有未保存修改' : '已与服务端同步',
                  style: TextStyle(
                    fontSize: 11,
                    color: _dirty
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodySmall?.color,
                  ),
                ),
              ),
              if (_validating)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ),
        Obx(() => _buildFingerprintBanner(theme)),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF111111) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.2),
              ),
            ),
            child: TextField(
              controller: editor,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              autocorrect: false,
              enableSuggestions: false,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                fontFamily: 'monospace',
                color: theme.textTheme.bodyLarge?.color,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(12),
                hintText: 'services:\n',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFingerprintBanner(ThemeData theme) {
    if (widget.filename.startsWith('.env')) {
      return const SizedBox.shrink();
    }
    final job = coordinator.latestJobFor(
      widget.filename,
      requireFingerprint: true,
    );
    if (job == null) return const SizedBox.shrink();

    final matches = contentMatchesFingerprint(
      editor.text,
      job.configSha256,
    );
    final color = matches ? Colors.green : Colors.orange;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      color: color.withValues(alpha: 0.08),
      child: Row(
        children: [
          Icon(
            matches ? Icons.verified_outlined : Icons.warning_amber_outlined,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              matches ? '当前内容与最近部署配置一致' : '部署后文件已修改：当前内容与最近一次部署使用的配置不一致',
              style: TextStyle(fontSize: 11, color: color),
            ),
          ),
          Text(
            job.configSha256.substring(
              0,
              job.configSha256.length < 8 ? job.configSha256.length : 8,
            ),
            style: TextStyle(
              fontSize: 10,
              fontFamily: 'monospace',
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
