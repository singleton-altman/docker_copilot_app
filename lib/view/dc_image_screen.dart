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
                  ...controller.imageList
                      .map(
                        (item) => SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 20.0),
                            child: Slidable(
                              key: Key(item.name),
                              endActionPane: ActionPane(
                                motion: const ScrollMotion(),
                                extentRatio: 0.4,
                                children: [
                                  SlidableAction(
                                    backgroundColor: theme.colorScheme.error
                                        .withOpacity(0.9),
                                    foregroundColor: theme.colorScheme.onError,
                                    icon: Icons.delete_outline,
                                    borderRadius: BorderRadius.circular(16),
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
                                    borderRadius: BorderRadius.circular(16),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(DcImgaeListModel item) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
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
          // 镜像名称和使用状态
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.layers_outlined,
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
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '镜像信息',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: item.inUsed
                        ? Colors.green.withOpacity(0.15)
                        : theme.colorScheme.secondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: item.inUsed
                          ? Colors.green.withOpacity(0.3)
                          : theme.colorScheme.secondary.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.inUsed ? Icons.check_circle : Icons.info_outlined,
                        size: 16,
                        color: item.inUsed
                            ? Colors.green
                            : theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.inUsed ? '已使用' : '未使用',
                        style: TextStyle(
                          fontSize: 13,
                          color: item.inUsed
                              ? Colors.green
                              : theme.colorScheme.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 信息表格
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            decoration: BoxDecoration(
              color: isDark
                  ? theme.cardColor.withOpacity(0.7)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.dividerColor.withOpacity(0.5),
                width: 0.5,
              ),
            ),
            child: Column(
              children: [
                // TAG 行
                _buildInfoRow(
                  label: '标签',
                  value: item.tag ?? '-',
                  isHighlighted: true,
                ),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 16,
                  endIndent: 16,
                  color: theme.dividerColor.withOpacity(0.3),
                ),

                // 创建时间行
                _buildInfoRow(
                  label: '创建时间',
                  value: item.createTime,
                ),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 16,
                  endIndent: 16,
                  color: theme.dividerColor.withOpacity(0.3),
                ),

                // ID 行
                _buildInfoRow(
                  label: '镜像ID',
                  value: item.id,
                  valueStyle: TextStyle(
                    fontSize: 14,
                    fontFamily: 'monospace',
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  indent: 16,
                  endIndent: 16,
                  color: theme.dividerColor.withOpacity(0.3),
                ),

                // 大小行
                _buildInfoRow(
                  label: '镜像大小',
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
              style: valueStyle ??
                  TextStyle(
                    fontSize: 15,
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
