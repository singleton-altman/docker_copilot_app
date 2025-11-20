import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';

class DcBackupScreen extends StatefulWidget {
  const DcBackupScreen({super.key});

  @override
  State<DcBackupScreen> createState() => _DcBackupScreenState();
}

class _DcBackupScreenState extends State<DcBackupScreen> {
  final controller = Get.find<DcController>();
  bool _isTimelineView = false; // State variable for view mode
  final Set<String> _expandedItems = {}; // 跟踪展开的项目

  @override
  void initState() {
    super.initState();
    controller.getBackupList().then((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? theme.scaffoldBackgroundColor : Colors.white, // 亮色模式下使用纯白色背景
      body: NestedScrollView(
        headerSliverBuilder: (context, scroll) => [
          CupertinoSliverNavigationBar(
            backgroundColor: isDark
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.8)
                : Colors.white.withOpacity(0.8), // 根据主题调整导航栏背景
            largeTitle: Text('备份',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.appBarTheme.foregroundColor)), // 使用主题前景色
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: TextButton(
                    onPressed: () => controller.createBackup2compose(),
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Compose',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(
                      right: 8), // Add margin between buttons
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: TextButton(
                    onPressed: () => controller.createBackup(),
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5), // Adjust padding
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Yaml',
                      style: TextStyle(
                        fontSize: 14, // Match home page button font size
                        fontWeight: FontWeight
                            .w600, // Match home page button font weight
                        color: theme.colorScheme.primary, // 使用主题主色
                      ),
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minSize: 30, // Adjust size as needed
                  onPressed: () {
                    setState(() {
                      _isTimelineView = !_isTimelineView;
                    });
                  },
                  child: Icon(
                    _isTimelineView ? Icons.list : Icons.timeline,
                    color: theme.colorScheme.primary, // 使用主题主色
                    size: 26, // Adjust icon size
                  ),
                ),
              ],
            ),
          )
        ],
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Obx(() {
            if (controller.backupList.isEmpty) {
              return Center(
                  child: Text(
                '暂无备份记录。\n点击右上角"新建备份"按钮创建第一个备份。',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color, fontSize: 16),
              ));
            }

            // Sort the list based on the view mode
            List<String> sortedList = List.from(controller.backupList);
            if (_isTimelineView) {
              sortedList.sort((a, b) {
                final dateA = _parseDateFromBackupName(a);
                final dateB = _parseDateFromBackupName(b);
                // Handle null dates (e.g., items not matching the format)
                if (dateA == null && dateB == null) return 0;
                if (dateA == null)
                  return 1; // Put items without date at the end
                if (dateB == null) return -1;
                return dateB.compareTo(dateA); // Sort descending (newest first)
              });
            } else {
              // Default sort (alphabetical or original order)
              // sortedList.sort(); // Uncomment if alphabetical sort is desired
            }

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12.0, top: 4.0),
                    child: Text(
                      '点击展开条目可进行删除或恢复操作。',
                      style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                          fontSize: 14),
                    ),
                  ),
                ),
                if (_isTimelineView)
                  _buildTimelineView(sortedList) // Render timeline view
                else
                  _buildListView(sortedList), // Render default list view
              ],
            );
          }),
        ),
      ),
    );
  }

  // Builds the default list view using SliverList
  Widget _buildListView(List<String> list) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final item = list[index];
          return _BackupListItem(
            item: item,
            controller: controller,
            isExpanded: _expandedItems.contains(item),
            onToggle: () {
              setState(() {
                if (_expandedItems.contains(item)) {
                  _expandedItems.remove(item);
                } else {
                  _expandedItems.add(item);
                }
              });
            },
          );
        },
        childCount: list.length,
      ),
    );
  }

  // Builds the timeline view (simple version)
  Widget _buildTimelineView(List<String> list) {
    final theme = Theme.of(context);

    // 按日期对备份文件进行分组
    Map<String, List<String>> groupedByDate = {};
    for (final item in list) {
      final date = _parseDateFromBackupName(item);
      // 格式化日期为 YYYY-MM-DD
      final dateString = date != null
          ? '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'
          : '日期未知';

      if (!groupedByDate.containsKey(dateString)) {
        groupedByDate[dateString] = [];
      }
      groupedByDate[dateString]!.add(item);
    }

    // 获取所有日期并按日期排序
    List<String> sortedDates = groupedByDate.keys.toList();
    // 如果有"日期未知"，将其放在最后
    sortedDates.sort((a, b) {
      if (a == '日期未知') return 1;
      if (b == '日期未知') return -1;
      return b.compareTo(a); // 降序排列，最新日期在前
    });

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final dateString = sortedDates[index];
          final itemsForDate = groupedByDate[dateString]!;

          // 时间线表示
          return IntrinsicHeight(
            child: Padding(
              padding:
                  const EdgeInsets.only(left: 8.0, right: 8.0, bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start, // 从顶部开始对齐
                children: [
                  // 时间线指示器（线和点）
                  Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Container(
                        width: 2,
                        height: 20, // 点上方的空间
                        color: index == 0
                            ? Colors.transparent
                            : theme.dividerColor,
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: 2,
                          color: index == sortedDates.length - 1
                              ? Colors.transparent
                              : theme.dividerColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  // 内容卡片
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateString,
                          style: TextStyle(
                            color: theme.textTheme.bodySmall?.color,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // 显示该日期下的所有备份文件
                        ...itemsForDate.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: _BackupListItem(
                                item: item,
                                controller: controller,
                                isExpanded: _expandedItems.contains(item),
                                onToggle: () {
                                  setState(() {
                                    if (_expandedItems.contains(item)) {
                                      _expandedItems.remove(item);
                                    } else {
                                      _expandedItems.add(item);
                                    }
                                  });
                                },
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        childCount: sortedDates.length,
      ),
    );
  }

  // Helper function to parse date from backup name
  DateTime? _parseDateFromBackupName(String backupName) {
    // Matches format: backup-YYYY-MM-DD.(json|yaml|yml)
    final regex = RegExp(r'backup-(\d{4})-(\d{2})-(\d{2})\.(json|yaml|yml)$');
    final match = regex.firstMatch(backupName);
    if (match != null && match.groupCount >= 3) {
      final yearStr = match.group(1)!;
      final monthStr = match.group(2)!;
      final dayStr = match.group(3)!;
      try {
        final year = int.parse(yearStr);
        final month = int.parse(monthStr);
        final day = int.parse(dayStr);
        // Create DateTime object with date only (time defaults to 00:00:00)
        return DateTime(year, month, day);
      } catch (e) {
        // Handle potential parsing errors (e.g., invalid date parts)
        print('Error parsing date from backup name: $backupName, Error: $e');
        return null;
      }
    }
    // Fallback if format doesn't match
    print('Backup name format not recognized: $backupName');
    return null;
  }
}

// Helper widget for backup list item card
class _BackupListItem extends StatefulWidget {
  final String item;
  final DcController controller;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _BackupListItem({
    required this.item,
    required this.controller,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  State<_BackupListItem> createState() => _BackupListItemState();
}

class _BackupListItemState extends State<_BackupListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    if (widget.isExpanded) {
      _animationController.forward();
    }
  }

  @override
  void didUpdateWidget(_BackupListItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded != oldWidget.isExpanded) {
      if (widget.isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.1),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 主要信息行
            InkWell(
              onTap: widget.onToggle,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    // 备份图标容器
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.archive_outlined,
                        size: 24,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // 备份文件名
                    Expanded(
                      child: Text(
                        widget.item,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 展开/收起图标
                    Icon(
                      widget.isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: theme.iconTheme.color,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
            // 展开的操作按钮
            SizeTransition(
              sizeFactor: _animation,
              axisAlignment: -1.0,
              child: _buildExpandedContent(theme, isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedContent(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      decoration: BoxDecoration(
        color:
            isDark ? theme.cardColor.withOpacity(0.7) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.5),
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  showDelDialog(context, () {
                    widget.controller.restoreBackup(widget.item);
                  }, okText: '恢复', message: '确定要恢复此备份吗？');
                },
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.restore, size: 16),
                label: const Text(
                  '恢复',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: 16,
              color: theme.dividerColor.withOpacity(0.3),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  showDelDialog(context, () {
                    widget.controller.deleteBackup(filename: widget.item);
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text(
                  '删除',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
