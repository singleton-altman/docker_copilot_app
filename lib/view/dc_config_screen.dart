import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

class DcConfigScreen extends StatefulWidget {
  const DcConfigScreen({super.key});

  @override
  State<DcConfigScreen> createState() => _DcConfigScreenState();
}

class _DcConfigScreenState extends State<DcConfigScreen> {
  final controller =
      Get.find<DcController>(); // Use Get.find to get existing controller
  late final _hostController =
      TextEditingController(text: controller.config.value?.host);
  late final _securityKeyController =
      TextEditingController(text: controller.config.value?.securityKey);

  _done() async {
    if (_hostController.text.isEmpty) {
      Get.snackbar('错误', '服务器地址不能为空');
      return;
    }
    if (_securityKeyController.text.isEmpty) {
      Get.snackbar('错误', '安全密钥不能为空');
      return;
    }
    controller
        .auth(_hostController.text, _securityKeyController.text)
        .then((value) {
      Navigator.pop(context);
      controller.getVersion();
    });
  }

  // Copied from DcLoginScreen
  void _logout() {
    final theme = Theme.of(context);

    Get.dialog(
      AlertDialog(
        title: const Text('确认注销'),
        content: const Text('确定要注销当前登录吗？'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child:
                Text('取消', style: TextStyle(color: theme.colorScheme.primary)),
          ),
          ElevatedButton(
            onPressed: () {
              // 清除登录信息
              controller.config.value = null;
              controller.deleteDcConfig(); // 使用控制器提供的方法删除配置

              // 清空输入框 (Update controller names)
              _hostController.clear();
              _securityKeyController.clear();

              Get.back();

              Get.snackbar(
                '已注销',
                '您已成功注销登录',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.7),
                colorText: theme.colorScheme.onPrimary,
                margin: const EdgeInsets.all(16),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            child: const Text('确认注销'),
          ),
        ],
      ),
    );
  }

