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
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.9)
                : Colors.white.withOpacity(0.9),
            largeTitle: Text('更新进度',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    color: theme.appBarTheme.foregroundColor)),
            trailing: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  '一键清除',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.error,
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
                          child: Text('取消',
                              style: TextStyle(
                                  color: theme.colorScheme.primary)),
                          onPressed: () => Navigator.pop(context),
                        ),
                        CupertinoDialogAction(
                          isDestructiveAction: true,
                          child: const Text('清除'),
                          onPressed: () {
                            controller
                                .clearCompletedUpdateTasks(); // Call controller method
                            Navigator.pop(context);
                            // 添加清除成功的提示
                            Get.snackbar(
                              '清除成功',
                              '已完成的更新记录已清除',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor:
                                  theme.colorScheme.primary.withOpacity(0.8),
                              colorText: theme.colorScheme.onPrimary,
                              margin: const EdgeInsets.all(16),
                            );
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
              child: Container(
                width: MediaQuery.of(context).size.width * 0.8,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadowColor.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.update_outlined,
                          size: 56, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '暂无更新任务',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '更新容器时会显示进度',
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Icon(
                        Icons.arrow_downward,
                        size: 24,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          } else {
            return RefreshIndicator(
              onRefresh: () async {
                // 可以添加刷新逻辑，如果需要的话
              },
              color: theme.colorScheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.all(20.0),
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
                          : theme.colorScheme.primary);
                  final IconData statusIcon = isError
                      ? Icons.error_outline
                      : (isSuccess ? Icons.check_circle_outline : Icons.sync);
                  final Color statusColor = isError
                      ? Colors.red.shade700
                      : (isSuccess
                          ? Colors.green.shade700
                          : theme.colorScheme.primary);
                  final String statusText =
                      isError ? '失败' : (isSuccess ? '完成' : '进行中');

                  return Container(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 标题栏
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.inventory_2_outlined,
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
                                      task.containerName,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textTheme.titleLarge?.color,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'ID: ${task.id.substring(0, task.id.length < 12 ? task.id.length : 12)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: theme.textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isError
                                      ? Colors.red.withOpacity(0.15)
                                      : (isSuccess
                                          ? Colors.green.withOpacity(0.15)
                                          : theme.colorScheme.primary.withOpacity(0.15)),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(statusIcon,
                                        size: 16, color: statusColor),
                                    const SizedBox(width: 6),
                                    Text(
                                      statusText,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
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
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Row(
                            children: [
                              Icon(Icons.access_time,
                                  size: 16,
                                  color: theme.textTheme.bodySmall?.color),
                              const SizedBox(width: 8),
                              Text(
                                _formatDateTime(task.createDate),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: theme.textTheme.bodySmall?.color,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 进度条区域
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: task.progress / 100.0,
                                  backgroundColor:
                                      progressColor.withOpacity(0.15),
                                  color: progressColor,
                                  minHeight: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '更新进度',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: theme.textTheme.bodyMedium?.color,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: progressColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${task.progress.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: progressColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 更新内容
                        if (task.content.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? theme.cardColor.withOpacity(0.8)
                                  : const Color(0xFFF5F7FA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? Colors.transparent
                                    : const Color(0xFFE5E9F2),
                              ),
                            ),
                            child: Text(
                              task.content,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 20),
                      ],
                    ),
                  );
                },
              ),
            );
          }
        }),
      ),
    );
  }
}