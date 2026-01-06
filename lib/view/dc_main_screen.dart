import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'dart:async';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:docker_copilot_app/main.dart'; // 导入 ThemeController
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart'; // 导入容器详情底部弹窗
import 'package:docker_copilot_app/utils/dialog_utils.dart'; // 导入统一弹窗工具类
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DcMainScreen extends StatefulWidget {
  const DcMainScreen({super.key});

  @override
  State<DcMainScreen> createState() => _DcMainScreenState();
}

enum _InProgressViewType { containers, images, backups }

class _DcMainScreenState extends State<DcMainScreen> {
  final controller = Get.put(DcController());
  final themeController = Get.find<ThemeController>();

  final isLoginSuccess = false.obs;
  Timer? _refreshTimer;
  final _selectedViewType = _InProgressViewType.containers;

  // 添加文本控制器作为类成员
  final _hostController = TextEditingController();
  final _secretKeyController = TextEditingController();
  final secretKeyDisplay = false.obs;

  // App 版本信息
  String _appVersion = 'unknown';

  @override
  void initState() {
    super.initState();
    _hostController.text = controller.config.value?.host ?? '';
    _secretKeyController.text = controller.config.value?.securityKey ?? '';
    final isLoginSuccess = Get.arguments['isLoginSuccess'];
    _reloadAllData(isLoginSuccess);
    _loadAppVersion();
  }

