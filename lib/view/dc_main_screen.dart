import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'dart:async';
import 'package:docker_copilot_app/controller/theme_controller.dart';
import 'package:docker_copilot_app/view/dc_container_detail_screen.dart'; // 导入容器详情底部弹窗
import 'package:docker_copilot_app/view/dc_servers_screen.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart'; // 导入统一弹窗工具类
import 'package:docker_copilot_app/utils/freshness_format.dart';
import 'package:docker_copilot_app/utils/privacy_consent.dart';
import 'package:docker_copilot_app/view/widgets/container_logo_widget.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_update_model.dart';
import 'package:url_launcher/url_launcher.dart';

const _appVersion = '2.10.0+10002';

class DcMainScreen extends StatefulWidget {
  const DcMainScreen({super.key});

  @override
  State<DcMainScreen> createState() => _DcMainScreenState();
}

class _DcMainScreenState extends State<DcMainScreen> {
  final controller = Get.put(DcController());
  final themeController = Get.find<ThemeController>();

  final isLoginSuccess = false.obs;
  Timer? _refreshTimer;

  // 添加文本控制器作为类成员
  final _hostController = TextEditingController();
  final _secretKeyController = TextEditingController();
  final secretKeyDisplay = false.obs;

  @override
  void initState() {
    super.initState();
    _hostController.text = controller.config.value?.host ?? '';
    _secretKeyController.text = controller.config.value?.securityKey ?? '';
    final isLoginSuccess = Get.arguments['isLoginSuccess'];
    unawaited(_reloadAllData(isLoginSuccess));
  }

