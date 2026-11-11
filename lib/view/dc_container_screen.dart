import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart';
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';

enum _ContainerFilter { all, running, stopped, updates, watched }

enum _ContainerSort { defaultOrder, name, status }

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
  final Rx<_ContainerFilter> _filter = _ContainerFilter.all.obs;
  final Rx<_ContainerSort> _sort = _ContainerSort.defaultOrder.obs;
  final RxBool _selectionMode = false.obs;
  final RxSet<String> _selectedIds = <String>{}.obs;
  List<String> _visibleIds = const [];

  void _toggleSelectionMode() {
    _selectionMode.value = !_selectionMode.value;
    if (!_selectionMode.value) _selectedIds.clear();
  }

  void _toggleSelected(String id) {
    if (!_selectedIds.add(id)) {
      _selectedIds.remove(id);
    }
  }

  Future<void> _runBatch(String action) async {
    final ids = _selectedIds.toList();
    if (ids.isEmpty) return;
    final label = action == 'start'
        ? '启动'
        : action == 'stop'
            ? '停止'
            : '重启';
    final confirmed = await DialogUtils.showConfirmDialog(
      context: context,
      title: '批量$label',
      content: '将对 ${ids.length} 个容器执行$label操作。',
      confirmText: label,
    );
    if (confirmed != true) return;
    final success = await controller.batchContainerAction(ids, action);
    if (!mounted) return;
    final failed = ids.length - success;
    if (failed == 0) {
      DialogUtils.showSuccessSnackbar('完成', '$success 个容器$label成功');
    } else {
      DialogUtils.showWarningSnackbar(
        '部分完成',
        '$success 个成功，$failed 个失败',
      );
    }
    _selectionMode.value = false;
    _selectedIds.clear();
  }

  Widget _buildBatchBar(ThemeData theme) {
    return Obx(() {
      if (!_selectionMode.value) return const SizedBox.shrink();
      final count = _selectedIds.length;
      return SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border(
              top: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                '已选 $count',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.titleSmall?.color,
                ),
              ),
              TextButton(
                onPressed: () {
                  if (_selectedIds.length == _visibleIds.length) {
                    _selectedIds.clear();
                  } else {
                    _selectedIds.clear();
                    _selectedIds.addAll(_visibleIds);
                  }
                },
                child: Text(
                  _selectedIds.length == _visibleIds.length ? '取消全选' : '全选',
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: count == 0 ? null : () => _runBatch('start'),
                child: const Text('启动'),
              ),
              TextButton(
                onPressed: count == 0 ? null : () => _runBatch('stop'),
                child: const Text('停止'),
              ),
              TextButton(
                onPressed: count == 0 ? null : () => _runBatch('restart'),
                child: const Text('重启'),
              ),
            ],
          ),
        ),
      );
    });
  }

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

  List<DcContainerListModel> _applyFilters(
    List<DcContainerListModel> containers,
    String query,
  ) {
    var result = _filterContainers(containers, query);
    switch (_filter.value) {
      case _ContainerFilter.all:
        break;
      case _ContainerFilter.running:
        result = result
            .where((item) => item.status.toLowerCase().contains('running'))
            .toList();
        break;
      case _ContainerFilter.stopped:
        result = result
            .where((item) => !item.status.toLowerCase().contains('running'))
            .toList();
        break;
      case _ContainerFilter.updates:
        result = result
            .where(
              (item) =>
                  item.haveUpdate &&
                  !controller.isContainerUpdateIgnored(item.id),
            )
            .toList();
        break;
      case _ContainerFilter.watched:
        result = result
            .where(
              (item) => controller.isContainerWatched(
                item.id,
                name: item.name,
              ),
            )
            .toList();
        break;
    }

    switch (_sort.value) {
      case _ContainerSort.defaultOrder:
        break;
      case _ContainerSort.name:
        result.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;
      case _ContainerSort.status:
        result.sort((a, b) {
          final aRunning = a.status.toLowerCase().contains('running') ? 0 : 1;
          final bRunning = b.status.toLowerCase().contains('running') ? 0 : 1;
          final byStatus = aRunning.compareTo(bRunning);
          return byStatus != 0
              ? byStatus
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        break;
    }
    return result;
  }

  Widget _buildFilterBar(ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _filterChip(theme, '全部', _ContainerFilter.all),
          const SizedBox(width: 8),
          _filterChip(theme, '运行中', _ContainerFilter.running),
          const SizedBox(width: 8),
          _filterChip(theme, '已停止', _ContainerFilter.stopped),
          const SizedBox(width: 8),
          _filterChip(theme, '待更新', _ContainerFilter.updates),
          const SizedBox(width: 8),
          _filterChip(theme, '关注', _ContainerFilter.watched),
          const SizedBox(width: 8),
          PopupMenuButton<_ContainerSort>(
            tooltip: '排序',
            onSelected: (value) => _sort.value = value,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _ContainerSort.defaultOrder,
                child: Text('默认排序'),
              ),
              PopupMenuItem(
                value: _ContainerSort.name,
                child: Text('按名称'),
              ),
              PopupMenuItem(
                value: _ContainerSort.status,
                child: Text('按运行状态'),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sort,
                      size: 16, color: theme.textTheme.bodyMedium?.color),
                  const SizedBox(width: 4),
                  Text(
                    '排序',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(
    ThemeData theme,
    String label,
    _ContainerFilter value,
  ) {
    final selected = _filter.value == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _filter.value = value,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        color: selected
            ? theme.colorScheme.onPrimary
            : theme.textTheme.bodyMedium?.color,
      ),
      selectedColor: theme.colorScheme.primary,
      backgroundColor: theme.cardColor,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : theme.dividerColor.withValues(alpha: 0.25),
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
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
                    onTap: () {
                      if (_selectionMode.value) {
                        _toggleSelected(item.id);
                      } else {
                        showDetailBottomSheet(context, item);
                      }
                    },
                    onLongPress: () {
                      if (!_selectionMode.value) {
                        _selectionMode.value = true;
                      }
                      _toggleSelected(item.id);
                    },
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
                    if (_selectionMode.value) ...[
                      Icon(
                        _selectedIds.contains(item.id)
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: _selectedIds.contains(item.id)
                            ? theme.colorScheme.primary
                            : theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 8),
                    ],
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
                              if (item.haveUpdate &&
                                  !controller.isContainerUpdateIgnored(item.id))
                                _buildAnimatedUpdateChip(theme),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                tooltip: controller.isContainerWatched(
                                  item.id,
                                  name: item.name,
                                )
                                    ? '取消关注'
                                    : '关注容器',
                                onPressed: () =>
                                    controller.toggleContainerWatch(
                                  item.id,
                                  name: item.name,
                                ),
                                icon: Icon(
                                  controller.isContainerWatched(
                                    item.id,
                                    name: item.name,
                                  )
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 19,
                                  color: Colors.amber,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // 第二行：镜像名称 + Tag
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.usingImageIsIdResolved
                                      ? item.usingImage
                                      : _getImageName(item.usingImage),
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
                              if (item.usingImageIsIdResolved)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    '镜像 ID',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orange,
                                    ),
                                  ),
                                )
                              else
                                _buildTagChip(
                                  _getImageTag(item.usingImage),
                                  theme,
                                ),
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
                if (item.composeProject.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.account_tree_outlined,
                        size: 13,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${item.composeProject}'
                          '${item.composeService.isEmpty ? '' : ' / ${item.composeService}'}',
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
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
            trailing: Obx(
              () => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: _toggleSelectionMode,
                    child: Text(_selectionMode.value ? '完成' : '选择'),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextButton(
                      onPressed: () => Get.toNamed('dc/update'),
                      style: TextButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        '更新进度',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
        body: Obx(
          () {
            final filteredContainers = _applyFilters(
              controller.containers,
              _searchQuery.value,
            );
            _visibleIds = filteredContainers.map((item) => item.id).toList();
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
              SliverToBoxAdapter(
                child: _buildFilterBar(theme),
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
      bottomNavigationBar: _buildBatchBar(theme),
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
