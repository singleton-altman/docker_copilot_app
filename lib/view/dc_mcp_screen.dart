import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/model/dc_mcp_model.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class DcMcpScreen extends StatefulWidget {
  const DcMcpScreen({super.key});

  @override
  State<DcMcpScreen> createState() => _DcMcpScreenState();
}

class _DcMcpScreenState extends State<DcMcpScreen> {
  final controller = Get.find<DcController>();
  final keyController = TextEditingController();

  bool _enabled = false;
  bool _hasAccessKey = false;
  bool _showKey = false;
  bool _loading = true;
  bool _saving = false;
  String _endpoint = '/mcp';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    keyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final config = await controller.service.getMcpConfig();
      if (!mounted) return;
      setState(() {
        _apply(config);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.isUnsupported ? '服务端版本过低，MCP 配置需要 v2.4.1 及以上' : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'MCP 配置读取失败';
        _loading = false;
      });
    }
  }

  void _apply(DcMcpConfigModel config) {
    _enabled = config.enabled;
    _hasAccessKey = config.hasAccessKey;
    _endpoint = config.endpoint.isEmpty ? '/mcp' : config.endpoint;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final config = await controller.service.saveMcpConfig(
        enabled: _enabled,
        accessKey: keyController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _apply(config);
        keyController.clear();
      });
      DialogUtils.showSuccessSnackbar('已保存', '配置已热生效，无需重启服务端');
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

  String get _fullEndpoint {
    final host = controller.config.value?.host ?? '';
    if (host.isEmpty) return _endpoint;
    final base = host.replaceAll(RegExp(r'/+$'), '');
    return '$base$_endpoint';
  }

  Future<void> _copyEndpoint() async {
    await Clipboard.setData(ClipboardData(text: _fullEndpoint));
    if (!mounted) return;
    DialogUtils.showSuccessSnackbar('已复制', _fullEndpoint);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'MCP 服务',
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
    if (_loading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline,
                  size: 40, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('重试')),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.smart_toy_outlined,
                  size: 22, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '开启后，Claude Desktop 等 AI 客户端可通过 MCP 协议连接此服务器，'
                  '读取与操作容器和 compose。修改即时生效，无需重启服务端。',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '端点地址',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleSmall?.color,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? theme.cardColor : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  _fullEndpoint,
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ),
              IconButton(
                tooltip: '复制',
                onPressed: _copyEndpoint,
                icon: const Icon(Icons.copy_outlined, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? theme.cardColor : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.power_settings_new, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '启用 MCP 服务',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.titleSmall?.color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '关闭后端点拒绝全部 MCP 请求',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoSwitch(
                    value: _enabled,
                    activeTrackColor: theme.colorScheme.primary,
                    onChanged: (value) => setState(() => _enabled = value),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Icon(Icons.key_outlined, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '访问密钥',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleSmall?.color,
                      ),
                    ),
                  ),
                  Text(
                    _hasAccessKey ? '已设置' : '未设置',
                    style: TextStyle(
                      fontSize: 11,
                      color: _hasAccessKey
                          ? Colors.green
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: keyController,
                obscureText: !_showKey,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: _hasAccessKey ? '留空保存则沿用现值' : '至少 8 位',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showKey ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () => setState(() => _showKey = !_showKey),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'AI 客户端使用 Bearer 方式调用此密钥。',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 46,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存配置'),
          ),
        ),
      ],
    );
  }
}
