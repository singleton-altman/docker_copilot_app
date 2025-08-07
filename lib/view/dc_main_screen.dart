import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'dart:ui';
import 'dart:async';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:docker_copilot_app/main.dart'; // 导入 ThemeController
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart'; // 导入容器详情底部弹窗

class DcMainScreen extends StatefulWidget {
  const DcMainScreen({super.key});

  @override
  State<DcMainScreen> createState() => _DcMainScreenState();
}

enum _InProgressViewType { containers, images, backups }

class _DcMainScreenState extends State<DcMainScreen> {
  final controller = Get.put(DcController());
  Timer? _refreshTimer;
  _InProgressViewType _selectedViewType =
      _InProgressViewType.containers; // 默认显示容器
      
  // 添加文本控制器作为类成员
  final _hostController = TextEditingController();
  final _secretKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller.start().then((_) {
      // 获取容器列表数据
      controller.getContainers();
      // 获取镜像列表数据
      controller.getImageList();
      // 获取备份列表数据
      controller.getBackupList();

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
    final themeController = Get.find<ThemeController>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, scroll) => [
          CupertinoSliverNavigationBar(
            backgroundColor: isDark
                ? theme.appBarTheme.backgroundColor?.withOpacity(0.9)
                : Colors.white.withOpacity(0.9),
            largeTitle: GestureDetector(
              onTap: () {
                // 只有在登录成功的情况下才能跳转到登录页面
                if (controller.config.value != null) {
                  _gotoLogin();
                }
              },
              child: Text('Docker Copilot',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                      color: theme.appBarTheme.foregroundColor)),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 主题切换按钮
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TextButton(
                    onPressed: () {
                      // 直接循环切换主题模式：系统 -> 亮色 -> 深色 -> 系统
                      ThemeMode nextMode;
                      if (themeController.themeMode.value == ThemeMode.system) {
                        nextMode = ThemeMode.light;
                      } else if (themeController.themeMode.value ==
                          ThemeMode.light) {
                        nextMode = ThemeMode.dark;
                      } else {
                        nextMode = ThemeMode.system;
                      }
                      themeController.changeThemeMode(nextMode);

                      // 显示切换提示
                      String modeName = '';
                      if (nextMode == ThemeMode.system) {
                        modeName = '跟随系统';
                      } else if (nextMode == ThemeMode.light) {
                        modeName = '亮色模式';
                      } else {
                        modeName = '深色模式';
                      }

                      Get.snackbar(
                        '已切换主题',
                        '当前主题：$modeName',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor:
                            theme.colorScheme.secondary.withOpacity(0.8),
                        colorText: theme.colorScheme.onSecondary,
                        margin: const EdgeInsets.all(16),
                        duration: const Duration(seconds: 1),
                      );
                    },
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Obx(() => Icon(
                          // 根据当前主题模式显示对应图标
                          themeController.themeMode.value == ThemeMode.system
                              ? Icons.brightness_auto
                              : themeController.themeMode.value ==
                                      ThemeMode.light
                                  ? Icons.brightness_7
                                  : Icons.brightness_4,
                          size: 20,
                          color: theme.colorScheme.secondary,
                        )),
                  ),
                ),
                // 配置信息按钮
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TextButton(
                    onPressed: () => Get.toNamed("/dc/config"),
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Icon(
                      Icons.settings_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                // 退出登录按钮
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TextButton(
                    onPressed: () {
                      // 显示退出登录确认对话框
                      Get.dialog(
                        AlertDialog(
                          title: const Text('确认退出登录'),
                          content: const Text('确定要退出当前登录吗？'),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(),
                              child: Text('取消',
                                  style: TextStyle(
                                      color: theme.colorScheme.primary)),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                // 清除登录信息
                                controller.config.value = null;
                                controller.deleteDcConfig();
                                Get.back();
                                Get.snackbar(
                                  '已退出登录',
                                  '您已成功退出登录',
                                  snackPosition: SnackPosition.BOTTOM,
                                  backgroundColor:
                                      theme.colorScheme.error.withOpacity(0.8),
                                  colorText: theme.colorScheme.onError,
                                  margin: const EdgeInsets.all(16),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.error,
                                foregroundColor: theme.colorScheme.onError,
                              ),
                              child: const Text('确认退出'),
                            ),
                          ],
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Icon(
                      Icons.logout_outlined,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
        body: Obx(
          () {
            return controller.config.value == null
                ? Center(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.85,
                      padding: const EdgeInsets.all(24),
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
                                  color: theme.colorScheme.primary.withOpacity(0.1),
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
                                        color: theme.textTheme.titleLarge?.color,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '请先配置 DC 服务器连接信息',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: theme.textTheme.bodyMedium?.color,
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
                              obscureText: true,
                              style: TextStyle(
                                fontSize: 15,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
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
                                final secretKey = _secretKeyController.text.trim();
                                
                                // 输入验证
                                if (host.isEmpty) {
                                  Get.snackbar(
                                    '输入错误',
                                    '请输入服务器地址',
                                    backgroundColor: theme.colorScheme.error.withOpacity(0.9),
                                    colorText: theme.colorScheme.onError,
                                  );
                                  return;
                                }
                                
                                if (secretKey.isEmpty) {
                                  Get.snackbar(
                                    '输入错误',
                                    '请输入安全密钥',
                                    backgroundColor: theme.colorScheme.error.withOpacity(0.9),
                                    colorText: theme.colorScheme.onError,
                                  );
                                  return;
                                }
                                
                                // 使用现有的auth函数进行登录
                                try {
                                  await controller.auth(host, secretKey);
                                  // 登录成功后刷新数据
                                  await controller.getVersion();
                                  await controller.getContainers();
                                  await controller.getImageList();
                                  await controller.getBackupList();
                                } catch (e) {
                                  Get.snackbar(
                                    '登录失败',
                                    e.toString(),
                                    backgroundColor: theme.colorScheme.error.withOpacity(0.9),
                                    colorText: theme.colorScheme.onError,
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
                          const SizedBox(height: 12),
                          // 前往配置按钮
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () => Get.toNamed("/dc/config"),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                '前往配置',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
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
                      await controller.getVersion();
                      await controller.getContainers();
                      await controller.getImageList();
                      await controller.getBackupList();
                    },
                    color: theme.colorScheme.primary,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(
                          left: 20.0, right: 20.0, top: 20.0, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 容器、镜像和备份卡片行
                          Column(
                            children: [
                              // 第一行：容器和镜像卡片
                              Row(
                                children: [
                                  // 容器卡片
                                  Expanded(
                                    child: _buildStatCard(
                                      title: '容器',
                                      icon: Icons.inventory_2_outlined,
                                      stats: [
                                        _buildStat('运行中',
                                            '${controller.containers.where((container) => container.status == "running").length}'),
                                        // 修改"异常"为"已停止"，统计状态不是 running 的容器
                                        _buildStat('已停止',
                                            '${controller.containers.where((container) => container.status != "running").length}'),
                                        // 修改"未使用"为"待更新
                                        _buildStat('待更新',
                                            '${controller.containers.where((container) => container.haveUpdate).length}'),
                                      ],
                                      onTap: () => Get.toNamed('/dc/container'),
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  // 镜像卡片
                                  Expanded(
                                    child: _buildStatCard(
                                      title: '镜像',
                                      icon: Icons.layers_outlined,
                                      stats: [
                                        _buildStat('运行中',
                                            '${controller.imageList.where((image) => image.inUsed).length}'),
                                        // 移除异常计数
                                        _buildStat('未使用',
                                            '${controller.imageList.where((image) => !image.inUsed).length}'),
                                      ],
                                      onTap: () => Get.toNamed('/dc/image'),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // 第二行：备份卡片
                              _buildStatCard(
                                title: '备份',
                                icon: Icons.backup_outlined,
                                stats: [
                                  _buildStat(
                                      '总数', '${controller.backupList.length}'),
                                  _buildStat(
                                      '最近',
                                      controller.backupList.isNotEmpty
                                          ? '有'
                                          : '无'),
                                  // 竖向排列显示 json 和 yaml 数量
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Json：',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: theme
                                                  .textTheme.bodySmall?.color,
                                            ),
                                          ),
                                          Text(
                                            '${controller.backupList.where((item) => item.toLowerCase().endsWith('.json')).length}',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: theme
                                                  .textTheme.bodySmall?.color,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Yaml：',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: theme
                                                  .textTheme.bodySmall?.color,
                                            ),
                                          ),
                                          Text(
                                            '${controller.backupList.where((item) => item.toLowerCase().endsWith('.yaml') || item.toLowerCase().endsWith('.yml')).length}',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: theme
                                                  .textTheme.bodySmall?.color,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                                onTap: () => Get.toNamed('/dc/backup'),
                              ),
                            ],
                          ),

                          const SizedBox(height: 32),

                          // 进行中标题、切换按钮和刷新按钮
                          Padding(
                            padding: const EdgeInsets.only(
                                left: 0,
                                right: 0,
                                top: 0,
                                bottom: 12), // Adjusted padding
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // 标题栏 (保持原有样式)
                                Container(
                                  margin: EdgeInsets.zero,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 5,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary,
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        _getViewTitle(), // 使用动态标题
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color:
                                              theme.textTheme.titleLarge?.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                //const Spacer(), // Removed Spacer to keep buttons together
                                Row(
                                  children: [
                                    // 使用 CupertinoSlidingSegmentedControl 替代
                                    CupertinoSlidingSegmentedControl<
                                        _InProgressViewType>(
                                      children: {
                                        _InProgressViewType.containers: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4), // 调整内边距，使其更小
                                          child: Icon(
                                              Icons.inventory_2_outlined,
                                              size: 18, // 减小图标大小
                                              color: _selectedViewType ==
                                                      _InProgressViewType
                                                          .containers
                                                  ? theme.colorScheme.onPrimary
                                                  : theme.iconTheme.color),
                                        ),
                                        _InProgressViewType.images: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4), // 调整内边距
                                          child: Icon(Icons.layers_outlined,
                                              size: 18, // 减小图标大小
                                              color: _selectedViewType ==
                                                      _InProgressViewType.images
                                                  ? theme.colorScheme.onPrimary
                                                  : theme.iconTheme.color),
                                        ),
                                        _InProgressViewType.backups: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4), // 调整内边距
                                          child: Icon(Icons.timeline,
                                              size: 18, // 减小图标大小
                                              color: _selectedViewType ==
                                                      _InProgressViewType
                                                          .backups
                                                  ? theme.colorScheme.onPrimary
                                                  : theme.iconTheme.color),
                                        ),
                                      },
                                      groupValue: _selectedViewType,
                                      onValueChanged: (newValue) {
                                        if (newValue == null)
                                          return; // 处理 null 情况
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                          if (mounted) {
                                            setState(() {
                                              _selectedViewType = newValue;
                                              _refreshData();
                                            });
                                          }
                                        });
                                      },
                                      backgroundColor: isDark
                                          ? theme.cardColor
                                          : Colors.grey.shade200, // 调整背景色
                                      thumbColor:
                                          theme.colorScheme.primary, // 滑块颜色
                                      padding:
                                          const EdgeInsets.all(4), // 减小整体内边距
                                    ),
                                    const SizedBox(width: 12),
                                    // 调整刷新按钮样式
                                    Container(
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withOpacity(0.15),
                                        borderRadius:
                                            BorderRadius.circular(12), // 统一圆角
                                      ),
                                      child: CupertinoButton(
                                        // 使用 CupertinoButton
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6), // 调整内边距
                                        minSize: 0,
                                        onPressed: _refreshData,
                                        child: Icon(
                                          Icons.refresh,
                                          size: 22,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                          // 根据选择的视图类型显示不同的列表
                          Obx(() {
                            switch (_selectedViewType) {
                              case _InProgressViewType.containers:
                                return _buildContainerListView(controller);
                              case _InProgressViewType.images:
                                return _buildImageListView(controller);
                              case _InProgressViewType.backups:
                                return _buildBackupListView(controller);
                            }
                          }),
                          // 版本信息
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                'Docker Copilot ${controller.version.value?.version ?? ''}',
                                style: TextStyle(
                                    color: theme.textTheme.bodySmall?.color,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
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
    final isDark = theme.brightness == Brightness.dark;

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
    final isDark = theme.brightness == Brightness.dark;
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
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.inventory_2_outlined,
                        color: theme.colorScheme.primary, size: 24),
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
                        child: Text('使用中',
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
                  onTap: () {
                    // 直接显示底部弹出窗口，而不是导航到新页面
                    DcContainerDetailBottomSheet.show(context, container);
                  },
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
}
