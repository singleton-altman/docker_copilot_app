import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart';
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';

class DcContainerScreen extends StatefulWidget {
  const DcContainerScreen({super.key});

  @override
  State<DcContainerScreen> createState() => _DcContainerScreenState();
}

class _DcContainerScreenState extends State<DcContainerScreen>
    with TickerProviderStateMixin {
  final controller = Get.find<DcController>();

  // 用于跟踪哪些项目是展开的
  final Set<String> _expandedItems = {};

  // 动画控制器映射
  final Map<String, AnimationController> _controllers = {};
  final Map<String, Animation<double>> _animations = {};

  // 搜索控制器
  final TextEditingController _searchController = TextEditingController();
  final RxString _searchQuery = ''.obs;

  /// 构建状态 Badge（显示在 logo 右上角）
  Widget _buildStatusBadge(String status) {
    final theme = Theme.of(context);
    final isRunning = status.toLowerCase().contains('running');
    final color = isRunning ? Colors.green : Colors.red;

    return Positioned(
      top: -2,
      right: -2,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.cardColor,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.5),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }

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
    // 释放搜索控制器
    _searchController.dispose();
    super.dispose();
  }

  // 过滤容器列表
  List<DcContainerListModel> _filterContainers(
    List<DcContainerListModel> containers,
    String query,
  ) {
    if (query.isEmpty) {
      return containers;
    }
    final lowerQuery = query.toLowerCase();
    return containers.where((container) {
      return container.name.toLowerCase().contains(lowerQuery) ||
          container.id.toLowerCase().contains(lowerQuery) ||
          container.usingImage.toLowerCase().contains(lowerQuery) ||
          container.createImage.toLowerCase().contains(lowerQuery) ||
          container.status.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  // 解析镜像名称（不含 tag）
  String _getImageName(String fullImage) {
    if (fullImage.contains(':')) {
      return fullImage.split(':').first;
    }
    return fullImage;
  }

  // 解析镜像标签
  String? _getImageTag(String fullImage) {
    if (fullImage.contains(':')) {
      return fullImage.split(':').last;
    }
    return null;
  }

  Widget _buildTagChip(String? tag, ThemeData theme) {
    if (tag == null || tag.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? Colors.white.withOpacity(0.08)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.3),
          width: 0.8,
        ),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  /// 构建带动画的更新标签
  Widget _buildAnimatedUpdateChip(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 更新图标
          Icon(
            Icons.update_outlined,
            size: 12,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 4),
          // 更新文字
          Text(
            '更新',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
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

  Widget _buildContainerGroupCard(
    ThemeData theme,
    String title,
    List<DcContainerListModel> items,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.08),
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
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${items.length}',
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
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == items.length - 1;
            return Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: InkWell(
                    focusColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showDetailBottomSheet(context, item),
                    child: _item(theme, item),
                  ),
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

  Widget _item(ThemeData theme, DcContainerListModel item) {
    final theme = Theme.of(context);
    final isExpanded = _expandedItems.contains(item.id);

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
          // 顶部容器信息行
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Logo 带状态 Badge
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ContainerLogoWidget(
                          containerName: item.name,
                          imageName: item.usingImage,
                          size: 48,
                          defaultIcon: Icons.dns_outlined,
                        ),
                        _buildStatusBadge(item.status),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 第一行：名称 + 更新状态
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
                              if (item.haveUpdate)
                                _buildAnimatedUpdateChip(theme),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // 第二行：镜像名称 + Tag
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _getImageName(item.usingImage),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: theme.textTheme.bodyMedium?.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildTagChip(
                                  _getImageTag(item.usingImage), theme),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.runningTime,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
                if (isExpanded) ...[
                  const SizedBox(height: 8),
                  // 分割线
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 20,
                    endIndent: 20,
                    color: theme.dividerColor.withOpacity(0.3),
                  ),
                  const SizedBox(height: 8),
                ],

                // 展开的详细信息
                SizeTransition(
                  sizeFactor: _animations[item.id]!,
                  axisAlignment: 1.0,
                  child: Column(
                    children: [
                      _buildInfoRow('镜像', item.usingImage, isHighlight: true),
                      const SizedBox(height: 12),
                      _buildInfoRow('创建时间', item.createTime),
                      const SizedBox(height: 12),
                      _buildInfoRow('运行时长', item.runningTime),
                      const SizedBox(height: 12),
                      _buildInfoRow('创建镜像', item.createImage),
                    ],
                  ),
                ),
              ],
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
                    fontSize: 18,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  '更新进度',
                  style: TextStyle(
                    fontSize: 15,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          )
        ],
        body: Obx(
          () {
            final filteredContainers = _filterContainers(
              controller.containers,
              _searchQuery.value,
            );
            final running = filteredContainers
                .where((c) => c.status.toLowerCase().contains('running'))
                .toList();
            final stopped = filteredContainers
                .where((c) => !c.status.toLowerCase().contains('running'))
                .toList();

            final slivers = <Widget>[
              // 搜索框
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Obx(
                      () => TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          _searchQuery.value = value;
                        },
                        decoration: InputDecoration(
                          hintText: '搜索容器名称、ID、镜像...',
                          hintStyle: TextStyle(
                            color: theme.textTheme.bodyMedium?.color
                                ?.withOpacity(0.5),
                            fontSize: 15,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: theme.textTheme.bodyMedium?.color
                                ?.withOpacity(0.6),
                          ),
                          suffixIcon: _searchQuery.value.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: theme.textTheme.bodyMedium?.color
                                        ?.withOpacity(0.6),
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _searchQuery.value = '';
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: theme.cardColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ];

            if (controller.containers.isEmpty) {
              slivers.add(_buildEmptyState(
                  theme, Icons.inventory_2_outlined, '暂无容器', '当前没有运行或停止的容器'));
            } else if (filteredContainers.isEmpty) {
              slivers.add(_buildEmptyState(
                  theme, Icons.search_off_outlined, '未找到匹配的容器', '请尝试其他搜索关键词'));
            } else {
              slivers.addAll([
                if (running.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _buildContainerGroupCard(
                      theme,
                      '运行中',
                      running,
                      Colors.green,
                    ),
                  ),
                if (stopped.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _buildContainerGroupCard(
                      theme,
                      '已停止',
                      stopped,
                      theme.colorScheme.secondary,
                    ),
                  ),
              ]);
            }

            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: RefreshIndicator(
                onRefresh: () => controller.getContainers(),
                child: CustomScrollView(
                  slivers: slivers,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  SliverFillRemaining _buildEmptyState(
    ThemeData theme,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return SliverFillRemaining(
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
                icon,
                size: 60,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 16,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