  Future<void> _reloadAllData(bool isLoginSuccess) async {
    this.isLoginSuccess.value = isLoginSuccess;
    setState(() {});
    if (isLoginSuccess) {
      await controller.refreshData();
    }
    _refreshTimer?.cancel();
    // 设置定时刷新数据（每30秒刷新一次）
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (controller.config.value != null) {
        // 使用 addPostFrameCallback 确保更新在构建帧之后进行
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            controller.refreshData();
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
                          if (controller.servers.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () =>
                                    Get.to(() => const DcServersScreen()),
                                icon: const Icon(Icons.dns_outlined, size: 18),
                                label: Text(
                                  '选择已保存服务器（${controller.servers.length}）',
                                ),
                              ),
                            ),
                          ],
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
                                  if (!await ensurePrivacyConsent(context)) {
                                    if (mounted) {
                                      DialogUtils.showWarningSnackbar(
                                        '未同意隐私政策',
                                        '无法连接服务器',
                                      );
                                    }
                                    return;
                                  }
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
                      await _reloadAllData(true);
                    },
                    color: theme.colorScheme.primary,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(
                          left: 20.0, right: 20.0, top: 20.0, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFreshnessBanner(theme),
                          if (controller.lastSuccessfulAt.value != null ||
                              controller.lastErrorMessage.value.isNotEmpty)
                            const SizedBox(height: 16),
                          // 统计概览区域 - 1+3 布局
                          _buildStatsOverviewSection(theme, isDark),

                          const SizedBox(height: 24),

                          _buildWatchedContainersSection(theme),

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

  // 单个统计项构建方法

  // 构建容器列表视图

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

  Widget _buildFreshnessBanner(ThemeData theme) {
    final last = controller.lastSuccessfulAt.value;
    final error = controller.lastErrorMessage.value;
    if (last == null && error.isEmpty) return const SizedBox.shrink();

    final hasError = error.isNotEmpty;
    final color = hasError ? Colors.orange : theme.colorScheme.primary;
    final text = hasError
        ? last == null
            ? '刷新失败：$error'
            : '刷新失败：$error。当前显示 ${formatFreshnessTime(last)} 的数据'
        : '数据更新于 ${formatFreshnessTime(last)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            hasError ? Icons.cloud_off_outlined : Icons.schedule,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11, color: color),
            ),
          ),
          if (hasError)
            TextButton(
              onPressed: () {
                _reloadAllData(true);
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 28),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('重试', style: TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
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
    final updateCount = controller.containers
        .where(
          (container) =>
              container.haveUpdate &&
              !controller.isContainerUpdateIgnored(container.id),
        )
        .length;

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
          height: 230,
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
                      child: Obx(() {
                        final activeTasks = controller.updateTasks
                            .where((task) => !task.isDone)
                            .toList();
                        final totalTasks = controller.updateTasks.length;
                        return _buildCompactHorizontalCard(
                          theme: theme,
                          title: '任务',
                          value: '$totalTasks',
                          icon: Icons.update,
                          color: Colors.green,
                          badge: activeTasks.isNotEmpty
                              ? '${activeTasks.length}'
                              : null,
                          onTap: () => Get.toNamed('/dc/update'),
                        );
                      }),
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
    final semanticLabel = '$title $value，$subtitle';
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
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
    return Semantics(
      button: true,
      label: badge == null ? '$title $value' : '$title $value，$badge',
      excludeSemantics: true,
      child: GestureDetector(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
      ),
    );
  }

  // MARK: - Pending Updates Section
  List<DcContainerListModel> _watchedModels() {
    final result = <DcContainerListModel>[];
    final seen = <String>{};
    for (final id in controller.watchedContainers) {
      final name = controller.watchedNames[id];
      var container = controller.containers.firstWhereOrNull(
        (item) => item.id == id,
      );
      container ??= name == null
          ? null
          : controller.containers.firstWhereOrNull(
              (item) => item.name == name,
            );
      if (container != null && seen.add(container.id)) {
        result.add(container);
      }
    }
    return result;
  }

  Widget _buildWatchedContainersSection(ThemeData theme) {
    final watched = _watchedModels();
    if (watched.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '关注容器',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${watched.length}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Get.toNamed('/dc/container'),
              child: const Text('管理', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? theme.cardColor
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            children: watched.take(5).map((container) {
              final activeTask = controller.updateTasks.firstWhereOrNull(
                (task) => task.containerName == container.name && !task.isDone,
              );
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _buildCompactContainerCard(
                  theme: theme,
                  container: container,
                  showUpdateBadge: container.haveUpdate,
                  activeTask: activeTask,
                  onTap: () => showDetailBottomSheet(context, container),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPendingUpdatesSection(ThemeData theme, bool isDark) {
    return Obx(() {
      final updateContainers = controller.containers
          .where(
            (container) =>
                container.haveUpdate &&
                !controller.isContainerUpdateIgnored(container.id),
          )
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
                  // 查找该容器是否有正在进行的更新任务
                  final activeTask = controller.updateTasks.firstWhereOrNull(
                    (task) =>
                        task.containerName == container.name && !task.isDone,
                  );
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                    ),
                    child: _buildCompactContainerCard(
                      theme: theme,
                      container: container,
                      showUpdateBadge: hasUpdates,
                      activeTask: activeTask,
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
    });
  }

  // MARK: - Compact Container Card
  Widget _buildCompactContainerCard({
    required ThemeData theme,
    required DcContainerListModel container,
    required bool showUpdateBadge,
    DcUpdateModel? activeTask,
    required VoidCallback onTap,
  }) {
    final hasActiveTask = activeTask != null;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Row(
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
              if (hasActiveTask)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${activeTask.progress}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                )
              else if (showUpdateBadge)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          // 如果有正在进行的任务，显示进度条
          if (hasActiveTask) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: activeTask.progress / 100.0,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                color: theme.colorScheme.primary,
                minHeight: 4,
              ),
            ),
            if (activeTask.content.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                activeTask.content,
                style: TextStyle(
                  fontSize: 11,
                  color: theme.textTheme.bodySmall?.color,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ],
      ),
    );
  }

  // MARK: - Quick Actions Section
  Widget _buildQuickActionsSection(ThemeData theme, bool isDark) {
    final updateCount = controller.containers
        .where(
          (container) =>
              container.haveUpdate &&
              !controller.isContainerUpdateIgnored(container.id),
        )
        .length;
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
              icon: Icons.account_tree_outlined,
              title: 'Compose',
              description: '查看编排文件与执行历史',
              badge: null,
              color: Colors.teal,
              onTap: () => Get.toNamed('/dc/compose'),
            ),
            const SizedBox(height: 8),
            _buildQuickActionRow(
              theme: theme,
              icon: Icons.smart_toy_outlined,
              title: 'MCP 服务',
              description: '配置 AI 客户端接入',
              badge: null,
              color: Colors.indigo,
              onTap: () => Get.toNamed('/dc/mcp'),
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
