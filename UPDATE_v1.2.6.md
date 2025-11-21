# 更新说明 v1.2.6

## 🎉 新功能：自动 Flutter 环境切换

现在构建脚本会根据目标平台自动切换 Flutter 环境！

### ✨ 主要改进

#### 1. 智能环境切换

```bash
# 构建 Android/iOS - 自动切换到标准 Flutter (fs 1)
./scripts/build.sh android

# 构建鸿蒙 - 自动切换到鸿蒙 Flutter (fs 2)
./scripts/build.sh ohos
```

**之前:** 需要手动执行 `fs 2` 切换环境  
**现在:** 脚本自动完成，无需手动操作 ✨

#### 2. 环境信息显示

构建时会显示当前 Flutter 环境信息：

```
📍 当前 Flutter 环境:
   版本: Flutter 3.32.0 • channel stable
   路径: /path/to/flutter/bin/flutter
```

#### 3. 兼容性增强

- ✅ 自动检测 `fs` 命令是否可用
- ✅ 未安装时显示友好提示
- ✅ 不影响正常构建流程

### 🔄 工作流程

#### 构建 Android/iOS

```
开始
  ↓
切换 Flutter 环境 (fs 1)
  ↓
切换配置 (pubspec.yaml.standard)
  ↓
显示环境信息
  ↓
清理并获取依赖
  ↓
构建应用
  ↓
完成
```

#### 构建鸿蒙

```
开始
  ↓
切换 Flutter 环境 (fs 2) ← 新增！
  ↓
切换配置 (pubspec.yaml.ohos)
  ↓
显示环境信息 ← 新增！
  ↓
清理并获取依赖
  ↓
应用鸿蒙修复
  ↓
构建应用
  ↓
完成
```

### 📝 使用示例

```bash
# 构建鸿蒙 - 一行命令搞定！
./scripts/build.sh ohos release

# 输出示例：
# ════════════════════════════════════════
#   🔴 构建鸿蒙 HAP (release)
# ════════════════════════════════════════
#
# 🔄 切换到鸿蒙特殊配置...
# 🔄 切换 Flutter 环境到鸿蒙版本...
# ✓ Flutter 环境已切换到鸿蒙版本
# ✓ 已切换到鸿蒙配置
# 📍 当前 Flutter 环境:
#    版本: Flutter 3.32.0 • channel stable
#    路径: /path/to/ohos/flutter/bin/flutter
# 📦 更新依赖...
# ...
```

### 💡 配置说明

**环境编号约定:**
- `fs 1` - 标准 Flutter SDK (Android/iOS)
- `fs 2` - 鸿蒙 Flutter SDK (OpenHarmony)

**如果没有 fs 工具:**
- 脚本会显示警告但继续执行
- 仍会切换配置文件和正常构建
- 只是不会自动切换 Flutter 环境

### 📚 相关文档

- **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** - 查看完整的环境配置说明
- **[scripts/README.md](scripts/README.md)** - 查看脚本详细文档
- **[CHANGELOG.md](CHANGELOG.md)** - 查看完整更新日志

---

## 🚀 立即体验

```bash
# 更新脚本
git pull

# 构建鸿蒙应用（自动切换环境）
./scripts/build.sh ohos release

# 构建所有平台
./scripts/build.sh all release
```

**享受更流畅的构建体验！** 🎉

---

**更新日期:** 2025-11-20  
**版本:** 1.2.6

