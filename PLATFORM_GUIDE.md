# 多平台依赖管理指南

Docker Copilot 支持 Android、iOS 和鸿蒙三个平台，使用统一的构建脚本自动管理不同平台的依赖配置。

## 🎯 核心概念

### 配置文件

项目使用两个配置文件来管理不同平台的依赖：

| 配置文件 | 用途 | 平台 |
|---------|------|------|
| `pubspec.yaml.standard` | 通用配置 | Android、iOS |
| `pubspec.yaml.ohos` | 鸿蒙配置 | OpenHarmony |

### 配置差异

| 依赖项 | 通用配置 | 鸿蒙配置 |
|--------|---------|---------|
| **get** | `^4.6.6` (pub.dev) | git: openharmony-sig |
| **path_provider** | `^2.1.5` (pub.dev) | git: openharmony-tpc |
| **shared_preferences** | `^2.5.3` (pub.dev) | git: openharmony-tpc |
| **dependency_overrides** | 无 | 有（覆盖上述依赖） |

---

## 🚀 快速开始

### 使用统一构建脚本（推荐）⭐

```bash
# 构建 Android (自动使用通用配置)
./scripts/build.sh android

# 构建 iOS (自动使用通用配置)
./scripts/build.sh ios

# 构建鸿蒙 (自动使用鸿蒙配置)
./scripts/build.sh ohos

# 一键构建所有平台
./scripts/build.sh all
```

**构建类型选项:**
```bash
./scripts/build.sh <platform> debug     # 调试版本
./scripts/build.sh <platform> profile   # 性能分析版本
./scripts/build.sh <platform> release   # 发布版本（默认）
```

---

## 📋 详细使用

### 构建 Android

```bash
# Release 版本
./scripts/build.sh android release

# 输出位置
# build/app/outputs/flutter-apk/app-release.apk
```

**配置:** 自动使用 `pubspec.yaml.standard`

### 构建 iOS（需要 macOS）

```bash
# Release 版本
./scripts/build.sh ios release

# 输出位置
# build/ios/iphoneos/Runner.app
```

**配置:** 自动使用 `pubspec.yaml.standard`

**注意:** 需要使用 Xcode 进行签名和发布

### 构建鸿蒙

```bash
# Release 版本
./scripts/build.sh ohos release

# 输出位置
# build/ohos/hap/*.hap
```

**配置:** 自动使用 `pubspec.yaml.ohos`

**特殊处理:** 脚本会自动应用鸿蒙特定修复

### 构建所有平台

```bash
# 一键构建
./scripts/build.sh all release

# 构建顺序
# 1. Android
# 2. iOS (仅 macOS)
# 3. 鸿蒙
```

---

## 🔧 工作原理

### 构建流程

#### Android/iOS 构建

```mermaid
graph LR
    A[开始] --> B[切换 Flutter 环境 fs 1]
    B --> C[切换到 standard 配置]
    C --> D[显示环境信息]
    D --> E[清理依赖]
    E --> F[获取依赖]
    F --> G[构建应用]
    G --> H[完成]
```

#### 鸿蒙构建

```mermaid
graph LR
    A[开始] --> B[切换 Flutter 环境 fs 2]
    B --> C[切换到 ohos 配置]
    C --> D[显示环境信息]
    D --> E[清理依赖]
    E --> F[获取依赖]
    F --> G[应用鸿蒙修复]
    G --> H[构建应用]
    H --> I[完成]
```

### Flutter 环境管理

项目支持多个 Flutter 环境，使用 `fs` 工具自动切换：

| 环境 | 命令 | 用途 | 平台 |
|------|------|------|------|
| 标准环境 | `fs 1` | 标准 Flutter SDK | Android、iOS |
| 鸿蒙环境 | `fs 2` | 鸿蒙 Flutter SDK | OpenHarmony |

**自动切换:**
- 构建 Android/iOS 时，脚本自动执行 `fs 1`
- 构建鸿蒙时，脚本自动执行 `fs 2`
- 如果未安装 `fs` 工具，会跳过环境切换

### 自动化特性

✅ **自动配置切换** - 根据目标平台自动选择正确的配置  
✅ **依赖清理** - 自动清理旧依赖避免冲突  
✅ **修复应用** - 鸿蒙平台自动应用特定修复  
✅ **进度显示** - 清晰的构建进度和结果提示  
✅ **错误处理** - 友好的错误信息和建议  

---

## 💡 日常开发

### 开发时

```bash
# 日常开发无需关心配置，直接运行
flutter run

# 热重载开发
# 按 r 重载，R 热重启
```

### 构建时

```bash
# 需要构建安装包时才使用脚本
./scripts/build.sh android
```

### 发布前

```bash
# 构建所有平台确保兼容性
./scripts/build.sh all release
```

---

## 🐛 故障排除

### 问题 1: 构建失败

**解决:**
```bash
# 完整清理
./scripts/clean_build.sh

# 重新构建
./scripts/build.sh <platform> release
```

### 问题 2: 鸿蒙 AndroidManifest 错误

**解决:**
```bash
# 手动运行修复脚本
./scripts/fix_shared_preferences.sh

# 或重新构建（会自动修复）
./scripts/build.sh ohos release
```

### 问题 3: 依赖冲突

**解决:**
```bash
# 清理 pub cache
flutter pub cache clean

# 完整清理项目
./scripts/clean_build.sh

# 重新构建
./scripts/build.sh <platform> release
```

---

## 👥 团队协作

### Git 管理