  bool isSecurityInput = true;
  bool _isSensitiveInfoVisible = false; // State for sensitive info visibility

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // 使用主题背景色
      body: KeyboardDismissOnTap(
        child: NestedScrollView(
          headerSliverBuilder: (context, scroll) => [
            CupertinoSliverNavigationBar(
              backgroundColor: isDark
                  ? theme.appBarTheme.backgroundColor?.withOpacity(0.8)
                  : Colors.white.withOpacity(0.8), // 根据主题调整导航栏背景
              largeTitle: Text('连接设置',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.appBarTheme.foregroundColor)), // 使用主题前景色
              trailing: Container(
                margin:
                    const EdgeInsets.only(right: 0), // Adjust margin if needed
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: TextButton(
                    onPressed: _done,
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5), // Adjust padding
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      '完成',
                      style: TextStyle(
                        fontSize: 14, // Match home page button font size
                        fontWeight: FontWeight
                            .w600, // Match home page button font weight
                        color: theme.colorScheme.primary, // 使用主题主色
                      ),
                    )),
              ),
            )
          ],
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
                horizontal: 16.0, vertical: 12.0), // Adjust padding
            child: Column(
              // Wrap content in a Column
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                      bottom: 8.0, top: 4.0), // Adjust top padding
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Docker Copilot 连接设置', // Add title for connection settings
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleMedium?.color,
                      ),
                    ),
                  ),
                ),
                Container(
                  // Removed margin here, handled by Padding
                  decoration: BoxDecoration(
                    color: theme.cardColor, // 使用主题卡片颜色
                    borderRadius:
                        BorderRadius.circular(12.0), // Add rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 5,
                        offset:
                            const Offset(0, 2), // changes position of shadow
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize:
                        MainAxisSize.min, // Make column take minimum space
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: CupertinoTextField(
                          decoration: BoxDecoration(
                            // Remove default decoration
                            border: null,
                            color: Colors.transparent,
                          ),
                          placeholder: '服务器地址',
                          placeholderStyle: TextStyle(color: theme.hintColor),
                          controller: _hostController,
                          style: TextStyle(
                              fontSize: 16,
                              color: theme.textTheme.bodyLarge?.color),
                          padding: EdgeInsets.zero, // Remove default padding
                        ),
                      ),
                      const Divider(
                          height: 1, indent: 16, endIndent: 16), // Add divider
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: CupertinoTextField(
                                placeholder: '秘钥',
                                placeholderStyle:
                                    TextStyle(color: theme.hintColor),
                                decoration: BoxDecoration(
                                  // Remove default decoration
                                  border: null,
                                  color: Colors.transparent,
                                ),
                                controller: _securityKeyController,
                                style: TextStyle(
                                    fontSize: 16,
                                    color: theme.textTheme.bodyLarge?.color),
                                obscureText: isSecurityInput,
                                padding:
                                    EdgeInsets.zero, // Remove default padding
                              ),
                            ),
                            CupertinoButton(
                              // Use CupertinoButton for better alignment
                              padding: EdgeInsets.zero,
                              minSize: 0,
                              child: Icon(
                                isSecurityInput
                                    ? CupertinoIcons.eye_slash_fill
                                    : CupertinoIcons.eye_fill,
                                color: theme.colorScheme.secondary, // 使用主题次要颜色
                                size: 20,
                              ),
                              onPressed: () => setState(() {
                                isSecurityInput = !isSecurityInput;
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32), // Increase spacing
                // Current Login Info Card (Copied from DcLoginScreen)
                Obx(() => controller.config.value != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                                bottom: 8.0,
                                top: 0), // Adjust top padding for status title
                            child: Text(
                              'APP 当前登录状态', // Add title for login status
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: theme.textTheme.titleMedium?.color,
                              ),
                            ),
                          ),
                          Container(
                            // Removed margin here, handled by Column structure and SizedBox
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: theme.colorScheme.primary
                                        .withOpacity(0.3))),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.check_circle,
                                        color: theme.colorScheme.primary),
                                    const SizedBox(width: 8),
                                    Text(
                                      '当前登录信息',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      icon: Icon(Icons.logout,
                                          color: theme.colorScheme.error),
                                      onPressed:
                                          _logout, // Use the copied _logout method
                                      tooltip: '注销',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.computer,
                                        size: 16,
                                        color: theme.colorScheme.secondary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '服务器: ${controller.config.value!.host}',
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: theme
                                                .textTheme.bodyMedium?.color),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.vpn_key,
                                        size: 16,
                                        color: theme.colorScheme.secondary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _isSensitiveInfoVisible
                                            ? '密钥: ${controller.config.value!.securityKey}' // Show actual key
                                            : '密钥: ******** (已隐藏)', // Show masked key
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: theme
                                                .textTheme.bodyMedium?.color),
                                      ),
                                    ),
                                    CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minSize: 0,
                                      child: Icon(
                                        _isSensitiveInfoVisible
                                            ? CupertinoIcons.eye_slash_fill
                                            : CupertinoIcons.eye_fill,
                                        color: theme.colorScheme.secondary,
                                        size: 20,
                                      ),
                                      onPressed: () => setState(() {
                                        _isSensitiveInfoVisible =
                                            !_isSensitiveInfoVisible;
                                      }),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ), // End Container
                        ], // End Column children for login status
                      )
                    : const SizedBox.shrink()),
                const SizedBox(height: 32), // Add spacing between cards
                // Logo Selection Card
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'APP 图标',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                ),
                Obx(() => Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(12.0),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              try {
                                await controller.setLogoPath(
                                    'assets/logo/icon/icon-1024.png');
                                Get.snackbar(
                                  '成功',
                                  '应用图标已更新，请重启应用以查看效果',
                                  snackPosition: SnackPosition.BOTTOM,
                                );
                              } catch (e) {
                                Get.snackbar(
                                  '错误',
                                  '更新图标失败：$e',
                                  snackPosition: SnackPosition.BOTTOM,
                                );
                              }
                            },
                            child: Container(
                              width: 80,
                              height: 80,
                              margin: const EdgeInsets.only(right: 16),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: controller.selectedLogoPath.value ==
                                          'assets/logo/icon/icon-1024.png'
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.primary
                                          .withOpacity(0.3),
                                  width: controller.selectedLogoPath.value ==
                                          'assets/logo/icon/icon-1024.png'
                                      ? 2
                                      : 1,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.asset(
                                      'assets/logo/icon/icon-1024.png',
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  if (controller.selectedLogoPath.value ==
                                      'assets/logo/icon/icon-1024.png')
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Icon(Icons.check_circle,
                                          color: theme.colorScheme.primary,
                                          size: 20),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              try {
                                await controller.setLogoPath(
                                    'assets/logo/icon/DockerCopilotlogo.png');
                                Get.snackbar(
                                  '成功',
                                  '应用图标已更新，请重启应用以查看效果',
                                  snackPosition: SnackPosition.BOTTOM,
                                );
                              } catch (e) {
                                Get.snackbar(
                                  '错误',
                                  '更新图标失败：$e',
                                  snackPosition: SnackPosition.BOTTOM,
                                );
                              }
                            },
                            child: Container(
                              width: 80,
                              height: 80,
                              margin: EdgeInsets.zero,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: controller.selectedLogoPath.value ==
                                          'assets/logo/icon/DockerCopilotlogo.png'
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.primary
                                          .withOpacity(0.3),
                                  width: controller.selectedLogoPath.value ==
                                          'assets/logo/icon/DockerCopilotlogo.png'
                                      ? 2
                                      : 1,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.asset(
                                      'assets/logo/icon/DockerCopilotlogo.png',
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  if (controller.selectedLogoPath.value ==
                                      'assets/logo/icon/DockerCopilotlogo.png')
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Icon(Icons.check_circle,
                                          color: theme.colorScheme.primary,
                                          size: 20),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                // 关于部分
                const SizedBox(height: 32),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '关于',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.textTheme.bodyMedium?.color,
                        height: 1.7,
                      ),
                      children: [
                        const TextSpan(
                            text:
                                '一些个人的碎碎念。首先非常感谢大家自项目开始以来的使用、建议、鼓励和支持，然后要感谢绿联对本项目的支持。没有大家的这些反馈DC不会是今天的这个样子。他是属于我们共同的作品，我会继续尽力去维护好这个项目。如果在项目使用中遇到了bug或者想要提建议，可以在GitHub的issue提出或者可以给我的邮箱'),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: GestureDetector(
                            onTap: () {
                              launchUrl(Uri.parse('mailto:onlylty@lty.wiki'));
                            },
                            child: Text(
                              'onlylty@lty.wiki',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                        const TextSpan(
                            text:
                                '发送邮件。期待您的反馈。\n\n最后的最后，如果您用的愉快的话，可以请我喝一瓶快乐水吗？'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        // 跳转到微信收款码
                        launchUrl(Uri.parse('https://lty.wiki/pay/wechat'));
                      },
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: SvgPicture.asset('assets/images/wechat.svg'),
                      ),
                    ),
                    const SizedBox(width: 24),
                    GestureDetector(
                      onTap: () {
                        // 跳转到支付宝收款码
                        launchUrl(Uri.parse(
                            'https://qr.alipay.com/tsx03500laovf1q8xgeze12'));
                      },
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: SvgPicture.asset('assets/images/alipay.svg'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: Center(
                    child: Text(
                      '© 2025 Media Saber Team. All rights reserved.',
                      style: TextStyle(
                        color: Color(0xFF999999),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ], // End main Column children
            ), // End Column
          ), // End Padding
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DcController>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('关于'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '选择应用 Logo',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.titleMedium?.color,
              ),
            ),
            const SizedBox(height: 16),
            Obx(() => Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12.0),
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            controller
                                .setLogoPath('assets/logo/icon/icon-1024.png');
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: controller.selectedLogoPath.value ==
                                        'assets/logo/icon/icon-1024.png'
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary
                                        .withOpacity(0.3),
                                width: controller.selectedLogoPath.value ==
                                        'assets/logo/icon/icon-1024.png'
                                    ? 2
                                    : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Stack(
                              alignment: Alignment.topRight,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/logo/icon/icon-1024.png',
                                    height: 80,
                                    width: 80,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (controller.selectedLogoPath.value ==
                                    'assets/logo/icon/icon-1024.png')
                                  Icon(Icons.check_circle,
                                      color: theme.colorScheme.primary,
                                      size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            controller.setLogoPath(
                                'assets/logo/icon/DockerCopilotlogo.png');
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: controller.selectedLogoPath.value ==
                                        'assets/logo/icon/DockerCopilotlogo.png'
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary
                                        .withOpacity(0.3),
                                width: controller.selectedLogoPath.value ==
                                        'assets/logo/icon/DockerCopilotlogo.png'
                                    ? 2
                                    : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Stack(
                              alignment: Alignment.topRight,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/logo/icon/DockerCopilotlogo.png',
                                    height: 80,
                                    width: 80,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (controller.selectedLogoPath.value ==
                                    'assets/logo/icon/DockerCopilotlogo.png')
                                  Icon(Icons.check_circle,
                                      color: theme.colorScheme.primary,
                                      size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ))
          ],
        ),
      ),
    );
  }
}
