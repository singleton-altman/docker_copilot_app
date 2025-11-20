# 🚀 快速开始

Docker Copilot 多平台构建快速指南。

## 📦 一键构建

```bash
# 构建 Android
./scripts/build.sh android

# 构建 iOS (macOS)
./scripts/build.sh ios

# 构建鸿蒙
./scripts/build.sh ohos

# 构建所有平台
./scripts/build.sh all
```

## 📝 构建类型

```bash
./scripts/build.sh <platform> debug     # 调试版本
./scripts/build.sh <platform> profile   # 性能分析版本
./scripts/build.sh <platform> release   # 发布版本（默认）
```

## 📂 输出位置

| 平台 | 输出位置 |
|------|---------|
| Android | `build/app/outputs/flutter-apk/*.apk` |
| iOS | `build/ios/iphoneos/Runner.app` |
| 鸿蒙 | `build/ohos/hap/*.hap` |

## 🔧 故障排除

```bash
# 遇到问题时，完整清理
./scripts/clean_build.sh

# 然后重新构建
./scripts/build.sh <platform>
```

## 📚 详细文档

- **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** - 完整平台管理指南
- **[scripts/README.md](scripts/README.md)** - 脚本详细文档
- **[BUILD_FIX.md](BUILD_FIX.md)** - 构建问题修复

---

**就这么简单！** 🎉

