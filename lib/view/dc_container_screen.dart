import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';

class DcContainerScreen extends StatefulWidget {
  const DcContainerScreen({super.key});

  @override
  State<DcContainerScreen> createState() => _DcContainerScreenState();
}

class _DcContainerScreenState extends State<DcContainerScreen> {
  final controller = Get.find<DcController>();
  @override
  void initState() {
    super.initState();
    controller.getContainers();
  }

  // 构建信息行
  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8), // Add some space between label and value
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end, // Align value to the right
            overflow: TextOverflow.ellipsis, // Ellipsis for overflow
            maxLines: 1, // Ensure it stays on one line
            style: TextStyle(
              fontSize: 14,
              fontWeight: isHighlight ? FontWeight.w600 : FontWeight.normal,
              color: isHighlight ? Colors.blue.shade700 : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(DcContainerListModel item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.dns_outlined,
                      size: 18,
                      color: Colors.blue.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.status == 'running'
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.status == 'running' ? '运行中' : '已停止',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: item.status == 'running'
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (item.haveUpdate)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '有更新',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(
                  height: 8,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow('镜像', item.usingImage, isHighlight: true),
                      const Divider(height: 16),
                      _buildInfoRow('创建时间', item.createTime),
                      const Divider(height: 16),
                      _buildInfoRow('运行时长', item.runningTime),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: Colors.grey.shade400,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: NestedScrollView(
        headerSliverBuilder: (context, scroll) => [
          CupertinoSliverNavigationBar(
            backgroundColor: Colors.white.withOpacity(0.8),
            largeTitle: const Text('容器列表',
                style: TextStyle(fontWeight: FontWeight.w600)),
            trailing: Container(
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: TextButton(
                onPressed: () => Get.toNamed('dc/update'),
                style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                  padding: const EdgeInsets.all(4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  '更新进度',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue,
                  ),
                ),
              ),
            ),
          )
        ],
        body: Obx(
          () => RefreshIndicator(
            onRefresh: () => controller.getContainers(),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: CustomScrollView(
                slivers: controller.containers
                    .map(
                      (item) => SliverToBoxAdapter(
                        child: Column(
                          children: [
                            Slidable(
                              useTextDirection: true,
                              key: Key(item.name),
                              endActionPane: ActionPane(
                                motion: const ScrollMotion(),
                                children: [
                                  SlidableAction(
                                    backgroundColor:
                                        Colors.red.withOpacity(0.9),
                                    foregroundColor: Colors.white,
                                    icon: Icons.stop_outlined,
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(8),
                                      bottomLeft: Radius.circular(8),
                                    ),
                                    // label: '停止',
                                    onPressed: (context) {
                                      showDelDialog(
                                        context,
                                        () {
                                          controller.stopContainer(item.id);
                                        },
                                        okText: '停止',
                                        message: '确定要停止容器吗？',
                                      );
                                    },
                                  ),
                                  SlidableAction(
                                    backgroundColor:
                                        Colors.green.withOpacity(0.9),
                                    foregroundColor: Colors.white,
                                    icon: Icons.play_arrow_outlined,
                                    // label: '启动',
                                    onPressed: (context) {
                                      showDelDialog(
                                        context,
                                        () {
                                          controller.startContainer(item.id);
                                        },
                                        okText: '启动',
                                        message: '确定要启动容器吗？',
                                      );
                                    },
                                  ),
                                  SlidableAction(
                                    backgroundColor:
                                        Colors.blue.withOpacity(0.9),
                                    foregroundColor: Colors.white,
                                    icon: Icons.restart_alt_outlined,
                                    borderRadius: const BorderRadius.only(
                                      topRight: Radius.circular(8),
                                      bottomRight: Radius.circular(8),
                                    ),
                                    // label: '重启',
                                    onPressed: (context) {
                                      showDelDialog(
                                        context,
                                        () {
                                          controller.restartContainer(item.id);
                                        },
                                        okText: '重启',
                                        message: '确定要重启容器吗？',
                                      );
                                    },
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  child: _item(item),
                                  onTap: () => Get.toNamed(
                                    "/dc/container/detail",
                                    arguments: {'model': item},
                                  ),
                                ),
                              ),
                            ),
                          ],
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
}
