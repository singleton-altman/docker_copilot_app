# 构建和维护脚本

本目录包含用于构建和维护 Docker Copilot 项目的实用脚本。

## 📜 脚本列表

### 1. `build.sh` - 统一打包脚本 ⭐⭐⭐

**用途:** 一键构建 Android、iOS 和鸿蒙平台应用

**核心特性:**
- ✅ Android/iOS 自动使用通用配置 (`pubspec.yaml.standard`)
- ✅ 鸿蒙自动使用特殊配置 (`pubspec.yaml.ohos`)
- ✅ 自动切换配置、清理依赖、应用修复
- ✅ 支持构建单个平台或所有平台

**使用方法:**

```bash
# 显示帮助
./scripts/build.sh

# 构建 Android (使用通用配置)
./scripts/build.sh android
./scripts/build.sh android release

# 构建 iOS (使用通用配置, 需 macOS)
./scripts/build.sh ios
./scripts/build.sh ios release

# 构建鸿蒙 (使用特殊配置)
./scripts/build.sh ohos
./scripts/build.sh ohos release

# 一键构建所有平台
./scripts/build.sh all
./scripts/build.sh all release
```

**构建类型:**
- `debug` - Debug 调试版本
- `profile` - Profile 性能分析版本
- `release` - Release 发布版本（默认）

**工作流程:**

1. **Android/iOS**:
   ```
   切换 Flutter 环境 (fs 1)
   → 切换到 pubspec.yaml.standard
   → 显示环境信息
   → 清理依赖
   → 获取依赖
   → 构建应用
   ```

2. **鸿蒙**:
   ```
   切换 Flutter 环境 (fs 2)
   → 切换到 pubspec.yaml.ohos
   → 显示环境信息
   → 清理依赖
   → 获取依赖
   → 应用鸿蒙修复
   → 构建应用
   ```

**环境切换说明:**
- 脚本会自动检测 `fs` 命令（Flutter 环境切换工具）
- Android/iOS 构建时自动切换到标准 Flutter 环境 (`fs 1`)
- 鸿蒙构建时自动切换到鸿蒙 Flutter 环境 (`fs 2`)
- 如果未安装 `fs` 工具，会跳过环境切换并显示警告

---

### 2. `fix_shared_preferences.sh` - 修复鸿蒙依赖问题

**用途:** 修复 `shared_preferences_android-2.4.13` 包中的 AndroidManifest.xml 问题

**问题描述:**
- shared_preferences_android 2.4.13 版本使用了已弃用的 `package` 属性
- 导致鸿蒙 Android 构建失败

**使用方法:**
```bash
./scripts/fix_shared_preferences.sh
```

**何时需要运行:**
- 首次 `flutter pub get` 之后
- 删除 pub-cache 并重新获取依赖后
- Android 构建失败并显示 AndroidManifest 错误时

**注意:** `build.sh` 会在构建鸿蒙时自动调用此脚本，通常无需手动运行。

---

### 3. `clean_build.sh` - 完整清理并重建

**用途:** 完整清理项目的所有构建产物和缓存，并重新获取依赖

**功能:**
1. ✅ 清理 Flutter 构建产物 (`flutter clean`)
2. ✅ 删除 pubspec.lock
3. ✅ 清理 Android Gradle 缓存
4. ✅ 清理 iOS Pods（仅 macOS）
5. ✅ 重新获取依赖 (`flutter pub get`)
6. ✅ 自动修复 shared_preferences 问题
7. ✅ 运行代码生成 (`build_runner`)

**使用方法:**
```bash
./scripts/clean_build.sh
```

**何时需要运行:**
- 构建出现奇怪错误时
- 依赖更新后
- 切换分支后
- 准备发布前的最终清理

---

## 🚀 快速开始

### 日常开发

```bash
# 开发时使用 flutter run 即可，无需切换配置
flutter run

# 需要构建时才使用脚本
./scripts/build.sh android
```

### 发布构建

