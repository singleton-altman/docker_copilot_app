import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';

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
          body: Padding(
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
              ], // End main Column children
            ), // End Column
          ), // End Padding
        ),
      ),
    );
  }
}
