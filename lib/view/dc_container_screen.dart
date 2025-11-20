import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart';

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
      decoration: BoxDecoration(
        color: theme.cardColor,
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.cardColor,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                    // 状态徽标移至下方操作行
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: item.status == 'running'
                            ? Colors.green.withOpacity(0.15)
                            : Colors.red.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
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
                    if (item.haveUpdate) const SizedBox(width: 12),
                    if (item.haveUpdate)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.tertiary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.new_releases_outlined,
                              size: 16,
                              color: theme.colorScheme.tertiary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '有更新',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.tertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    IconButton(
                      tooltip: isExpanded ? '收起更多信息' : '展开更多信息',
                      onPressed: () {
                        setState(() {
                          if (_expandedItems.contains(item.id)) {
                            _expandedItems.remove(item.id);
                          } else {
                            _expandedItems.add(item.id);
                          }
                        });
                      },
                      icon: Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: theme.iconTheme.color,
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
                      const SizedBox(height: 16),
                      _buildInfoRow('创建时间', item.createTime),
                      const SizedBox(height: 16),
                      _buildInfoRow('运行时长', item.runningTime),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          () {
            final filteredContainers = _filterContainers(
              controller.containers,
              _searchQuery.value,
            );
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: RefreshIndicator(
                onRefresh: () => controller.getContainers(),
                child: CustomScrollView(
                  slivers: [
                    // 搜索框
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.all(8),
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
                    if (controller.containers.isEmpty)
                      SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.1),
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
                    else if (filteredContainers.isEmpty)
                      SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.search_off_outlined,
                                  size: 60,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                '未找到匹配的容器',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: theme.textTheme.titleLarge?.color,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '请尝试其他搜索关键词',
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
                      ...filteredContainers.map(
                        (item) => SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: InkWell(
                              focusColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              hoverColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => showDetailBottomSheet(context, item),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _item(item),
                              ),
                            ),
                          ),
                        ),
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
}
