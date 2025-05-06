import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';

import '../controller/dc_controller.dart';

class DcContainerDetailScreen extends StatefulWidget {
  const DcContainerDetailScreen({super.key});
  Map<String, dynamic>? get arguments => Get.arguments;
  @override
  State<DcContainerDetailScreen> createState() =>
      _DcContainerDetailScreenState();
}

class _DcContainerDetailScreenState extends State<DcContainerDetailScreen> {
  final controller = Get.find<DcController>();
  final nameController = TextEditingController();
  final imageNameController = TextEditingController();
  FocusNode nameFocusNode = FocusNode();

  bool switchStatus = true;

  late DcContainerListModel container;
  @override
  void initState() {
    super.initState();
    container = widget.arguments!['model'];
    nameController.text = container.name;
    imageNameController.text = container.usingImage;
  }

  _doRename() async {
    if (nameController.text.isEmpty) {
      Get.snackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    await controller.renameContainer(container.id, nameController.text);
    Get.snackbar('成功', '重命名成功');
    setState(() {
      container = container.copyWith(name: nameController.text);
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
          return CupertinoAlertDialog(
            content: const Text('是否确定更新镜像？'),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () async {
                  Get.back();
                  try {
                    await controller.updateContainer(
                      container.id,
                      switchStatus,
                      nameController.text,
                      imageNameController.text,
                    );
                    Get.back();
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
                child: const Text('确定'),
              ),
            ],
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // 使用主题背景色
      body: NestedScrollView(
        headerSliverBuilder: (context, scroll) => [
          CupertinoSliverNavigationBar(
            backgroundColor: isDark
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.8)
                : Colors.white.withOpacity(0.8), // 根据主题设置导航栏背景色
            largeTitle: Text(
              container.name,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.titleLarge?.color), // 使用主题文本颜色
            ),
            trailing: Container(
              // 使用 Container 包裹以添加背景色，类似首页按钮
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: CupertinoButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minSize: 0,
                onPressed: _doUpdate,
                child: Text(
                  '更新容器',
                  style: TextStyle(
                    fontSize: 14, // 稍微调整字体大小以适应按钮
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary, // 使用主题主色
                  ),
                ),
              ),
            ),
          )
        ],
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              // 使用 SliverPadding 统一控制内边距
              padding: const EdgeInsets.all(16.0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 合并后的容器设置区域
                  Container(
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
                                  horizontal: 16), // 调整按钮内边距
                              onPressed: _doRename,
                              child: const Text(
                                '重命名',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        Divider(height: 32, color: theme.dividerColor), // 分隔线
                        // --- 更新镜像部分 ---
                        Text(
                          '镜像更新设置',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.titleMedium?.color,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text(
                              '当前镜像:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                container.usingImage,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                    fontSize: 16,
                                    color: theme.textTheme.bodyMedium?.color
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
                            )
                          ],
                        ),
                        // 更新按钮移到卡片底部，可选
                        // const SizedBox(height: 16),
                        // CupertinoButton.filled(
                        //   padding: EdgeInsets.zero,
                        //   onPressed: _doUpdate, // 注意：更新按钮的触发逻辑在导航栏，这里只是示例
                        //   child: const Text(
                        //     '确认更新设置',
                        //     style: TextStyle(
                        //         fontSize: 16, fontWeight: FontWeight.w600),
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30), // 底部留白
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