```bash
# 推荐：一键构建所有平台
./scripts/build.sh all release

# 或分别构建
./scripts/build.sh android release
./scripts/build.sh ios release      # macOS only
./scripts/build.sh ohos release
```

### 故障排除

```bash
# 遇到构建问题时
./scripts/clean_build.sh

# 然后重新构建
./scripts/build.sh <platform> release
```

---

## 🔧 常见问题

### Q1: 为什么有两个配置文件？

**A:** 
- `pubspec.yaml.standard` - Android/iOS 使用标准 pub.dev 依赖
- `pubspec.yaml.ohos` - 鸿蒙使用 OpenHarmony 定制依赖

`build.sh` 脚本会自动选择正确的配置文件。

### Q2: 构建鸿蒙时出现 AndroidManifest 错误？

**A:** `build.sh` 会自动调用修复脚本。如果仍有问题，手动运行：
```bash
./scripts/fix_shared_preferences.sh
```

### Q3: 可以同时构建多个平台吗？

**A:** 可以，使用：
```bash
./scripts/build.sh all release
```

这会依次构建 Android、iOS（macOS）和鸿蒙。

### Q4: 构建后 pubspec.yaml 是什么配置？

**A:** 构建完成后会保留最后使用的配置。建议：
- 日常开发提交代码前，确保 `pubspec.yaml` 是通用配置（standard）
- 或直接提交 `pubspec.yaml.standard` 和 `pubspec.yaml.ohos`，让 CI/CD 使用脚本构建

### Q5: 如何在 CI/CD 中使用？

**A:** 示例 GitHub Actions：

```yaml
# 构建 Android
- name: Build Android
  run: ./scripts/build.sh android release

# 构建鸿蒙
- name: Build OpenHarmony
  run: ./scripts/build.sh ohos release

# 构建所有平台
- name: Build All
  run: ./scripts/build.sh all release
```

---

## 📝 配置文件说明

### pubspec.yaml.standard (通用配置)

**用于:** Android、iOS

**特点:**
- 使用标准 pub.dev 依赖
- `get: ^4.6.6`
- 无 `dependency_overrides`

### pubspec.yaml.ohos (鸿蒙配置)

**用于:** OpenHarmony

**特点:**
- 使用 OpenHarmony 定制依赖
- `get`: git 仓库版本
- 通过 `dependency_overrides` 覆盖 `path_provider` 和 `shared_preferences`
- 包含 `pigeon` OpenHarmony 版本

---

## 🎯 最佳实践

### 1. 开发流程

```bash
# 日常开发 - 无需关心配置
flutter run

# 需要构建时
./scripts/build.sh <platform>

# 发布前
./scripts/build.sh all release
```

### 2. 版本控制

**应该提交的文件:**
- ✅ `pubspec.yaml.standard`
- ✅ `pubspec.yaml.ohos`
- ✅ `pubspec.yaml` (建议使用 standard 配置)
- ✅ 所有脚本文件

**不应该提交:**
- ❌ `pubspec.yaml.backup`
- ❌ `pubspec.lock` (平台特定)

### 3. 团队协作

- 提交代码前运行一次 `./scripts/build.sh all` 确保所有平台都能构建
- 在 PR 中说明是否修改了依赖配置
- 保持两个配置文件的依赖版本尽可能一致

---

## 📊 输出文件位置

| 平台 | 输出位置 | 文件类型 |
|------|---------|---------|
| Android | `build/app/outputs/flutter-apk/` | `*.apk` |
| iOS | `build/ios/iphoneos/` | `Runner.app` |
| 鸿蒙 | `build/ohos/hap/` | `*.hap` |

---

## 🆘 获取帮助

遇到问题时查看：
1. 运行 `./scripts/build.sh` 查看帮助信息
2. 查看 [PLATFORM_GUIDE.md](../PLATFORM_GUIDE.md) 详细指南
3. 查看 [KNOWN_ISSUES.md](../KNOWN_ISSUES.md) 已知问题
4. 查看 [BUILD_FIX.md](../BUILD_FIX.md) 快速修复

---

**最后更新:** 2025-11-20  
**版本:** 1.2.5
