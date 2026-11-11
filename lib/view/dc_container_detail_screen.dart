import 'package:docker_copilot_app/view/dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/view/dc_container_logs_screen.dart';
import 'package:docker_copilot_app/view/dc_update_records_screen.dart';
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';
import 'package:docker_copilot_app/view/widgets/container_stats_widget.dart';
import 'package:docker_copilot_app/service/docker_tag_service.dart';

// 静态方法用于显示底部弹出窗口
Future<void> showDetailBottomSheet(
    BuildContext context, DcContainerListModel container) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    enableDrag: true,
    builder: (context) => DcContainerDetailBottomSheet(container: container),
  );
}

// 将原来的页面改为底部弹出的模态窗口组件
class DcContainerDetailBottomSheet extends StatefulWidget {
  final DcContainerListModel container;

  const DcContainerDetailBottomSheet({super.key, required this.container});

  @override
  State<DcContainerDetailBottomSheet> createState() =>
      _DcContainerDetailBottomSheetState();
}

class _DcContainerDetailBottomSheetState
    extends State<DcContainerDetailBottomSheet> {
  final controller = Get.find<DcController>();
  final nameController = TextEditingController();
  final imageNameController = TextEditingController();
  final imageBaseController = TextEditingController();
  FocusNode nameFocusNode = FocusNode();

  bool switchStatus = true;
  final DockerTagService _tagService = DockerTagService();

  // Tag 相关状态
  List<String> _availableTags = [];
  String? _selectedTag;
  bool _isLoadingTags = false;
  String? _tagError;
  final tagController = TextEditingController();

  Future<void> _onStop() async {
    showDelDialog(context, () async {
      await controller.stopContainer(widget.container.id);
    }, title: '确认停止', message: '确定要停止该容器吗？', okText: '停止');
  }

  Future<void> _onStart() async {
    showDelDialog(context, () async {
      await controller.startContainer(widget.container.id);
    }, title: '确认启动', message: '确定要启动该容器吗？', okText: '启动');
  }

  Future<void> _onRestart() async {
    showDelDialog(context, () async {
      await controller.restartContainer(widget.container.id);
    }, title: '确认重启', message: '确定要重启该容器吗？', okText: '重启');
  }

  Future<void> _toggleWatch() async {
    await controller.toggleContainerWatch(
      widget.container.id,
      name: widget.container.name,
    );
    if (mounted) setState(() {});
  }

  Future<void> _toggleIgnore() async {
    await controller.toggleContainerIgnore(widget.container.id);
    if (mounted) setState(() {});
  }

  /// 构建头部区域（Logo + 容器信息）
  Widget _buildHeaderSection(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo 和容器名称行
          Row(
            children: [
              // Logo
              ContainerLogoWidget(
                containerName: widget.container.name,
                imageName: widget.container.usingImage,
                size: 64,
                defaultIcon: Icons.dns_outlined,
              ),
              const SizedBox(width: 16),
              // 容器名称和更新按钮
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.container.name,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? Colors.white
                            : theme.textTheme.titleLarge?.color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // 镜像信息
                    Row(
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 14,
                          color: theme.textTheme.bodyMedium?.color
                              ?.withOpacity(0.6),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.container.usingImage,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.textTheme.bodyMedium?.color
                                  ?.withOpacity(0.7),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // 操作菜单按钮（下拉菜单）
              _buildActionMenuButton(theme, isDark),
            ],
          ),
          // 容器状态信息
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStatusChip(
                theme,
                '状态',
                widget.container.status,
                widget.container.status == 'running'
                    ? Colors.green
                    : theme.colorScheme.error,
              ),
              const SizedBox(width: 8),
              if (widget.container.haveUpdate)
                _buildStatusChip(
                  theme,
                  '更新',
                  '可用',
                  Colors.orange,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建分区分隔线
  Widget _buildSectionDivider(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 1,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    theme.dividerColor.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.circle,
            size: 4,
            color: theme.colorScheme.primary.withOpacity(0.5),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 1,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    theme.dividerColor.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建统一样式的输入框
  Widget _buildStyledTextField({
    required TextEditingController controller,
    required String placeholder,
    FocusNode? focusNode,
    required ThemeData theme,
    required bool isDark,
    IconData? prefixIcon,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? theme.cardColor.withOpacity(0.6) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? theme.dividerColor.withOpacity(0.3)
              : Colors.grey.shade300,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        focusNode: focusNode,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        placeholderStyle: TextStyle(
          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
          fontSize: 15,
        ),
        decoration: const BoxDecoration(),
        prefix: prefixIcon != null
            ? Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Icon(
                  prefixIcon,
                  size: 20,
                  color: Colors.grey,
                ),
              )
            : null,
        onChanged: onChanged,
      ),
    );
  }

  /// 构建状态标签
  Widget _buildStatusChip(
    ThemeData theme,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建重命名部分
  Widget _buildRenameSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.edit_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '容器名称',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyMedium?.color,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 输入框和按钮使用垂直布局，更清晰
        _buildStyledTextField(
          controller: nameController,
          placeholder: '容器新名称',
          focusNode: nameFocusNode,
          theme: theme,
          isDark: isDark,
          prefixIcon: Icons.label_outline,
        ),
        const SizedBox(height: 12),
        // 重命名按钮单独一行，更突出
        SizedBox(
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withOpacity(0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 14),
                minSize: 0,
                onPressed: _doRename,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '重命名容器',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建镜像更新部分
  Widget _buildImageUpdateSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.container.usingImageIsIdResolved) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              '当前容器只记录了镜像 ID，无法直接按 name:tag 更新。'
              '请填写完整镜像地址与标签后再提交。',
              style: TextStyle(fontSize: 12, color: Colors.orange),
            ),
          ),
          const SizedBox(height: 16),
        ],
        // 镜像名称输入
        Row(
          children: [
            Icon(
              Icons.image_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              '镜像名称',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildStyledTextField(
          controller: imageBaseController,
          placeholder: '镜像名称 (例如: nginx 或 username/imagename)',
          theme: theme,
          isDark: isDark,
          prefixIcon: Icons.image_outlined,
          onChanged: (value) {
            // 当镜像名称改变时，重新加载 tags
            if (value.trim().isNotEmpty) {
              _loadTags();
            }
            _updateFullImageName();
          },
        ),
        const SizedBox(height: 16),
        // Tag 选择器
        Row(
          children: [
            Icon(
              Icons.local_offer_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              '标签 (Tag)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildTagSelector(theme, isDark),
        const SizedBox(height: 16),

        // 更新后删除旧容器
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:
                isDark ? theme.cardColor.withOpacity(0.5) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.dividerColor.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '更新后删除旧容器',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '更新完成后自动删除旧容器实例',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodyMedium?.color
                                  ?.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              CupertinoSwitch(
                value: switchStatus,
                activeColor: theme.colorScheme.primary,
                onChanged: (v) {
                  setState(() {
                    switchStatus = v;
                  });
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建容器控制部分
  Widget _buildUpdateContainerSection(ThemeData theme) {
    return // 重命名按钮单独一行，更突出
        SizedBox(
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withOpacity(0.8),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 14),
            minSize: 0,
            onPressed: _doUpdate,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: Colors.white,
                ),
                SizedBox(width: 8),
                Text(
                  '更新容器',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建右上角操作菜单按钮
  Widget _buildActionMenuButton(ThemeData theme, bool isDark) {
    final isRunning = widget.container.status == 'running';

    return PopupMenuButton<String>(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: isDark ? theme.cardColor : Colors.white,
      elevation: 8,
      offset: const Offset(0, 8),
      icon: Icon(Icons.more_horiz_outlined,
          size: 18, color: theme.colorScheme.primary),
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'logs',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.notes_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '查看日志',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '查看容器标准输出',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'records',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.history,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '更新记录',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '查看服务端更新阶段与结果',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'watch',
          child: Row(
            children: [
              Icon(
                controller.isContainerWatched(
                  widget.container.id,
                  name: widget.container.name,
                )
                    ? Icons.star
                    : Icons.star_border,
                size: 20,
                color: Colors.amber,
              ),
              const SizedBox(width: 12),
              Text(
                controller.isContainerWatched(
                  widget.container.id,
                  name: widget.container.name,
                )
                    ? '取消关注'
                    : '关注容器',
                style: TextStyle(
                  fontSize: 15,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ignore',
          child: Row(
            children: [
              Icon(
                controller.isContainerUpdateIgnored(widget.container.id)
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                size: 20,
                color: theme.textTheme.bodyMedium?.color,
              ),
              const SizedBox(width: 12),
              Text(
                controller.isContainerUpdateIgnored(widget.container.id)
                    ? '恢复更新提示'
                    : '忽略更新',
                style: TextStyle(
                  fontSize: 15,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
        ),
        if (isRunning) ...[
          PopupMenuItem<String>(
            value: 'stop',
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.stop_circle_outlined,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '停止容器',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '停止正在运行的容器',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodyMedium?.color
                              ?.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'restart',
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.restart_alt,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '重启容器',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '重启容器以应用更改',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodyMedium?.color
                              ?.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          PopupMenuItem<String>(
            value: 'start',
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.play_circle_outline,
                    size: 18,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '启动容器',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '启动已停止的容器',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodyMedium?.color
                              ?.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      onSelected: (value) {
        switch (value) {
          case 'stop':
            _onStop();
            break;
          case 'start':
            _onStart();
            break;
          case 'restart':
            _onRestart();
            break;
          case 'logs':
            Get.to(
              () => DcContainerLogsScreen(
                containerId: widget.container.id,
                containerName: widget.container.name,
              ),
            );
            break;
          case 'records':
            Get.to(() => const DcUpdateRecordsScreen());
            break;
          case 'watch':
            _toggleWatch();
            break;
          case 'ignore':
            _toggleIgnore();
            break;
        }
      },
    );
  }

  /// 构建 Tag 选择器
  Widget _buildTagSelector(ThemeData theme, bool isDark) {
    // 使用输入框 + 可选的下拉按钮
    return Row(
      children: [
        Expanded(
          child: Stack(
            children: [
              _buildStyledTextField(
                controller: tagController,
                placeholder: '输入标签 (例如: latest)',
                theme: theme,
                isDark: isDark,
                prefixIcon: Icons.label_outline,
                onChanged: (value) {
                  _selectedTag = value.trim().isEmpty ? null : value.trim();
                  _updateFullImageName();
                },
              ),
              // 显示加载状态
              if (_isLoadingTags)
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              // 显示错误状态
              if (_tagError != null && !_isLoadingTags)
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Icon(
                      Icons.error_outline,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        // 如果加载到了 tag 列表，显示选择按钮
        if (_availableTags.isNotEmpty && !_isLoadingTags) ...[
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _showTagPicker(theme, isDark),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 显示 Tag 选择器
  void _showTagPicker(ThemeData theme, bool isDark) {
    // 用于搜索的临时状态
    String searchQuery = '';
    List<String> filteredTags = _availableTags;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          // 过滤标签
          if (searchQuery.isNotEmpty) {
            filteredTags = _availableTags
                .where((tag) =>
                    tag.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();
          } else {
            filteredTags = _availableTags;
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollController) => Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // 拖拽把手
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.3)
                          : Colors.black.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  // 标题栏
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '选择标签',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minSize: 0,
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            '完成',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 搜索框
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? theme.cardColor.withOpacity(0.6)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: CupertinoTextField(
                        placeholder: '搜索标签...',
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 16),
                        prefix: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Icon(
                            Icons.search,
                            size: 20,
                            color: theme.textTheme.bodyMedium?.color
                                ?.withOpacity(0.5),
                          ),
                        ),
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontSize: 15,
                        ),
                        placeholderStyle: TextStyle(
                          color: theme.textTheme.bodyMedium?.color
                              ?.withOpacity(0.5),
                          fontSize: 15,
                        ),
                        decoration: const BoxDecoration(),
                        onChanged: (value) {
                          setModalState(() {
                            searchQuery = value;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Tag 数量提示
                  if (filteredTags.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        '未找到匹配的标签',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Text(
                            '共 ${filteredTags.length} 个标签',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodyMedium?.color
                                  ?.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  // Tag Chip 列表
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: filteredTags.map((tag) {
                          final isSelected = tag == _selectedTag;
                          return _buildTagChip(
                            tag: tag,
                            isSelected: isSelected,
                            theme: theme,
                            isDark: isDark,
                            onTap: () {
                              setState(() {
                                _selectedTag = tag;
                                tagController.text = tag; // 更新输入框
                                _updateFullImageName();
                              });
                              Navigator.pop(context);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  // 底部安全区域
                  SizedBox(height: MediaQuery.of(context).padding.bottom),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 构建 Tag Chip
  Widget _buildTagChip({
    required String tag,
    required bool isSelected,
    required ThemeData theme,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    // 判断是否为常用标签
    final commonTags = ['latest', 'stable', 'alpine', 'slim'];
    final isCommon = commonTags.contains(tag.toLowerCase());

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary
              : isDark
                  ? theme.cardColor.withOpacity(0.8)
                  : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : isCommon
                    ? theme.colorScheme.primary.withOpacity(0.3)
                    : theme.dividerColor.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCommon && !isSelected)
              Icon(
                Icons.star,
                size: 14,
                color: theme.colorScheme.primary.withOpacity(0.7),
              ),
            if (isCommon && !isSelected) const SizedBox(width: 6),
            Text(
              tag,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : theme.textTheme.bodyLarge?.color,
              ),
            ),
            if (isSelected) const SizedBox(width: 6),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                size: 16,
                color: Colors.white,
              ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    nameController.text = widget.container.name;
    imageNameController.text = widget.container.usingImage;

    // 解析镜像名称，分离 image 和 tag
    _parseImageName(widget.container.usingImage);

    // 加载 tags
    _loadTags();
  }

  @override
  void dispose() {
    tagController.dispose();
    nameController.dispose();
    imageNameController.dispose();
    imageBaseController.dispose();
    nameFocusNode.dispose();
    super.dispose();
  }

  /// 解析镜像名称，分离出基础镜像名和 tag
  void _parseImageName(String fullImageName) {
    if (widget.container.usingImageIsIdResolved) {
      imageBaseController.clear();
      _selectedTag = 'latest';
      tagController.text = 'latest';
      imageNameController.clear();
      return;
    }
    // 保留完整的镜像名称（包括仓库地址），只分离 tag
    // 例如：xxx.xyz/dc/imageName:tag -> base: xxx.xyz/dc/imageName, tag: tag
    if (fullImageName.contains(':')) {
      final parts = fullImageName.split(':');
      // 保留完整的镜像名称（包括仓库地址），只移除 tag
      imageBaseController.text = parts[0];
      _selectedTag = parts[1];
      tagController.text = parts[1]; // 设置输入框的值
    } else {
      // 没有 tag，保留完整的镜像名称
      imageBaseController.text = fullImageName;
      _selectedTag = 'latest';
      tagController.text = 'latest'; // 设置输入框的值
    }

    // 更新完整的镜像名称
    _updateFullImageName();
  }

  /// 更新完整的镜像名称
  void _updateFullImageName() {
    final base = imageBaseController.text.trim();
    final tag = tagController.text.trim().isEmpty
        ? (_selectedTag ?? 'latest')
        : tagController.text.trim();
    _selectedTag = tag.isEmpty ? null : tag;
    imageNameController.text = '$base:$tag';
  }

  /// 加载 tags
  Future<void> _loadTags() async {
    final baseImage = imageBaseController.text.trim();
    if (baseImage.isEmpty) return;

    setState(() {
      _isLoadingTags = true;
      _tagError = null;
    });

    try {
      // 从完整的镜像名称中提取用于查询的部分
      // 例如：xxx.xyz/dc/imageName -> dc/imageName (移除仓库地址)
      // 例如：docker.io/library/nginx -> library/nginx (保留 Docker Hub 格式)
      String queryImageName = baseImage;

      // 如果包含仓库地址（包含点或包含 docker.io），提取镜像名称部分
      if (baseImage.contains('/')) {
        final parts = baseImage.split('/');
        // 如果第一部分包含点（如 xxx.xyz）或者是 docker.io，说明是仓库地址
        if (parts.length > 2 &&
            (parts[0].contains('.') || parts[0] == 'docker.io')) {
          // 移除仓库地址，保留镜像名称部分
          queryImageName = parts.sublist(1).join('/');
        }
      }

      final tags = await _tagService.fetchDockerHubTags(queryImageName);
      setState(() {
        _availableTags = tags.map((t) => t.name).toList();
        // 如果当前 tag 不在列表中，添加到列表开头
        if (_selectedTag != null && !_availableTags.contains(_selectedTag)) {
          _availableTags.insert(0, _selectedTag!);
        }
        _isLoadingTags = false;
      });
    } catch (e) {
      setState(() {
        _tagError = e.toString();
        _isLoadingTags = false;
        // 如果获取失败，至少保留当前 tag
        if (_selectedTag != null && !_availableTags.contains(_selectedTag)) {
          _availableTags = [_selectedTag!];
        }
      });
    }
  }

  _doRename() async {
    if (nameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    await controller.renameContainer(widget.container.id, nameController.text);
    DialogUtils.showSuccessSnackbar('成功', '重命名成功');
    setState(() {
      // 更新本地容器名称
    });
  }

  Future<void> _showSuccessDialog(String message) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return CupertinoAlertDialog(
          title: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Icon(
              Icons.check_circle_outline,
              size: 40,
              color: theme.colorScheme.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '3',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: Navigator.of(context).pop,
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
  }

  _doUpdate() async {
    if (imageNameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '镜像名称不能为空');
      return;
    }
    if (nameController.text.isEmpty) {
      DialogUtils.showErrorSnackbar('错误', '名称不能为空');
      return;
    }
    FocusScope.of(context).requestFocus(FocusNode());

    // 使用统一的确认对话框
    final confirmed = await DialogUtils.showCupertinoConfirmDialog(
      context: context,
      title: '确认更新',
      content: '是否确定更新镜像？',
      confirmText: '确定',
      cancelText: '取消',
    );

    if (confirmed == true) {
      try {
        await controller.updateContainer(
          widget.container.id,
          switchStatus,
          nameController.text,
          imageNameController.text,
        );
        // 使用统一的成功提示
        DialogUtils.showSuccessSnackbar(
          '成功',
          '${nameController.text}镜像更新任务创建成功',
        );
        if (!mounted) return;
        Navigator.pop(context); // 关闭底部弹出窗口
      } catch (e) {
        DialogUtils.showErrorSnackbar('错误', '更新失败: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.75, // 初始高度为屏幕的 75%
      minChildSize: 0.5, // 最小高度为屏幕的 50%
      maxChildSize: 0.95, // 最大高度为屏幕的 95%
      builder: (context, scrollController) {
        // 获取键盘高度
        final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

        return Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              children: [
                // 拖拽把手
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.3)
                        : Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                // 头部区域（Logo + 容器信息）
                _buildHeaderSection(theme, isDark),
                // 可滚动内容区域
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: EdgeInsets.only(
                      left: 8,
                      right: 8,
                      bottom: keyboardHeight > 0 ? keyboardHeight + 20 : 20,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(20.0),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16.0),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ContainerStatsWidget(
                            containerId: widget.container.id,
                            enabled: widget.container.status
                                .toLowerCase()
                                .contains('running'),
                          ),
                          const SizedBox(height: 16),
                          // 重命名部分
                          _buildRenameSection(theme, isDark),
                          const SizedBox(height: 32),
                          _buildSectionDivider(theme),
                          const SizedBox(height: 32),
                          // 镜像更新部分
                          _buildImageUpdateSection(theme, isDark),
                          const SizedBox(height: 16),
                          // 容器控制部分
                          _buildUpdateContainerSection(theme),
                        ],
                      ),
                    ),
                  ),
                ),
                // 底部安全区域
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
          ),
        );
      },
    );
  }
}
