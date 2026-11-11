import 'package:flutter/material.dart';

class DcPrivacyScreen extends StatelessWidget {
  const DcPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('隐私政策')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            'Docker Copilot 隐私政策',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.titleLarge?.color,
            ),
          ),
          const SizedBox(height: 20),
          const _PolicySection(
            title: '信息收集',
            content: '应用仅处理你主动提供的服务器地址、访问密钥和可选显示名称，用于连接你自己的 Docker 服务。'
                '应用不收集个人身份信息，也不接入广告或行为分析 SDK。',
          ),
          const _PolicySection(
            title: '信息使用与存储',
            content: '服务器配置保存在本机；访问密钥优先写入系统安全存储。'
                '所有容器、镜像、Compose 和备份操作都直接发送到你的服务器，不经过第三方中转。',
          ),
          const _PolicySection(
            title: '诊断与崩溃日志',
            content: '应用会在本机保存最近 50 条脱敏后的 Flutter 异常日志，用于排查问题。'
                '在你同意本隐私政策后，应用会初始化 Bugly，用于上报崩溃和未处理异常；'
                '上报内容可能包含设备型号、系统版本和崩溃堆栈。'
                '你可以随时在设置页查看、复制或清空本地日志。',
          ),
          const _PolicySection(
            title: '权限说明',
            content: '相册权限仅用于选择服务器头像；文件选择权限仅用于导入或导出服务器配置与 Compose 文件；'
                '通知权限仅用于更新和部署结果提醒。你可以随时在系统设置中关闭这些权限。',
          ),
          const _PolicySection(
            title: '第三方服务',
            content: '应用可能访问 Docker Hub 等公共镜像仓库获取公开标签和图标信息。'
                '这些请求不包含你的访问密钥或服务器配置。',
          ),
          const _PolicySection(
            title: '数据删除',
            content: '你可以删除服务器配置、清除崩溃日志，或卸载应用。'
                '卸载应用会删除本机保存的配置与日志；服务器上的容器和备份不会被自动删除。',
          ),
          const _PolicySection(
            title: '政策更新与联系',
            content: '本政策可能随功能变化更新。若有疑问，可通过项目 GitHub Issues 反馈。',
          ),
          const SizedBox(height: 8),
          Text(
            '最后更新：2026 年 11 月',
            style: TextStyle(
              fontSize: 12,
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: theme.textTheme.titleMedium?.color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }
}
