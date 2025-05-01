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
    Get.dialog(
      AlertDialog(
        title: const Text('确认注销'),
        content: const Text('确定要注销当前登录吗？'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('取消'),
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
                backgroundColor: Colors.blue.withOpacity(0.7),
                colorText: Colors.white,
                margin: const EdgeInsets.all(16),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Match home page background
      body: KeyboardDismissOnTap(
        child: NestedScrollView(
          headerSliverBuilder: (context, scroll) => [
            CupertinoSliverNavigationBar(
              backgroundColor:
                  Colors.white.withOpacity(0.8), // Match home page nav bar
              largeTitle: const Text('连接设置',
                  style: TextStyle(
                      fontWeight:
                          FontWeight.w600)), // Match home page title style
              trailing: Container(
                margin:
                    const EdgeInsets.only(right: 0), // Adjust margin if needed
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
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
                    child: const Text(
                      '完成',
                      style: TextStyle(
                        fontSize: 14, // Match home page button font size
                        fontWeight: FontWeight
                            .w600, // Match home page button font weight
                        color: Colors.blue, // Match home page button color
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
                const Padding(
                  padding: EdgeInsets.only(
                      bottom: 8.0, top: 4.0), // Adjust top padding
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Docker Copilot 连接设置', // Add title for connection settings
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                Container(
                  // Removed margin here, handled by Padding
                  decoration: BoxDecoration(
                    color: Colors.white, // Use white background for the card
                    borderRadius:
                        BorderRadius.circular(12.0), // Add rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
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
                          decoration: const BoxDecoration(
                            // Remove default decoration
                            border: null,
                            color: Colors.transparent,
                          ),
                          placeholder: '服务器地址',
                          controller: _hostController,
                          style: const TextStyle(fontSize: 16),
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
                                decoration: const BoxDecoration(
                                  // Remove default decoration
                                  border: null,
                                  color: Colors.transparent,
                                ),
                                controller: _securityKeyController,
                                style: const TextStyle(fontSize: 16),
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
                                color: Colors.grey, // Use grey color for icon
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
                          const Padding(
                            padding: EdgeInsets.only(
                                bottom: 8.0,
                                top: 0), // Adjust top padding for status title
                            child: Text(
                              'APP 当前登录状态', // Add title for login status
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            // Removed margin here, handled by Column structure and SizedBox
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: Colors.green.withOpacity(0.3))),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle,
                                        color: Colors.green),
                                    const SizedBox(width: 8),
                                    const Text(
                                      '当前登录信息',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.logout,
                                          color: Colors.red),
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
                                    const Icon(Icons.computer,
                                        size: 16, color: Colors.grey),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '服务器: ${controller.config.value!.host}',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.vpn_key,
                                        size: 16, color: Colors.grey),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _isSensitiveInfoVisible
                                            ? '密钥: ${controller.config.value!.securityKey}' // Show actual key
                                            : '密钥: ******** (已隐藏)', // Show masked key
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                    CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minSize: 0,
                                      child: Icon(
                                        _isSensitiveInfoVisible
                                            ? CupertinoIcons.eye_slash_fill
                                            : CupertinoIcons.eye_fill,
                                        color: Colors.grey,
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
