# 已知问题和解决方案

## Android 构建警告

### shared_preferences_android 包警告

**问题描述:**
```
Incorrect package="io.flutter.plugins.sharedpreferences" found in source AndroidManifest.xml
Setting the namespace via the package attribute in the source AndroidManifest.xml is no longer supported.
```

**原因:**
- 项目使用的是 OpenHarmony 定制版本的 `shared_preferences` (v2.5.3)
- 该版本依赖的 `shared_preferences_android` (2.4.13) 使用了已弃用的 AndroidManifest.xml package 属性
- 这是第三方依赖包的问题，不影响应用功能

**状态:** ✅ 已修复（自动化脚本）

**影响:**
- 导致 Android Release 构建失败
- 错误消息：`Setting the namespace via the package attribute in the source AndroidManifest.xml is no longer supported`

**解决方案:** ✅ 已实现自动修复脚本

1. **自动修复（推荐）:**
   ```bash
   # 方式 1: 运行修复脚本
   ./scripts/fix_shared_preferences.sh
   
   # 方式 2: 运行清理脚本（包含自动修复）
   ./scripts/clean_build.sh
   ```

2. **手动修复:**
   - 编辑文件：`~/.pub-cache/hosted/pub.flutter-io.cn/shared_preferences_android-2.4.13/android/src/main/AndroidManifest.xml`
   - 移除 `package="io.flutter.plugins.sharedpreferences"` 属性
   - 详细步骤见 `scripts/README.md`

3. **何时需要重新修复:**
   - 运行 `flutter pub cache clean` 后
   - 删除 pub-cache 目录后
   - 重新安装 Flutter 后

4. **永久方案:**
   - 等待 OpenHarmony 团队发布更新版本

**参考资料:**
- [Flutter Issue - Package attribute in AndroidManifest](https://github.com/flutter/flutter/issues/129757)
- [Android Gradle Plugin 升级指南](https://developer.android.com/studio/releases/gradle-plugin)

---

## 其他已知问题

目前没有其他已知问题。

---

**最后更新:** 2025-11-20  
**版本:** 1.2.5

