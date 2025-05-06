import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart'; // For date formatting

class DcUpdateProgressScreen extends StatefulWidget {
  const DcUpdateProgressScreen({super.key});

  @override
  State<DcUpdateProgressScreen> createState() => _DcUpdateProgressScreenState();
}

class _DcUpdateProgressScreenState extends State<DcUpdateProgressScreen> {
  final controller = Get.find<DcController>();

  // Helper to format date
  String _formatDateTime(int microsecondsSinceEpoch) {
    final dateTime =
        DateTime.fromMicrosecondsSinceEpoch(microsecondsSinceEpoch);
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          theme.scaffoldBackgroundColor, // Match main theme background
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          CupertinoSliverNavigationBar(
            backgroundColor: isDark
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.8)
                : Colors.white.withOpacity(0.8),
            largeTitle: Text('更新进度',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.titleLarge?.color)),
            trailing: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                child: Text(
                  '一键清除',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: CupertinoTheme.of(context).primaryColor,
                  ),
                ),
                onPressed: () {
                  // Show confirmation dialog
                  showCupertinoDialog(
                    context: context,
                    builder: (context) => CupertinoAlertDialog(
                      title: const Text('确认清除'),
                      content: const Text('确定要清除所有已完成的更新记录吗？'),
                      actions: [
                        CupertinoDialogAction(
                          child: const Text('取消'),
                          onPressed: () => Navigator.pop(context),
                        ),
                        CupertinoDialogAction(
                          isDestructiveAction: true,
                          child: const Text('清除'),
                          onPressed: () {
                            controller
                                .clearCompletedUpdateTasks(); // Call controller method
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
        body: Obx(() {
          if (controller.updateTasks.isEmpty) {
            // 美化空状态显示
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Icon(Icons.update_outlined,
                        size: 40, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '暂无更新任务',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: theme.textTheme.bodyLarge?.color),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '更新容器时会显示进度',
                    style: TextStyle(color: theme.textTheme.bodySmall?.color),
                  ),
                ],
              ),
            );
          } else {
            return ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: controller.updateTasks.length,
              itemBuilder: (context, index) {
                final task = controller.updateTasks[index];
                final isError = task.isDone && task.progress < 100;
                final isSuccess = task.isDone && task.progress == 100;

                // 根据状态设置颜色
                final Color progressColor = isError
                    ? Colors.red.shade400
                    : (isSuccess
                        ? Colors.green.shade400
                        : Colors.blue.shade400);
                final IconData statusIcon = isError
                    ? Icons.error_outline
                    : (isSuccess ? Icons.check_circle_outline : Icons.sync);
                final Color statusColor = isError
                    ? Colors.red.shade700
                    : (isSuccess
                        ? Colors.green.shade700
                        : Colors.blue.shade700);
                final String statusText =
                    isError ? '失败' : (isSuccess ? '完成' : '进行中');

                return Container(
                  margin: const EdgeInsets.only(bottom: 16.0),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 标题栏
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task.containerName,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textTheme.titleMedium?.color,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isError
                                    ? Colors.red.withOpacity(0.1)
                                    : (isSuccess
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.blue.withOpacity(0.1)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon,
                                      size: 14, color: statusColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    statusText,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 创建时间
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 14,
                                color: theme.textTheme.bodySmall?.color),
                            const SizedBox(width: 4),
                            Text(
                              _formatDateTime(task.createDate),
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 进度条区域
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: task.progress / 100.0,
                                  backgroundColor:
                                      progressColor.withOpacity(0.15),
                                  color: progressColor,
                                  minHeight: 10, // 稍微加粗进度条
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: progressColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${task.progress.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: progressColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 更新内容
                      if (task.content.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? theme.cardColor.withOpacity(0.7)
                                : const Color(0xFFF5F7FA),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            task.content,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.textTheme.bodyMedium?.color,
                              height: 1.4,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          }
        }),
      ),
    );
  }
}