**应该提交:**
- ✅ `pubspec.yaml.standard`
- ✅ `pubspec.yaml.ohos`
- ✅ `pubspec.yaml` (建议使用 standard)
- ✅ 所有 `scripts/*.sh` 文件

**不应该提交:**
- ❌ `pubspec.yaml.backup`
- ❌ `pubspec.lock`
- ❌ `build/` 目录

### 提交前检查

```bash
# 1. 确保所有平台都能构建
./scripts/build.sh all release

# 2. 确保配置文件正确
git status

# 3. 提交代码
git add .
git commit -m "your message"
```

### PR 规范

如果修改了依赖配置：
- 说明修改的原因
- 确保两个配置文件都更新
- 测试所有平台的构建

---

## 📊 CI/CD 集成

### GitHub Actions 示例

```yaml
name: Build All Platforms

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]

jobs:
  build-android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
      - name: Build Android
        run: ./scripts/build.sh android release
      - name: Upload APK
        uses: actions/upload-artifact@v3
        with:
          name: android-apk
          path: build/app/outputs/flutter-apk/*.apk

  build-ios:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
      - name: Build iOS
        run: ./scripts/build.sh ios release
      - name: Upload IPA
        uses: actions/upload-artifact@v3
        with:
          name: ios-app
          path: build/ios/iphoneos/

  build-ohos:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
      - name: Build OpenHarmony
        run: ./scripts/build.sh ohos release
      - name: Upload HAP
        uses: actions/upload-artifact@v3
        with:
          name: ohos-hap
          path: build/ohos/hap/*.hap
```

---

## 📚 相关文档

- **[scripts/README.md](scripts/README.md)** - 脚本详细文档
- **[BUILD_FIX.md](BUILD_FIX.md)** - 构建问题快速修复
- **[KNOWN_ISSUES.md](KNOWN_ISSUES.md)** - 已知问题和解决方案
- **[CHANGELOG.md](CHANGELOG.md)** - 版本更新日志

---

## 🔧 环境配置

### 安装 fs 工具（可选）

如果需要自动切换 Flutter 环境，需要安装 `fs` 工具。

**什么是 fs？**
- `fs` 是 Flutter 环境快速切换工具
- 可以在多个 Flutter SDK 版本之间快速切换
- 类似于 fvm (Flutter Version Management)

**安装方法:**

参考你使用的 Flutter 版本管理工具文档，通常是：
- FVM: https://fvm.app
- 或自定义的 `fs` 脚本

**配置环境:**

```bash
# 配置标准 Flutter 环境为环境 1
fs use 1 /path/to/standard/flutter

# 配置鸿蒙 Flutter 环境为环境 2
fs use 2 /path/to/ohos/flutter
```

**验证配置:**

```bash
# 切换到环境 1
fs 1
flutter --version

# 切换到环境 2
fs 2
flutter --version
```

**注意:** 如果不使用 `fs` 工具，构建脚本会跳过环境切换步骤，但仍会切换配置文件和正常构建。

---

## ❓ 常见问题

### Q: 为什么需要两个配置文件？

**A:** 鸿蒙平台需要使用 OpenHarmony 定制的依赖包，而 Android/iOS 使用标准的 pub.dev 依赖。Flutter 的 pubspec.yaml 不支持条件化依赖，所以使用多配置文件方案。

### Q: 开发时用哪个配置？

**A:** 开发时直接使用 `flutter run`，无需关心配置。只有构建安装包时才需要使用 `build.sh` 脚本。

### Q: 配置文件会自动切换吗？

**A:** 是的，`build.sh` 脚本会根据目标平台自动选择和切换配置文件。

### Q: 构建后的 pubspec.yaml 是什么配置？

**A:** 构建完成后会保留最后使用的配置。建议在提交代码前确保 `pubspec.yaml` 是通用配置（standard）。

### Q: 可以手动切换配置吗？

**A:** 可以，但不建议。使用脚本更安全：
```bash
# 不推荐手动操作
cp pubspec.yaml.standard pubspec.yaml

# 推荐使用脚本
./scripts/build.sh android
```

### Q: 没有 fs 工具可以构建吗？

**A:** 可以。如果没有安装 `fs` 工具：
- 脚本会显示警告但继续执行
- 仍会切换配置文件和正常构建
- 只是不会自动切换 Flutter 环境

**手动切换环境:**
```bash
# 如果你使用 fvm
fvm use <version>

# 或手动设置 PATH
export PATH=/path/to/flutter/bin:$PATH

# 然后运行构建
./scripts/build.sh <platform>
```

### Q: fs 1 和 fs 2 分别对应什么？

**A:** 
- `fs 1` - 标准 Flutter SDK（用于 Android/iOS）
- `fs 2` - 鸿蒙 Flutter SDK（用于 OpenHarmony）

这是项目约定，你可以根据实际情况配置不同的环境编号。

---

## 🎯 最佳实践

### 1. 开发流程

```bash
# 选择主要开发平台（建议 Android/iOS）
flutter run

# 需要测试鸿蒙时
./scripts/build.sh ohos
flutter install
```

### 2. 发布流程

```bash
# 1. 构建所有平台
./scripts/build.sh all release

# 2. 测试安装包
# ...

# 3. 发布到各平台商店
# ...
```

### 3. 依赖更新

```bash
# 1. 更新通用配置
# 编辑 pubspec.yaml.standard

# 2. 更新鸿蒙配置（保持版本一致）
# 编辑 pubspec.yaml.ohos

# 3. 测试所有平台
./scripts/build.sh all release
```

---

**最后更新:** 2025-11-20  
**版本:** 1.2.5
