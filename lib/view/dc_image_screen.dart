import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';

class DcImageScreen extends StatefulWidget {
  const DcImageScreen({super.key});

  @override
  State<DcImageScreen> createState() => _DcImageScreenState();
}

class _DcImageScreenState extends State<DcImageScreen>
    with TickerProviderStateMixin {
  final controller = Get.find<DcController>();

  // 用于跟踪哪些项目是展开的
  final Set<String> _expandedItems = {};

  // 动画控制器映射
  final Map<String, AnimationController> _controllers = {};
  final Map<String, Animation<double>> _animations = {};

  @override
  void initState() {
    super.initState();
    controller.getImageList();
  }

  Widget _buildStatusChip(ThemeData theme, bool inUse) {
    final color = inUse ? Colors.green : theme.colorScheme.secondary;
    final bg = inUse
        ? Colors.green.withOpacity(0.12)
        : theme.colorScheme.secondary.withOpacity(0.12);
    final border = inUse
        ? Colors.green.withOpacity(0.3)
        : theme.colorScheme.secondary.withOpacity(0.3);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            inUse ? Icons.check_circle : Icons.info_outline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            inUse ? '已使用' : '未使用',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemPopupMenu(ThemeData theme, DcImgaeListModel item) {
    return PopupMenuButton<String>(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color:
          theme.brightness == Brightness.dark ? theme.cardColor : Colors.white,
      elevation: 8,
      offset: const Offset(0, 8),
      tooltip: '更多操作',
      onSelected: (value) {
        switch (value) {
          case 'delete':
            showDelDialog(context, () {
              controller.deleteImage(item.id);
            });
            break;
          case 'forceDelete':
            showDelDialog(context, () {
              controller.deleteImage(item.id, forcus: true);
            });
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '删除镜像',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '删除此镜像',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'forceDelete',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.delete_forever,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '强制删除',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '强制删除镜像（即使正在使用）',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.colorScheme.primary.withOpacity(0.2),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.more_vert,
              size: 16,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              '操作',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // 释放所有动画控制器
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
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
            largeTitle: Text('镜像列表',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: theme.appBarTheme.foregroundColor)),
            trailing: PopupMenuButton<String>(
              tooltip: '批量清理',
              onSelected: (value) => _cleanupImages(value),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'untagged',
                  child: Text('清理无标签镜像'),
                ),
                PopupMenuItem(
                  value: 'unused',
                  child: Text('清理未使用镜像'),
                ),
              ],
              icon: Icon(
                Icons.delete_forever_outlined,
                size: 26,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
        body: Obx(
          () {
            // 按使用状态分组镜像
            final usedImages =
                controller.imageList.where((item) => item.inUsed).toList();
            final unusedImages =
                controller.imageList.where((item) => !item.inUsed).toList();

            return RefreshIndicator(
              onRefresh: () => controller.getImageList(),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
                child: CustomScrollView(
                  slivers: [
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 12),
                    ),
                    // 已使用镜像分组
                    if (usedImages.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _buildImageGroupCard(
                          theme,
                          isDark,
                          '已使用镜像',
                          usedImages,
                          theme.colorScheme.primary,
                        ),
                      ),
                    // 未使用镜像分组
                    if (unusedImages.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _buildImageGroupCard(
                          theme,
                          isDark,
                          '未使用镜像',
                          unusedImages,
                          theme.colorScheme.secondary,
                        ),
                      ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 12),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _cleanupImages(String mode) {
    final images = controller.imageList;
    final ids = mode == 'untagged'
        ? images
            .where((el) => el.tag == null || el.tag!.toLowerCase() == 'none')
            .map((el) => el.id)
            .toList()
        : images.where((el) => !el.inUsed).map((el) => el.id).toList();
    if (ids.isEmpty) {
      DialogUtils.showWarningSnackbar(
        '无需清理',
        mode == 'untagged' ? '没有无标签镜像' : '没有未使用镜像',
      );
      return;
    }
    showDelDialog(
      context,
      () => controller.deleteImages(ids),
      title: mode == 'untagged' ? '清理无标签镜像' : '清理未使用镜像',
      message: '将强制删除 ${ids.length} 个镜像，无法撤销。',
      okText: '清理',
    );
  }

  /// 构建镜像分组卡片
  Widget _buildImageGroupCard(
    ThemeData theme,
    bool isDark,
    String title,
    List<DcImgaeListModel> images,
    Color accentColor,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 分组标题
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${images.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 镜像列表
          ...images.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == images.length - 1;

            return Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: _buildListItem(item, theme),
                ),
                if (!isLast)
                  Divider(
                    height: 1,
                    thickness: 0.5,
                    indent: 16,
                    endIndent: 16,
                    color: theme.dividerColor.withOpacity(0.3),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildListItem(DcImgaeListModel item, ThemeData theme) {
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
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 主要信息行
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedItems.remove(item.id);
                } else {
                  _expandedItems.add(item.id);
                }
              });
            },
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 镜像 Logo
                  ContainerLogoWidget(
                    containerName: null,
                    imageName: item.name,
                    size: 52,
                    backgroundOpacity: 0.12,
                  ),
                  const SizedBox(width: 14),
                  // 名称 + 标签 + 简要信息
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 第一行：镜像名称 + 状态
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textTheme.titleLarge?.color,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusChip(theme, item.inUsed),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // 第二行：Tag + 展开箭头
                        Row(
                          children: [
                            // Tag 标签（与容器列表统一风格）
                            if (item.tag != null && item.tag!.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.08)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: theme.dividerColor.withOpacity(0.3),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  item.tag!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: theme.iconTheme.color,
                              size: 22,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 展开的详细信息
          SizeTransition(
            sizeFactor: _animations[item.id]!,
            axisAlignment: -1.0,
            child: _buildExpandedContent(item, theme, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent(
      DcImgaeListModel item, ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      decoration: BoxDecoration(
        color:
            isDark ? theme.cardColor.withOpacity(0.7) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.5),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          // 创建时间行
          _buildInfoRow(
            label: '创建时间',
            value: item.createTime,
            theme: theme,
          ),
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 16,
            endIndent: 16,
            color: theme.dividerColor.withOpacity(0.3),
          ),
          // 镜像ID行
          _buildInfoRow(
            label: '镜像ID',
            value: item.id,
            theme: theme,
            isMonospace: true,
          ),
          Divider(
            height: 1,
            thickness: 0.5,
            indent: 16,
            endIndent: 16,
            color: theme.dividerColor.withOpacity(0.3),
          ),
          // 镜像大小行
          _buildInfoRow(
            label: '镜像大小',
            value: item.size,
            theme: theme,
          ),
          const SizedBox(height: 8),
          // 操作菜单（底部右下角）
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 12, 12),
              child: _buildItemPopupMenu(theme, item),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    required ThemeData theme,
    bool isMonospace = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontFamily: isMonospace ? 'monospace' : null,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
