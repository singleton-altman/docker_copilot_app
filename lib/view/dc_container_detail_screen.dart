import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';

import '../controller/dc_controller.dart';

// 将原来的页面改为底部弹出的模态窗口组件
class DcContainerDetailBottomSheet extends StatefulWidget {
  final DcContainerListModel container;

  const DcContainerDetailBottomSheet({super.key, required this.container});

  @override
  State<DcContainerDetailBottomSheet> createState() =>
      _DcContainerDetailBottomSheetState();

  // 静态方法用于显示底部弹出窗口
  static Future<void> show(
      BuildContext context, DcContainerListModel container) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true, // 允许内容滚动
      backgroundColor: Colors.transparent, // 透明背景
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      builder: (context) => DcContainerDetailBottomSheet(container: container),
    );
  }
}

class _DcContainerDetailBottomSheetState
    extends State<DcContainerDetailBottomSheet> {
  final controller = Get.find<DcController>();
  final nameController = TextEditingController();
  final imageNameController = TextEditingController();
  FocusNode nameFocusNode = FocusNode();

  bool switchStatus = true;

  @override
  void initState() {
    super.initState();
    nameController.text = widget.container.name;
    imageNameController.text = widget.container.usingImage;
  }

  _doRename() async {
    if (nameController.text.isEmpty) {
      Get.snackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    await controller.renameContainer(widget.container.id, nameController.text);
    Get.snackbar('成功', '重命名成功');
    setState(() {
      // 更新本地容器名称
    });
  }

  _doUpdate() async {
    if (imageNameController.text.isEmpty) {
      Get.snackbar('错误', '镜像名称不能为空');
      return;
    }
    if (nameController.text.isEmpty) {
      Get.snackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());
    showDialog(
        context: context,
        builder: (context) {
          final theme = Theme.of(context);
          return CupertinoAlertDialog(
            content: Text('是否确定更新镜像？',
                style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('取消',
                    style: TextStyle(color: theme.colorScheme.primary)),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(context); // 关闭确认对话框
                  try {
                    await controller.updateContainer(
                      widget.container.id,
                      switchStatus,
                      nameController.text,
                      imageNameController.text,
                    );
                    Navigator.pop(context); // 关闭底部弹出窗口
                    Get.snackbar(
                      '${nameController.text}镜像更新任务创建成功',
                      '前往查看',
                      snackPosition: SnackPosition.BOTTOM,
                      mainButton: TextButton(
                        onPressed: () => Get.toNamed('/dc/update'),
                        child: const Text('查看进度'),
                      ),
                    );
                  } catch (e) {
                    //
                  }
                },
                child: Text('确定',
                    style: TextStyle(color: theme.colorScheme.primary)),
              ),
            ],
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      // 移除固定高度，使弹窗根据内容自适应大小
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min, // 设置为最小尺寸，使弹窗只占用所需的空间
          children: [
            // 顶部拖动条
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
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
                          horizontal: 10, vertical: 4),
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
                          padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  ],
                ),
              ),
            ),
            // 在这里添加一个SizedBox作为底部填充
            SizedBox(
                height: MediaQuery.of(context).padding.bottom +
                    16), // 考虑安全区域并额外增加16的间距
          ],
        ),
      ),
    );
  }
}

// 保留原有的页面类以保持兼容性，但内部使用底部弹出窗口
class DcContainerDetailScreen extends StatelessWidget {
  const DcContainerDetailScreen({super.key});
  Map<String, dynamic>? get arguments => Get.arguments;

  @override
  Widget build(BuildContext context) {
    final container = arguments!['model'] as DcContainerListModel;

    // 使用 Builder 确保有正确的 context
    return Builder(
      builder: (context) {
        // 延迟一帧显示底部弹出窗口，然后返回上一页
        WidgetsBinding.instance.addPostFrameCallback((_) {
          DcContainerDetailBottomSheet.show(context, container).then((_) {
            Get.back();
          });
        });

        // 返回一个透明的脚手架，等待底部弹出窗口显示
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Container(),
        );
      },
    );
  }
}
