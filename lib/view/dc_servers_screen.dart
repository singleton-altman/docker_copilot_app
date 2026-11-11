import 'dart:convert';
import 'dart:io';

import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/session/avatar_storage.dart';
import 'package:docker_copilot_app/core/session/config_export.dart';
import 'package:docker_copilot_app/core/session/server_profile.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/utils/privacy_consent.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class DcServersScreen extends StatefulWidget {
  const DcServersScreen({super.key});

  @override
  State<DcServersScreen> createState() => _DcServersScreenState();
}

class _DcServersScreenState extends State<DcServersScreen> {
  final controller = Get.find<DcController>();
  bool _busy = false;

  Future<void> _switch(ServerProfile profile) async {
    if (_busy || controller.activeServer.value?.id == profile.id) return;
    setState(() => _busy = true);
    final ok = await controller.switchServer(profile.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      DialogUtils.showErrorSnackbar('切换失败', '请检查服务器地址与密钥');
    }
  }

  Future<void> _edit([ServerProfile? profile]) async {
    final hostController = TextEditingController(text: profile?.host ?? '');
    final keyController = TextEditingController(
      text: profile?.securityKey ?? '',
    );
    final nameController = TextEditingController(text: profile?.name ?? '');
    String? error;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(profile == null ? '添加服务器' : '编辑服务器'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: hostController,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: '服务器地址',
                    hintText: 'https://your-server.com',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: keyController,
                  obscureText: true,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: '安全密钥',
                    hintText: '至少 8 位',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: '显示名称（可选）',
                    hintText: '例如 家里 NAS',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      error!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final host = hostController.text.trim();
                final key = keyController.text.trim();
                if (host.isEmpty || key.isEmpty) {
                  setDialogState(() => error = '服务器地址和密钥不能为空');
                  return;
                }
                Navigator.of(context).pop({
                  'host': host,
                  'key': key,
                  'name': nameController.text.trim(),
                });
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );

    hostController.dispose();
    keyController.dispose();
    nameController.dispose();
    if (result == null || !mounted) return;
    if (!await ensurePrivacyConsent(context)) {
      if (mounted) {
        DialogUtils.showWarningSnackbar('未同意隐私政策', '无法保存服务器');
      }
      return;
    }

    setState(() => _busy = true);
    try {
      final saved = await controller.saveServer(
        id: profile?.id,
        host: result['host']!,
        securityKey: result['key']!,
        name: result['name'] ?? '',
      );
      final shouldActivate =
          profile == null || controller.activeServer.value?.id == saved.id;
      if (shouldActivate) {
        final ok = await controller.switchServer(saved.id);
        if (!ok && profile == null) {
          throw Exception('登录失败，请检查地址与密钥');
        }
      }
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar(
          '已保存', shouldActivate ? '已切换并登录' : '配置已更新');
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('保存失败', e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(ServerProfile profile) async {
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '删除服务器',
      content: '删除 ${profile.displayName}？本地配置会被移除，不会影响服务端。',
      confirmText: '删除',
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await controller.removeServer(profile.id);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已删除', profile.displayName);
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('删除失败', e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAvatar(ServerProfile profile) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      final path = await persistServerAvatar(profile.id, file);
      await controller.setServerAvatar(profile.id, path);
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar('已更新', '服务器头像已保存');
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('头像更新失败', e.toString());
    }
  }

  Future<void> _exportConfig() async {
    final json = exportServerConfig(controller.servers);
    try {
      final path = await FilePicker.saveFile(
        dialogTitle: '导出服务器配置',
        fileName: 'docker-copilot-servers.json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
      if (path == null) return;
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File(path).writeAsString(json);
      }
      if (!mounted) return;
      DialogUtils.showSuccessSnackbar(
        '已导出',
        '配置文件不包含密钥或令牌',
      );
      return;
    } on UnimplementedError {
      await _copyConfig(json);
      return;
    } on MissingPluginException {
      await _copyConfig(json);
      return;
    } catch (_) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('文件导出失败', '已改为复制到剪贴板');
    }
    await _copyConfig(json);
  }

  Future<void> _copyConfig(String json) async {
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    DialogUtils.showSuccessSnackbar(
      '已复制',
      '配置已复制到剪贴板，不包含密钥或令牌',
    );
  }

  Future<void> _importConfigFromFile() async {
    try {
      final result = await FilePicker.pickFiles(
        dialogTitle: '导入服务器配置',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null) return;
      final file = result.files.single;
      final String source;
      if (file.bytes != null) {
        source = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        source = await File(file.path!).readAsString();
      } else {
        throw const FormatException('无法读取所选文件');
      }
      await _applyImportedConfig(source);
      return;
    } on UnimplementedError {
      await _importConfigFromClipboard();
      return;
    } on MissingPluginException {
      await _importConfigFromClipboard();
      return;
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('文件导入失败', '$e');
      return;
    }
  }

  Future<void> _importConfigFromClipboard() async {
    if (!mounted) return;
    final textController = TextEditingController();
    final source = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入服务器配置'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '粘贴 Swift/Flutter 客户端导出的 JSON。密钥不会被导入，导入后需为每个新服务器补充密钥。',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: textController,
                maxLines: 10,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(
                  hintText: '{"users":[...]}',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final value = textController.text.trim();
              if (value.isNotEmpty) {
                Navigator.of(context).pop(value);
              }
            },
            child: const Text('导入'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (source == null || !mounted) return;

    await _applyImportedConfig(source);
  }

  Future<void> _applyImportedConfig(String source) async {
    try {
      final items = parseServerConfig(source);
      final result = await controller.importServers(items);
      if (!mounted) return;
      if (result.requiresCredentials > 0) {
        DialogUtils.showWarningSnackbar(
          '导入完成',
          '成功 ${result.success} 个，其中 ${result.requiresCredentials} 个需要补充密钥',
        );
      } else {
        DialogUtils.showSuccessSnackbar(
          '导入完成',
          '成功 ${result.success} 个服务器',
        );
      }
    } catch (e) {
      if (!mounted) return;
      DialogUtils.showErrorSnackbar('导入失败', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          '服务器',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '添加服务器',
            onPressed: _busy ? null : () => _edit(),
            icon: const Icon(Icons.add),
          ),
          PopupMenuButton<String>(
            tooltip: '配置导入导出',
            onSelected: (value) {
              switch (value) {
                case 'export':
                  _exportConfig();
                  break;
                case 'copy':
                  _copyConfig(exportServerConfig(controller.servers));
                  break;
                case 'import':
                  _importConfigFromFile();
                  break;
                case 'paste':
                  _importConfigFromClipboard();
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'export',
                child: Text('导出配置文件（不含密钥）'),
              ),
              PopupMenuItem(
                value: 'copy',
                child: Text('复制配置到剪贴板'),
              ),
              PopupMenuItem(
                value: 'import',
                child: Text('从文件导入'),
              ),
              PopupMenuItem(
                value: 'paste',
                child: Text('从剪贴板粘贴导入'),
              ),
            ],
          ),
        ],
      ),
      body: Obx(() {
        final servers = controller.servers;
        final activeId = controller.activeServer.value?.id;
        if (servers.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.dns_outlined,
                    size: 48, color: theme.textTheme.bodySmall?.color),
                const SizedBox(height: 12),
                Text(
                  '暂无服务器',
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : () => _edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('添加服务器'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: servers.length,
          itemBuilder: (context, index) {
            final profile = servers[index];
            final isActive = profile.id == activeId;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isActive
                      ? theme.colorScheme.primary.withValues(alpha: 0.5)
                      : theme.dividerColor.withValues(alpha: 0.15),
                  width: isActive ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _switch(profile),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      _buildAvatar(profile, theme),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    profile.displayName,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: theme.textTheme.titleMedium?.color,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isActive) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '当前',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              profile.host,
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: theme.textTheme.bodySmall?.color,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        enabled: !_busy,
                        onSelected: (value) {
                          switch (value) {
                            case 'switch':
                              _switch(profile);
                              break;
                            case 'edit':
                              _edit(profile);
                              break;
                            case 'avatar':
                              _pickAvatar(profile);
                              break;
                            case 'delete':
                              _delete(profile);
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          if (!isActive)
                            const PopupMenuItem(
                              value: 'switch',
                              child: Text('切换到此服务器'),
                            ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('编辑'),
                          ),
                          const PopupMenuItem(
                            value: 'avatar',
                            child: Text('更换头像'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('删除'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildAvatar(ServerProfile profile, ThemeData theme) {
    final path = profile.avatarPath;
    if (path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            file,
            width: 42,
            height: 42,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _defaultAvatar(theme);
            },
          ),
        );
      }
    }
    return _defaultAvatar(theme);
  }

  Widget _defaultAvatar(ThemeData theme) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.dns_outlined,
        size: 20,
        color: theme.colorScheme.primary,
      ),
    );
  }
}
