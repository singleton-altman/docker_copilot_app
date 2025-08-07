import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';

class DcImageScreen extends StatefulWidget {
  const DcImageScreen({super.key});

  @override
  State<DcImageScreen> createState() => _DcImageScreenState();
}

class _DcImageScreenState extends State<DcImageScreen> {
  final controller = Get.find<DcController>();
  
  // 用于跟踪哪些项目是展开的
  final Set<String> _expandedItems = {};
  
  @override
  void initState() {
    super.initState();
    controller.getImageList();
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
                    fontSize: 26,
                    color: theme.appBarTheme.foregroundColor)),
            trailing: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('一键清理',
                    style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
                onPressed: () {
                  showDelDialog(context, () {
                    final ids = controller.imageList
                        .where((el) =>
                            el.tag == null || el.tag!.toLowerCase() == 'none')
                        .map((el) => el.id)
                        .toList();
                    controller.deleteImages(ids);
                  }, okText: '清理', message: '确定要清理所有无 tag 镜像吗？');
                },
              ),
            ),
          )
        ],
        body: Obx(
          () => RefreshIndicator(
            onRefresh: () => controller.getImageList(),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 12),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = controller.imageList[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Slidable(
                            key: Key(item.name),
                            endActionPane: ActionPane(
                              motion: const ScrollMotion(),
                              extentRatio: 0.4,
                              children: [
                                SlidableAction(
                                  backgroundColor:
                                      theme.colorScheme.error.withOpacity(0.9),
                                  foregroundColor: theme.colorScheme.onError,
                                  icon: Icons.delete_outline,
                                  borderRadius: BorderRadius.circular(12),
                                  label: '删除',
                                  onPressed: (context) {
                                    showDelDialog(context, () {
                                      controller.deleteImage(item.id);
                                    });
                                  },
                                ),
                                SlidableAction(
                                  backgroundColor: theme.colorScheme.error,
                                  foregroundColor: theme.colorScheme.onError,
                                  icon: Icons.delete_forever,
                                  label: '强制\n删除',
                                  borderRadius: BorderRadius.circular(12),
                                  onPressed: (context) {
                                    showDelDialog(context, () {
                                      controller.deleteImage(item.id,
                                          forcus: true);
                                    });
                                  },
                                ),
                              ],
                            ),
                            child: _buildListItem(item, theme),
                          ),
                        );
                      },
                      childCount: controller.imageList.length,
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

  Widget _buildListItem(DcImgaeListModel item, ThemeData theme) {
    final isExpanded = _expandedItems.contains(item.id);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // 镜像图标
                  Icon(
                    Icons.layers_outlined,
                    size: 24,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 16),
                  // 镜像名称和标签
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.tag ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 状态标签
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: item.inUsed
                          ? Colors.green.withOpacity(0.15)
                          : theme.colorScheme.secondary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      item.inUsed ? '已使用' : '未使用',
                      style: TextStyle(
                        fontSize: 12,
                        color: item.inUsed
                            ? Colors.green
                            : theme.colorScheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 展开/收起图标
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: theme.iconTheme.color,
                  ),
                ],
              ),
            ),
          ),
          // 展开的详细信息
          if (isExpanded) ...[
            Divider(
              height: 1,
              thickness: 0.5,
              color: theme.dividerColor.withOpacity(0.3),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('创建时间', item.createTime, theme),
                  const SizedBox(height: 12),
                  _buildInfoRow('镜像ID', item.id, theme,
                      isMonospace: true),
                  const SizedBox(height: 12),
                  _buildInfoRow('镜像大小', item.size, theme),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, ThemeData theme,
      {bool isMonospace = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontFamily: isMonospace ? 'monospace' : null,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }
}