  // 加载 App 版本信息
  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
        // 如果有 buildNumber，可以显示为 version+buildNumber
        if (packageInfo.buildNumber.isNotEmpty) {
          _appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
        }
      });
    } catch (e) {
      // 如果获取失败，保持默认值
      setState(() {
        _appVersion = 'unknown';
      });
    }
  }

  _reloadAllData(bool isLoginSuccess) {
    _loadAppVersion();
    this.isLoginSuccess.value = isLoginSuccess;
    setState(() {});
    if (isLoginSuccess) {
      controller.getContainers();
      controller.getImageList();
      controller.getBackupList();
    }
    _refreshTimer?.cancel();
    // 设置定时刷新数据（每30秒刷新一次）
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (controller.config.value != null) {
        // 使用 addPostFrameCallback 确保更新在构建帧之后进行
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            // 检查 widget 是否仍然挂载
            controller.getContainers();
            controller.getImageList();
            controller.getBackupList();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    // 清理定时器
    _refreshTimer?.cancel();
    super.dispose();
  }

  // 根据选择的视图类型获取标题
  String _getViewTitle() {
    switch (_selectedViewType) {
      case _InProgressViewType.containers:
        return '容器列表';
      case _InProgressViewType.images:
        return '镜像列表';
      case _InProgressViewType.backups:
        return '时间线备份';
    }
  }

  _gotoLogin() {
    // 移除了跳转到登录页面的逻辑
    // Get.toNamed("/dc/login");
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
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.9)
                : Colors.white.withOpacity(0.9),
            largeTitle: Text('Docker Copilot',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    color: theme.appBarTheme.foregroundColor)),
            trailing: Obx(() => _appBarActions()),
          ),
        ],
        body: Obx(
          () {
            return controller.config.value == null || !isLoginSuccess.value
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 顶部标题行
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 左上角图标
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.settings_outlined,
                                  size: 32,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              // 右侧文字信息
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '需要配置 DC 连接',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            theme.textTheme.titleLarge?.color,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '请先配置 DC 服务器连接信息',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color:
                                            theme.textTheme.bodyMedium?.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // 服务器地址输入框
                          Text(
                            '服务器地址',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: theme.textTheme.titleMedium?.color,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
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
                            child: TextField(
                              controller: _hostController,
                              style: TextStyle(
                                fontSize: 15,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                              autocorrect: false,
                              decoration: InputDecoration(
                                hintText: '例如: https://your-domain.com',
                                hintStyle: TextStyle(
                                  color: theme.hintColor,
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // 安全密钥输入框
                          Text(
                            '安全密钥',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: theme.textTheme.titleMedium?.color,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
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
                            child: TextField(
                              controller: _secretKeyController,
                              obscureText: secretKeyDisplay.value,
                              style: TextStyle(
                                fontSize: 15,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                              autocorrect: false,
                              decoration: InputDecoration(
                                hintText: '请输入安全密钥',
                                hintStyle: TextStyle(
                                  color: theme.hintColor,
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                suffix: InkWell(
                                  onTap: () {
                                    secretKeyDisplay.value =
                                        !secretKeyDisplay.value;
                                  },
                                  child: Icon(
                                      secretKeyDisplay.value
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      size: 20,
                                      color: theme.colorScheme.primary),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // 登录按钮
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () async {
                                // 登录逻辑
                                final host = _hostController.text.trim();
                                final secretKey =
                                    _secretKeyController.text.trim();

                                // 输入验证
                                if (host.isEmpty) {
                                  DialogUtils.showErrorSnackbar(
                                    '输入错误',
                                    '请输入服务器地址',
                                  );
                                  return;
                                }

                                if (secretKey.isEmpty) {
                                  DialogUtils.showErrorSnackbar(
                                    '输入错误',
                                    '请输入安全密钥',
                                  );
                                  return;
                                }

                                // 使用现有的auth函数进行登录
                                try {
                                  await controller.auth(host, secretKey);
                                  // 登录成功后刷新数据
                                  _reloadAllData(true);
                                } catch (e) {
                                  DialogUtils.showErrorSnackbar(
                                    '登录失败',
                                    e.toString(),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: theme.colorScheme.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '登录',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      _reloadAllData(true);
                    },
                    color: theme.colorScheme.primary,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(
                          left: 20.0, right: 20.0, top: 20.0, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 统计概览区域 - 1+3 布局
                          _buildStatsOverviewSection(theme, isDark),

                          const SizedBox(height: 24),

                          // 待更新容器或常用容器区域
                          _buildPendingUpdatesSection(theme, isDark),

                          const SizedBox(height: 24),

                          // 快速操作区域
                          _buildQuickActionsSection(theme, isDark),

                          const SizedBox(height: 24),

                          // 系统信息区域
                          _buildSystemInfoSection(theme),
                        ],
                      ),
                    ),
                  );
          },
        ),
      ),
    );
  }

  // 统计卡片构建方法
  Widget _buildStatCard({
    required String title,
    required IconData icon,
    required List<Widget> stats,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // 装饰性背景元素
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              // 卡片内容
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon,
                              color: theme.colorScheme.primary, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: theme.textTheme.titleLarge?.color,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: theme.iconTheme.color?.withOpacity(0.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: stats,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 单个统计项构建方法
  Widget _buildStat(String label, String value) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.textTheme.bodySmall?.color),
        ),
      ],
    );
  }

  // 构建容器列表视图
  Widget _buildContainerListView(DcController controller) {
    final theme = Theme.of(context);
    final runningContainers =
        controller.containers.where((c) => c.status == "running").toList();

    if (runningContainers.isEmpty) {
      return _buildEmptyState('暂无运行中的容器', Icons.inventory_2_outlined);
    }

    final displayCount =
        runningContainers.length > 3 ? 3 : runningContainers.length;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayCount,
            separatorBuilder: (context, index) => Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: theme.dividerColor.withOpacity(0.5)),
            itemBuilder: (context, index) {
              final container = runningContainers[index];
              return ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: index == 0 ? const Radius.circular(20) : Radius.zero,
                  //bottom: index == displayCount - 1 ? const Radius.circular(16) : Radius.zero, // Round bottom only for the last visible item
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  leading: ContainerLogoWidget(
                    containerName: container.name,
                    imageName: container.usingImage,
                    size: 48,
                    defaultIcon: Icons.inventory_2_outlined,
                  ),
                  title: Text(container.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: theme.textTheme.titleLarge?.color)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.update,
                              size: 16,
                              color: theme.iconTheme.color?.withOpacity(0.7)),
                          const SizedBox(width: 6),
                          Text('运行时长: ${container.runningTime}',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: theme.textTheme.bodySmall?.color)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.fingerprint,
                              size: 16,
                              color: theme.iconTheme.color?.withOpacity(0.7)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text('ID: ${container.id.substring(0, 12)}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: theme.textTheme.bodySmall?.color)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('使用中',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.green)),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.arrow_forward_ios,
                          size: 18,
                          color: theme.iconTheme.color?.withOpacity(0.5)),
                    ],
                  ),
                  onTap: () => showDetailBottomSheet(context, container),
                ),
              );
            },
          ),
          // 查看全部按钮
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withOpacity(0.5), width: 1))),
            child: Center(
              child: TextButton(
                onPressed: () => Get.toNamed('/dc/container'),
                child: Text(
                  '共 ${runningContainers.length} 个运行中的容器 >',
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // 构建空状态显示
  Widget _buildEmptyState(String message, IconData icon) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 50),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 50, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text(message,
                style: TextStyle(
                    fontSize: 16, color: theme.textTheme.bodyMedium?.color)),
          ],
        ),
      ),
    );
  }

  // 构建镜像列表视图
  Widget _buildImageListView(DcController controller) {
    final images = controller.imageList;

    if (images.isEmpty) {
      return _buildEmptyState('暂无镜像', Icons.layers_outlined);
    }

    final displayCount = images.length > 3 ? 3 : images.length;

    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayCount,
            separatorBuilder: (context, index) => Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: theme.dividerColor.withOpacity(0.5)),
            itemBuilder: (context, index) {
              final image = images[index];
              String imageName =
                  '${image.name}${image.tag != null && image.tag!.isNotEmpty ? ':${image.tag}' : ''}';
              String imageTag = 'latest';
              if (imageName.contains(':')) {
                imageTag = imageName.split(':')[1];
                imageName = imageName.split(':')[0];
              }

              return ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: index == 0 ? const Radius.circular(20) : Radius.zero,
                  //bottom: index == displayCount - 1 ? const Radius.circular(16) : Radius.zero,
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.layers_outlined,
                        color: theme.colorScheme.primary, size: 24),
                  ),
                  title: Text(imageName,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: theme.textTheme.titleLarge?.color)),
                  subtitle: Text('Tag: $imageTag | 大小: ${image.size}',
                      style: TextStyle(
                          fontSize: 13,
                          color: theme.textTheme.bodySmall?.color)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (image.inUsed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('使用中',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary)),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.disabledColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('未使用',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.disabledColor)),
                        ),
                      const SizedBox(width: 12),
                      Icon(Icons.arrow_forward_ios,
                          size: 18,
                          color: theme.iconTheme.color?.withOpacity(0.5)),
                    ],
                  ),
                  onTap: () => Get.toNamed('/dc/image'),
                ),
              );
            },
          ),
          // 查看全部按钮
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withOpacity(0.5), width: 1))),
            child: Center(
              child: TextButton(
                onPressed: () => Get.toNamed('/dc/image'),
                child: Text(
                  '共 ${images.length} 个镜像 >',
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // 构建备份列表视图 (时间线简化版)
  Widget _buildBackupListView(DcController controller) {
    // 创建备份列表的副本进行排序，避免在 build 方法中直接修改 RxList
    final originalBackups = controller.backupList;
    if (originalBackups.isEmpty) {
      return _buildEmptyState('暂无备份记录', Icons.backup_outlined);
    }

    // 创建副本并排序
    final backups = List<String>.from(originalBackups);
    backups.sort((a, b) {
      final dateA = _parseDateFromBackupName(a);
      final dateB = _parseDateFromBackupName(b);
      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateB.compareTo(dateA);
    });

    final displayCount = backups.length > 3 ? 3 : backups.length;

    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayCount,
            separatorBuilder: (context, index) => Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: theme.dividerColor.withOpacity(0.5)),
            itemBuilder: (context, index) {
              final backupName = backups[index];
              final backupDate = _parseDateFromBackupName(backupName);
              final dateString = backupDate != null
                  ? '${backupDate.year}-${backupDate.month.toString().padLeft(2, '0')}-${backupDate.day.toString().padLeft(2, '0')}'
                  : '日期未知';

              return ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: index == 0 ? const Radius.circular(20) : Radius.zero,
                  //bottom: index == displayCount - 1 ? const Radius.circular(16) : Radius.zero,
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade700.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.archive_outlined,
                        color: Colors.purple.shade700, size: 24),
                  ),
                  title: Text(backupName,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: theme.textTheme.titleLarge?.color),
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text('备份日期: $dateString',
                      style: TextStyle(
                          fontSize: 13,
                          color: theme.textTheme.bodySmall?.color)),
                  trailing: Icon(Icons.arrow_forward_ios,
                      size: 18, color: theme.iconTheme.color?.withOpacity(0.5)),
                  onTap: () => Get.toNamed('/dc/backup'),
                ),
              );
            },
          ),
          // 查看全部按钮
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withOpacity(0.5), width: 1))),
            child: Center(
              child: TextButton(
                onPressed: () => Get.toNamed('/dc/backup'),
                child: Text(
                  '共 ${backups.length} 个备份 >',
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // 此处使用第747行已定义的_buildEmptyState方法

  // 解析备份文件名中的日期 (需要与 dc_backup_screen.dart 中的逻辑保持一致或提取为公共方法)
  DateTime? _parseDateFromBackupName(String backupName) {
    // 尝试新格式 backup-YYYY-MM-DD.json
    final regex = RegExp(r'backup-(\d{4})-(\d{2})-(\d{2}).json$');
    final match = regex.firstMatch(backupName);

    if (match != null && match.groupCount == 3) {
      try {
        final year = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final day = int.parse(match.group(3)!);
        return DateTime(year, month, day);
      } catch (e) {
        print('Error parsing date from backup name: $backupName, Error: $e');
        return null;
      }
    } else {
      // 尝试旧格式 backup_YYYYMMDD_HHMMSS.zip
      final oldRegex = RegExp(r'_(\d{8})_(\d{6})\.zip$'); // Corrected regex
      final oldMatch = oldRegex.firstMatch(backupName);
      if (oldMatch != null && oldMatch.groupCount == 2) {
        try {
          final dateStr = oldMatch.group(1)!;
          final timeStr = oldMatch.group(2)!;
          final year = int.parse(dateStr.substring(0, 4));
          final month = int.parse(dateStr.substring(4, 6));
          final day = int.parse(dateStr.substring(6, 8));
          final hour = int.parse(timeStr.substring(0, 2));
          final minute = int.parse(timeStr.substring(2, 4));
          final second = int.parse(timeStr.substring(4, 6));
          return DateTime(year, month, day, hour, minute, second);
        } catch (e) {
          print(
              'Error parsing old date format from backup name: $backupName, Error: $e');
          return null;
        }
      }
    }
    //print('Could not parse date from backup name: $backupName'); // Optional: Reduce log noise
    return null;
  }

  // 根据当前视图类型刷新数据
  Future<void> _refreshData() async {
    EasyLoading.show(status: '加载中...'); // 显示加载提示
    try {
      switch (_selectedViewType) {
        case _InProgressViewType.containers:
          await controller.getContainers();
          break;
        case _InProgressViewType.images:
          await controller.getImageList();
          break;
        case _InProgressViewType.backups:
          await controller.getBackupList();
          break;
      }
    } finally {
      EasyLoading.dismiss(); // 隐藏加载提示
    }
  }

  _appBarActions() {
    final theme = Theme.of(context);
    if (isLoginSuccess.value == false) {
      return Container();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 配置信息按钮
        Container(
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextButton(
            onPressed: () async {
              final result = await Get.toNamed("/dc/config");
              if (result != null && result['isLoginSuccess'] == true) {
                _reloadAllData(true);
              }
            },
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.all(6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Icon(
              Icons.person_outline,
              size: 20,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  // MARK: - Stats Overview Section (1+3 布局)
  Widget _buildStatsOverviewSection(ThemeData theme, bool isDark) {
    final updateCount =
        controller.containers.where((container) => container.haveUpdate).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '概览',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 16),
        // 1+3 布局
        SizedBox(
          height: 250,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 左侧：容器大卡片
              Expanded(
                flex: 2,
                child: _buildHeroContainerCard(
                  theme: theme,
                  title: '容器',
                  value: '${controller.containers.length}',
                  subtitle: updateCount == 0 ? '全部最新' : '$updateCount 个待更新',
                  color: Colors.blue,
                  hasUpdate: updateCount > 0,
                  onTap: () => Get.toNamed('/dc/container'),
                ),
              ),
              const SizedBox(width: 12),
              // 右侧：3个小卡片
              Expanded(
                flex: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: _buildCompactHorizontalCard(
                        theme: theme,
                        title: '镜像',
                        value: '${controller.imageList.length}',
                        icon: Icons.layers_outlined,
                        color: Colors.purple,
                        onTap: () => Get.toNamed('/dc/image'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _buildCompactHorizontalCard(
                        theme: theme,
                        title: '任务',
                        value: '0', // TODO: 从更新进度获取
                        icon: Icons.update,
                        color: Colors.green,
                        badge: null,
                        onTap: () => Get.toNamed('/dc/update'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _buildCompactHorizontalCard(
                        theme: theme,
                        title: '备份',
                        value: '${controller.backupList.length}',
                        icon: Icons.backup_outlined,
                        color: Colors.orange,
                        onTap: () => Get.toNamed('/dc/backup'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // MARK: - Hero Container Card (大卡片)
  Widget _buildHeroContainerCard({
    required ThemeData theme,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required bool hasUpdate,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 250, // 固定高度，避免布局冲突
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.12),
              color.withOpacity(0.06),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withOpacity(0.3),
                        color.withOpacity(0.15),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: 24,
                    color: color,
                  ),
                ),
                const Spacer(),
                if (hasUpdate)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.titleMedium?.color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: hasUpdate
                    ? Colors.orange
                    : theme.textTheme.bodySmall?.color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // MARK: - Compact Horizontal Card (小卡片)
  Widget _buildCompactHorizontalCard({
    required ThemeData theme,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? theme.scaffoldBackgroundColor
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withOpacity(0.5),
            width: 0.6,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 17,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // MARK: - Pending Updates Section
  Widget _buildPendingUpdatesSection(ThemeData theme, bool isDark) {
    final updateContainers = controller.containers
        .where((container) => container.haveUpdate)
        .toList();
    final hasUpdates = updateContainers.isNotEmpty;
    final displayedContainers = hasUpdates
        ? updateContainers.take(3).toList()
        : controller.containers.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              hasUpdates ? '待更新容器' : '常用',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),
            TextButton(
              onPressed: () => Get.toNamed('/dc/container'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '查看全部',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? theme.cardColor
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.dividerColor.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              ...displayedContainers.map((container) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                  ),
                  child: _buildCompactContainerCard(
                    theme: theme,
                    container: container,
                    showUpdateBadge: hasUpdates,
                    onTap: () => showDetailBottomSheet(context, container),
                  ),
                );
              }),
              if (displayedContainers.length <
                  (hasUpdates
                      ? updateContainers.length
                      : controller.containers.length))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Text(
                        '还有 ${(hasUpdates ? updateContainers.length : controller.containers.length) - displayedContainers.length} 个容器',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right,
                        size: 12,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // MARK: - Compact Container Card
  Widget _buildCompactContainerCard({
    required ThemeData theme,
    required DcContainerListModel container,
    required bool showUpdateBadge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          ContainerLogoWidget(
            containerName: container.name,
            imageName: container.usingImage,
            size: 55,
            defaultIcon: Icons.dns_outlined,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  container.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  container.usingImage,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTheme.bodySmall?.color,
                    fontFamily: 'monospace',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (showUpdateBadge)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '更新',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // MARK: - Quick Actions Section
  Widget _buildQuickActionsSection(ThemeData theme, bool isDark) {
    final updateCount =
        controller.containers.where((container) => container.haveUpdate).length;
    final unusedImages =
        controller.imageList.where((image) => !image.inUsed).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '快速操作',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 12),
        Column(
          children: [
            _buildQuickActionRow(
              theme: theme,
              icon: Icons.inventory_2_outlined,
              title: '容器管理',
              description: '查看和管理所有容器',
              badge: updateCount == 0 ? null : '$updateCount',
              color: Colors.blue,
              onTap: () => Get.toNamed('/dc/container'),
            ),
            const SizedBox(height: 8),
            _buildQuickActionRow(
              theme: theme,
              icon: Icons.layers_outlined,
              title: '镜像管理',
              description: '浏览和清理镜像',
              badge: unusedImages == 0 ? null : '$unusedImages',
              color: Colors.purple,
              onTap: () => Get.toNamed('/dc/image'),
            ),
            const SizedBox(height: 8),
            _buildQuickActionRow(
              theme: theme,
              icon: Icons.update,
              title: '更新进度',
              description: '查看正在进行的更新任务',
              badge: null,
              color: Colors.green,
              onTap: () => Get.toNamed('/dc/update'),
            ),
            const SizedBox(height: 8),
            _buildQuickActionRow(
              theme: theme,
              icon: Icons.backup_outlined,
              title: '备份管理',
              description: '管理容器备份和恢复',
              badge: null,
              color: Colors.orange,
              onTap: () => Get.toNamed('/dc/backup'),
            ),
          ],
        ),
      ],
    );
  }

  // MARK: - Quick Action Row
  Widget _buildQuickActionRow({
    required ThemeData theme,
    required IconData icon,
    required String title,
    required String description,
    String? badge,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? theme.cardColor
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.dividerColor.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withOpacity(0.2),
                    color.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (badge != null)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: theme.iconTheme.color?.withOpacity(0.4),
            ),
          ],
        ),
      ),
    );
  }

  // MARK: - System Info Section
  Widget _buildSystemInfoSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '系统信息',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? theme.cardColor
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.dividerColor.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              _buildInfoRow(
                theme: theme,
                label: 'App 版本',
                value: _appVersion,
              ),
              Divider(
                height: 24,
                color: theme.dividerColor.withOpacity(0.1),
              ),
              _buildInfoRow(
                theme: theme,
                label: '服务器版本',
                value: controller.version.value?.version ?? 'unknown',
              ),
              Divider(
                height: 24,
                color: theme.dividerColor.withOpacity(0.1),
              ),
              _buildFeedbackRow(theme),
            ],
          ),
        ),
      ],
    );
  }

  // MARK: - Info Row
  Widget _buildInfoRow({
    required ThemeData theme,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: theme.textTheme.bodySmall?.color,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: 'monospace',
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }

  // MARK: - Feedback Row
  Widget _buildFeedbackRow(ThemeData theme) {
    return GestureDetector(
      onTap: () => _openFeedbackUrl(),
      child: Row(
        children: [
          Icon(
            Icons.feedback_outlined,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            '问题反馈',
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.primary,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.open_in_new,
            size: 14,
            color: theme.colorScheme.primary.withOpacity(0.6),
          ),
        ],
      ),
    );
  }

  // MARK: - Open Feedback URL
  Future<void> _openFeedbackUrl() async {
    final url = Uri.parse(
        'https://github.com/singleton-altman/docker_copilot_m/issues');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        DialogUtils.showErrorSnackbar(
          '无法打开链接',
          '请检查网络连接或稍后重试',
        );
      }
    }
  }
}
