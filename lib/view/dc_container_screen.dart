import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart';

class DcContainerScreen extends StatefulWidget {
  const DcContainerScreen({super.key});

  @override
  State<DcContainerScreen> createState() => _DcContainerScreenState();
}

class _DcContainerScreenState extends State<DcContainerScreen> with TickerProviderStateMixin {
  final controller = Get.find<DcController>();
  
  // 用于跟踪哪些项目是展开的
  final Set<String> _expandedItems = {};
  
  // 动画控制器映射
  final Map<String, AnimationController> _controllers = {};
  final Map<String, Animation<double>> _animations = {};
  
  @override
  void initState() {
    super.initState();
    controller.getContainers();
  }

  @override
  void dispose() {
    // 释放所有动画控制器
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // 构建信息行
  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isHighlight ? FontWeight.w600 : FontWeight.normal,
              color: isHighlight
                  ? theme.colorScheme.primary
                  : theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(DcContainerListModel item) {
    final theme = Theme.of(context);
    final isExpanded = _expandedItems.contains(item.id);
    final isDark = theme.brightness == Brightness.dark;
    
    // 初始化动画控制器（如果尚未创建）
    if (!_controllers.containsKey(item.id)) {
      _controllers[item.id] = AnimationController(
        duration: const Duration(milliseconds: 300),
        vsync: this,
      );
      _animations[item.id] = CurvedAnimation(
        parent: _controllers[item.id]!,
        curve: Curves.easeInOut,
      );
    }
    
    // 根据展开状态更新动画
    if (isExpanded) {
      _controllers[item.id]!.forward();
    } else {
      _controllers[item.id]!.reverse();
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部容器信息行
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.dns_outlined,
                    size: 24,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ID: ${item.id.substring(0, 12)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: item.status == 'running'
                        ? Colors.green.withOpacity(0.15)
                        : Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: item.status == 'running'
                              ? Colors.green
                              : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.status == 'running' ? '运行中' : '已停止',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: item.status == 'running'
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (item.haveUpdate)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiary.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.new_releases_outlined,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
              ],
            ),
          ),
          
          // 分割线
          Divider(
            height: 1,
            thickness: 1,
            indent: 20,
            endIndent: 20,
            color: theme.dividerColor.withOpacity(0.3),
          ),
          
          // 展开的详细信息
          SizeTransition(
            sizeFactor: _animations[item.id]!,
            axisAlignment: -1.0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? theme.cardColor.withOpacity(0.7) : const Color(0xFFF8FAFC),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  _buildInfoRow('镜像', item.usingImage, isHighlight: true),
                  const SizedBox(height: 16),
                  _buildInfoRow('创建时间', item.createTime),
                  const SizedBox(height: 16),
                  _buildInfoRow('运行时长', item.runningTime),
                ],
              ),
            ),
          ),
        ],
      ),
    );
}

@override
Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, scroll) => [
          CupertinoSliverNavigationBar(
            backgroundColor: isDark
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.95)
                : Colors.white.withOpacity(0.95),
            largeTitle: Text('容器列表',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 26,
                    color: theme.textTheme.titleLarge?.color)),
            trailing: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () => Get.toNamed('dc/update'),
                style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.update_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '更新进度',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
        body: Obx(
          () => RefreshIndicator(
            onRefresh: () => controller.getContainers(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: CustomScrollView(
                slivers: [
                  if (controller.containers.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 60,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              '暂无容器',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.titleLarge?.color,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '当前没有运行或停止的容器',
                              style: TextStyle(
                                fontSize: 16,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...controller.containers.map(
                      (item) => SliverToBoxAdapter(
                        child: Slidable(
                          useTextDirection: true,
                          key: Key(item.name),
                          endActionPane: ActionPane(
                            motion: const ScrollMotion(),
                            extentRatio: 0.4, // 调整滑动按钮区域占比
                            children: [
                              // 停止操作
                              SlidableAction(
                                backgroundColor: theme.colorScheme.error.withOpacity(0.9),
                                foregroundColor: theme.colorScheme.onError,
                                icon: Icons.stop_outlined,
                                label: '停止', // 修复：使用label而不是child
                                spacing: 8,
                                borderRadius: BorderRadius.circular(16), // 增加圆角
                                flex: 1, // 调整按钮大小比例
                                onPressed: (context) {
                                  showDelDialog(
                                    context,
                                    () {
                                      controller.stopContainer(item.id);
                                    },
                                    okText: '停止',
                                    message: '确定要停止容器吗？',
                                  );
                                },
                              ),
                              // 启动操作
                              SlidableAction(
                                backgroundColor: Colors.green.withOpacity(0.9),
                                foregroundColor: Colors.white,
                                icon: Icons.play_arrow_outlined,
                                label: '启动', // 修复：使用label而不是child
                                spacing: 8,
                                borderRadius: BorderRadius.circular(16), // 增加圆角
                                flex: 1, // 调整按钮大小比例
                                onPressed: (context) {
                                  showDelDialog(
                                    context,
                                    () {
                                      controller.startContainer(item.id);
                                    },
                                    okText: '启动',
                                    message: '确定要启动容器吗？',
                                  );
                                },
                              ),
                              // 重启操作
                              SlidableAction(
                                backgroundColor: theme.colorScheme.primary.withOpacity(0.9),
                                foregroundColor: theme.colorScheme.onPrimary,
                                icon: Icons.restart_alt_outlined,
                                label: '重启', // 修复：使用label而不是child
                                spacing: 8,
                                borderRadius: BorderRadius.circular(16), // 增加圆角
                                flex: 1, // 调整按钮大小比例
                                onPressed: (context) {
                                  showDelDialog(
                                    context,
                                    () {
                                      controller.restartContainer(item.id);
                                    },
                                    okText: '重启',
                                    message: '确定要重启容器吗？',
                                  );
                                },
                              ),
                            ],
                          ),
                          child: GestureDetector(
                            onDoubleTap: () {
                              // 双击弹出容器详情页面
                              DcContainerDetailBottomSheet.show(context, item);
                            },
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                // 单击展开/收起详情
                                setState(() {
                                  if (_expandedItems.contains(item.id)) {
                                    _expandedItems.remove(item.id);
                                  } else {
                                    _expandedItems.add(item.id);
                                  }
                                });
                              },
                              child: _item(item),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
