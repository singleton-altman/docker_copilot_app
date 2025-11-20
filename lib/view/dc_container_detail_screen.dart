import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';

// 静态方法用于显示底部弹出窗口
Future<void> showDetailBottomSheet(
    BuildContext context, DcContainerListModel container) {
  return showModalBottomSheet(
    context: context,
    builder: (context) => DcContainerDetailBottomSheet(container: container),
  );
}

// 将原来的页面改为底部弹出的模态窗口组件
class DcContainerDetailBottomSheet extends StatefulWidget {
  final DcContainerListModel container;

  const DcContainerDetailBottomSheet({super.key, required this.container});

  @override
  State<DcContainerDetailBottomSheet> createState() =>
      _DcContainerDetailBottomSheetState();
}

class _DcContainerDetailBottomSheetState
    extends State<DcContainerDetailBottomSheet> {
  final controller = Get.find<DcController>();
  final nameController = TextEditingController();
  final imageNameController = TextEditingController();
  FocusNode nameFocusNode = FocusNode();

  bool switchStatus = true;

  // 检查是否是 Docker Copilot 自身容器
  bool _isDockerCopilotContainer() {
    final imageName = widget.container.usingImage.toLowerCase();
    return imageName.contains('0nlylty/dockercopilot') ||
        imageName.contains('dockercopilot');
  }

  // 显示 Docker Copilot 容器操作警告
  Future<bool> _showDockerCopilotWarning(String action) async {
    final theme = Theme.of(context);

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '重要提示',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '您正在对 Docker Copilot 服务器容器执行"$action"操作。',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.orange[700],
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '执行此操作可能导致：',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '• App 暂时无法连接到服务器',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '• 出现连接超时或无响应',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '• 需要等待 Docker 容器重启完成',
                          style: TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '请在 Docker 容器${action}完成后，再次使用本应用。',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    '取消',
                    style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '我知道了，继续',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _onStop() async {
    // 如果是 Docker Copilot 容器，先显示警告
    if (_isDockerCopilotContainer()) {
      final warningConfirmed = await _showDockerCopilotWarning('停止');
      if (!warningConfirmed) return;
    }
    final confirmed = await DialogUtils.showCupertinoConfirmDialog(
      context: context,
      title: '确认停止',
      content: '确定要停止该容器吗？',
      confirmText: '停止',
      cancelText: '取消',
    );
    if (confirmed == true) {
      await controller.stopContainer(widget.container.id);
    }
  }

  Future<void> _onStart() async {
    // 如果是 Docker Copilot 容器，先显示警告
    if (_isDockerCopilotContainer()) {
      final warningConfirmed = await _showDockerCopilotWarning('启动');
      if (!warningConfirmed) return;
    }

    final confirmed = await DialogUtils.showCupertinoConfirmDialog(
      context: context,
      title: '确认启动',
      content: '确定要启动该容器吗？',
      confirmText: '启动',
      cancelText: '取消',
    );
    if (confirmed == true) {
      await controller.startContainer(widget.container.id);
    }
  }

  Future<void> _onRestart() async {
    // 如果是 Docker Copilot 容器，先显示警告
    if (_isDockerCopilotContainer()) {
      final warningConfirmed = await _showDockerCopilotWarning('重启');
      if (!warningConfirmed) return;
    }

    final confirmed = await DialogUtils.showCupertinoConfirmDialog(
      context: context,
      title: '确认重启',
      content: '确定要重启该容器吗？',
      confirmText: '重启',
      cancelText: '取消',
    );
    if (confirmed == true) {
      await controller.restartContainer(widget.container.id);
    }
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.15) : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minSize: 0,
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    nameController.text = widget.container.name;
    imageNameController.text = widget.container.usingImage;
  }

  _doRename() async {
    if (nameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    await controller.renameContainer(widget.container.id, nameController.text);
    DialogUtils.showSuccessSnackbar('成功', '重命名成功');
    setState(() {
      // 更新本地容器名称
    });
  }

  Future<void> _showSuccessDialog(String message) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return CupertinoAlertDialog(
          title: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Icon(
              Icons.check_circle_outline,
              size: 40,
              color: theme.colorScheme.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '3',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: Navigator.of(context).pop,
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
  }

  _doUpdate() async {
    if (imageNameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '镜像名称不能为空');
      return;
    }
    if (nameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    // 如果是 Docker Copilot 容器，先显示警告
    if (_isDockerCopilotContainer()) {
      final warningConfirmed = await _showDockerCopilotWarning('更新');
      if (!warningConfirmed) return;
    }

    // 使用统一的确认对话框
    final confirmed = await DialogUtils.showCupertinoConfirmDialog(
      context: context,
      title: '确认更新',
      content: '是否确定更新镜像？',
      confirmText: '确定',
      cancelText: '取消',
    );

    if (confirmed == true) {
      try {
        await controller.updateContainer(
          widget.container.id,
          switchStatus,
          nameController.text,
          imageNameController.text,
        );
        // 使用统一的成功提示
        DialogUtils.showSuccessSnackbar(
          '成功',
          '${nameController.text}镜像更新任务创建成功',
        );
        Navigator.pop(context); // 关闭底部弹出窗口
      } catch (e) {
        DialogUtils.showErrorSnackbar('错误', '更新失败: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Container(
              width: 100,
              height: 5,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            // 标题栏
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.container.name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? Colors.white
                          : theme.textTheme.titleLarge?.color,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      minSize: 0,
                      onPressed: _doUpdate,
                      child: Text(
                        '更新容器',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 内容区域
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadowColor.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- 重命名部分 ---
                    Text(
                      '容器名称',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleMedium?.color,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            controller: nameController,
                            placeholder: '容器新名称',
                            focusNode: nameFocusNode,
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 16),
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? theme.cardColor.withOpacity(0.8)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        CupertinoButton.filled(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          minSize: 0,
                          onPressed: _doRename,
                          child: Text(
                            '重命名',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 32, color: theme.dividerColor),
                    // --- 更新镜像部分 ---
                    Text(
                      '镜像更新设置',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleMedium?.color,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          '当前镜像:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.container.usingImage,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                fontSize: 16,
                                color: isDark
                                    ? Colors.white.withOpacity(0.7)
                                    : theme.textTheme.bodyMedium?.color
                                        ?.withOpacity(0.7)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: imageNameController,
                      placeholder: '新镜像名称 (例如: image:tag)',
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? theme.cardColor.withOpacity(0.8)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '更新后删除旧容器',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.2,
                              color: theme.textTheme.bodyLarge?.color),
                        ),
                        CupertinoSwitch(
                          value: switchStatus,
                          activeColor: theme.colorScheme.primary,
                          onChanged: (v) {
                            setState(() {
                              switchStatus = v;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Divider(height: 32, color: theme.dividerColor),
                    Text(
                      '容器控制',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleMedium?.color,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildControlButton(
                            icon: Icons.stop_outlined,
                            label: '停止',
                            color: theme.colorScheme.error,
                            onPressed: _onStop,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildControlButton(
                            icon: Icons.play_arrow_outlined,
                            label: '启动',
                            color: Colors.green,
                            onPressed: _onStart,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildControlButton(
                            icon: Icons.restart_alt_outlined,
                            label: '重启',
                            color: theme.colorScheme.primary,
                            onPressed: _onRestart,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // 底部操作区（镜像更新）
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          onPressed: () => Navigator.pop(context),
                          child: Text('取消',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary)),
                        ),
                        const SizedBox(width: 16),
                        CupertinoButton.filled(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          onPressed: _doUpdate,
                          child: const Text('确定更新',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
