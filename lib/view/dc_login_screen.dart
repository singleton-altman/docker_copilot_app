import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';

class DcLoginScreen extends StatefulWidget {
  const DcLoginScreen({super.key, this.isLaunch = false});
  final bool isLaunch;
  @override
  State<DcLoginScreen> createState() => _DcLoginScreenState();
}

class _DcLoginScreenState extends State<DcLoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  final controller = Get.find<DcController>();

  @override
  void initState() {
    super.initState();
    // 历史信息填充
    _checkLoginConfig();
  }

  void _checkLoginConfig() async {
    final config = await controller.getDcConfig();
    if (config != null) {
      _usernameController.text = config.host;
      _passwordController.text = config.securityKey;
      _login();
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
    });
    try {
      await controller.auth(_usernameController.text, _passwordController.text);
      setState(() {
        _isLoading = false;
      });

      // 登录成功后跳转到首页
      Get.offAllNamed('/dc/main');

      // 显示登录成功提示
      Get.snackbar(
        '登录成功',
        '欢迎回来，${_usernameController.text}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.7),
        colorText: Theme.of(context).colorScheme.onPrimary,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      EasyLoading.showError(e.toString());
    }
  }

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

              // 清空输入框
              _usernameController.clear();
              _passwordController.clear();

              Get.back();

              Get.snackbar(
                '已注销',
                '您已成功注销登录',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: theme.colorScheme.error.withOpacity(0.7),
                colorText: theme.colorScheme.onError,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text('登录',
            style: TextStyle(color: theme.appBarTheme.foregroundColor)),
        automaticallyImplyLeading: false, // 禁用自动返回按钮
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Logo或图标
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black : Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withOpacity(0.2),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Obx(() => ClipOval(
                      child: Image.asset(
                          controller.selectedLogoPath.value,
                          fit: BoxFit.cover,
                          width: 100,
                          height: 100,
                      ),
                      )),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                // 标题
                Text(
                  'Docker Copilot',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                // Removed Obx(() => Text(...)) for current login status text
                const SizedBox(height: 20),
                // 用户名输入框
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: '服务器地址',
                    hintText: '请输入您的服务器地址',
                    prefixIcon: Icon(Icons.person_outline,
                        color: theme.iconTheme.color),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.colorScheme.primary),
                    ),
                    filled: true,
                    fillColor: theme.inputDecorationTheme.fillColor,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '请输入服务器地址';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // 密码输入框
                TextFormField(
                  controller: _passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: InputDecoration(
                    labelText: '密钥',
                    hintText: '请输入您的密钥',
                    prefixIcon:
                        Icon(Icons.lock_outline, color: theme.iconTheme.color),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: theme.iconTheme.color?.withOpacity(0.7),
                      ),
                      onPressed: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.colorScheme.primary),
                    ),
                    filled: true,
                    fillColor: theme.inputDecorationTheme.fillColor,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '请输入密钥';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 30),
                // 登录按钮
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: theme.elevatedButtonTheme.style,
                    child: _isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: theme.colorScheme.onPrimary,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            controller.config.value != null ? '重新登录' : '登录',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                // Removed Obx(() => Container(...)) for current login info card
                // 移除了注册提示部分
              ],
            ),
          ),
        ),
      ),
    );
  }
}
