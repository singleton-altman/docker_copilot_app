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
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.8)
                : Colors.white.withOpacity(0.8),
            largeTitle: Text('镜像列表',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.titleLarge?.color)),
            trailing: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: TextButton(
                style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('一键清理',
                    style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500)),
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
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: CustomScrollView(
                slivers: controller.imageList
                    .map(
                      (item) => SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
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
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(8),
                                    bottomLeft: Radius.circular(8),
                                  ),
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
                                  borderRadius: const BorderRadius.only(
                                    topRight: Radius.circular(8),
                                    bottomRight: Radius.circular(8),
                                  ),
                                  onPressed: (context) {
                                    showDelDialog(context, () {
                                      controller.deleteImage(item.id,
                                          forcus: true);
                                    });
                                  },
                                ),
                              ],
                            ),
                            child: _item(item),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(DcImgaeListModel item) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(8),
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
          // 镜像名称和使用状态
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.image_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: item.inUsed
                      ? theme.colorScheme.error.withOpacity(0.1)
                      : theme.colorScheme.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.inUsed ? '已使用' : '未使用',
                  style: TextStyle(
                    fontSize: 12,
                    color: item.inUsed
                        ? theme.colorScheme.error
                        : theme.colorScheme.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              )
            ],
          ),
          const SizedBox(height: 12),

          // 信息表格
          Container(
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? theme.cardColor.withOpacity(0.8)
                  : const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                // TAG 行
                _buildInfoRow(
                  label: 'TAG',
                  value: item.tag ?? '-',
                  isHighlighted: true,
                ),
                Divider(height: 1, color: Colors.grey.withOpacity(0.1)),

                // 创建时间行
                _buildInfoRow(
                  label: '创建时间',
                  value: item.createTime,
                ),
                Divider(height: 1, color: Colors.grey.withOpacity(0.1)),

                // ID 行
                _buildInfoRow(
                  label: 'ID',
                  value: item.id,
                  valueStyle:
                      const TextStyle(fontSize: 13, fontFamily: 'monospace'),
                ),
                Divider(height: 1, color: Colors.grey.withOpacity(0.1)),

                // 大小行
                _buildInfoRow(
                  label: '大小',
                  value: item.size,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
      {required String label,
      required String value,
      bool isHighlighted = false,
      TextStyle? valueStyle}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
              fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: valueStyle ??
                  TextStyle(
                    fontSize: 14,
                    fontWeight:
                        isHighlighted ? FontWeight.w600 : FontWeight.normal,
                    color: isHighlighted
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodyLarge?.color,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
