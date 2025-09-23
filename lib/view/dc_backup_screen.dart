import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class DcBackupScreen extends StatefulWidget {
  const DcBackupScreen({super.key});

  @override
  State<DcBackupScreen> createState() => _DcBackupScreenState();
}

class _DcBackupScreenState extends State<DcBackupScreen> {
  final controller = Get.put(DcController());
  bool _isTimelineView = false; // State variable for view mode

  @override
  void initState() {
    super.initState();
    controller.getBackupList();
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
                      '向左滑动条目可进行删除或恢复操作。',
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
          return _BackupListItem(item: item, controller: controller);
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
                                  item: item, controller: controller),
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
class _BackupListItem extends StatelessWidget {
  final String item;
  final DcController controller;

  const _BackupListItem({required this.item, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0), // Add spacing between cards
      child: Slidable(
        key: Key(item),
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          extentRatio: 0.5, // Adjust width of action pane
          children: [
            SlidableAction(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              icon: Icons.delete,
              label: '删除',
              onPressed: (context) {
                showDelDialog(context, () {
                  controller.deleteBackup(filename: item);
                });
              },
              borderRadius:
                  BorderRadius.circular(12), // Rounded corners for action
            ),
            const SizedBox(width: 8), // Spacing between actions
            SlidableAction(
              onPressed: (_) {
                showDelDialog(context, () {
                  controller.restoreBackup(item);
                }, okText: '恢复', message: '确定要恢复此备份吗？');
              },
              icon: Icons.restore,
              label: '恢复',
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              borderRadius:
                  BorderRadius.circular(12), // Rounded corners for action
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12.0),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.archive_outlined,
                  color: theme.colorScheme.primary.withOpacity(0.7)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: theme.textTheme.bodyLarge?.color),
                ),
              ),
              Icon(Icons.chevron_left,
                  color: theme.iconTheme.color?.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
