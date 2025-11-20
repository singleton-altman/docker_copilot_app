# 🔧 Android 构建修复

## 问题

如果遇到以下错误：

```
Incorrect package="io.flutter.plugins.sharedpreferences" found in source AndroidManifest.xml
Setting the namespace via the package attribute in the source AndroidManifest.xml is no longer supported.
FAILURE: Build failed with an exception.
```

## ✅ 快速修复

### 方法 1: 运行修复脚本（推荐）

```bash
./scripts/fix_shared_preferences.sh
```

### 方法 2: 完整清理并修复

```bash
./scripts/clean_build.sh
```

### 方法 3: 手动修复

编辑文件：
```
~/.pub-cache/hosted/pub.flutter-io.cn/shared_preferences_android-2.4.13/android/src/main/AndroidManifest.xml
```

将：
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
  package="io.flutter.plugins.sharedpreferences">
</manifest>
```

改为：
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
  >
</manifest>
```

## 📝 说明

- 这是 OpenHarmony 定制版 shared_preferences 的已知问题
- 修复是安全的，不会影响功能
- 每次清理 pub-cache 后需要重新运行修复脚本

## 📚 更多信息

- 详细文档：`scripts/README.md`
- 已知问题：`KNOWN_ISSUES.md`
- 版本日志：`CHANGELOG.md`

---

**快速构建命令：**
```bash
./scripts/fix_shared_preferences.sh && flutter build apk
```

