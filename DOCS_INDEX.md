# 📚 文档索引

Docker Copilot 项目文档导航。

## 🚀 快速入门

| 文档 | 说明 | 推荐度 |
|------|------|--------|
| **[QUICK_START.md](QUICK_START.md)** | 快速开始指南，5分钟上手 | ⭐⭐⭐⭐⭐ |
| **[README.md](README.md)** | 项目介绍和基本说明 | ⭐⭐⭐⭐⭐ |

## 🔨 构建相关

| 文档 | 说明 | 推荐度 |
|------|------|--------|
| **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** | 多平台构建完整指南 | ⭐⭐⭐⭐⭐ |
| **[scripts/README.md](scripts/README.md)** | 脚本详细使用文档 | ⭐⭐⭐⭐ |
| **[BUILD_FIX.md](BUILD_FIX.md)** | 构建问题快速修复 | ⭐⭐⭐⭐ |

## 📋 项目管理

| 文档 | 说明 | 推荐度 |
|------|------|--------|
| **[CHANGELOG.md](CHANGELOG.md)** | 版本更新日志 | ⭐⭐⭐⭐⭐ |
| **[RELEASE_NOTES.md](RELEASE_NOTES.md)** | 版本发布说明 | ⭐⭐⭐⭐ |
| **[KNOWN_ISSUES.md](KNOWN_ISSUES.md)** | 已知问题和解决方案 | ⭐⭐⭐⭐ |

## 🛠️ 脚本工具

| 脚本 | 说明 | 使用频率 |
|------|------|---------|
| **[build.sh](scripts/build.sh)** | 统一构建脚本（推荐） | 🔥🔥🔥🔥🔥 |
| **[clean_build.sh](scripts/clean_build.sh)** | 完整清理脚本 | 🔥🔥🔥 |
| **[fix_shared_preferences.sh](scripts/fix_shared_preferences.sh)** | 鸿蒙依赖修复 | 🔥 |

## 📖 使用建议

### 新手入门路线

1. 阅读 **[QUICK_START.md](QUICK_START.md)** - 5分钟快速上手
2. 运行 `./scripts/build.sh android` - 构建第一个应用
3. 遇到问题查看 **[BUILD_FIX.md](BUILD_FIX.md)** - 快速解决

### 深入学习路线

1. 阅读 **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** - 了解多平台管理
2. 阅读 **[scripts/README.md](scripts/README.md)** - 掌握所有脚本
3. 查看 **[KNOWN_ISSUES.md](KNOWN_ISSUES.md)** - 了解已知问题

### 日常开发参考

1. **构建应用**: 直接运行 `./scripts/build.sh <platform>`
2. **遇到问题**: 先查 **[BUILD_FIX.md](BUILD_FIX.md)**，再查 **[KNOWN_ISSUES.md](KNOWN_ISSUES.md)**
3. **更新依赖**: 参考 **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** 的最佳实践

## 🎯 按场景查找

### 场景 1: 首次构建项目

```bash
# 1. 阅读快速开始
cat QUICK_START.md

# 2. 运行构建脚本
./scripts/build.sh android
```

📖 相关文档: **[QUICK_START.md](QUICK_START.md)**

### 场景 2: 构建失败

```bash
# 1. 查看快速修复指南
cat BUILD_FIX.md

# 2. 运行清理脚本
./scripts/clean_build.sh

# 3. 重新构建
./scripts/build.sh <platform>
```

📖 相关文档: **[BUILD_FIX.md](BUILD_FIX.md)**, **[KNOWN_ISSUES.md](KNOWN_ISSUES.md)**

### 场景 3: 构建多平台

```bash
# 一键构建所有平台
./scripts/build.sh all release
```

📖 相关文档: **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)**, **[scripts/README.md](scripts/README.md)**

### 场景 4: 更新依赖

📖 相关文档: **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** - 依赖更新章节

### 场景 5: CI/CD 集成

📖 相关文档: **[PLATFORM_GUIDE.md](PLATFORM_GUIDE.md)** - CI/CD 集成章节

## 📝 文档维护

### 文档更新优先级

1. **高优先级** (用户经常查看):
   - QUICK_START.md
   - BUILD_FIX.md
   - scripts/README.md

2. **中优先级** (定期更新):
   - CHANGELOG.md
   - RELEASE_NOTES.md
   - KNOWN_ISSUES.md

3. **低优先级** (按需更新):
   - PLATFORM_GUIDE.md (详细指南)
   - README.md (项目介绍)

### 文档贡献

欢迎改进文档！提交 PR 时请确保：
- 更新相关的所有文档
- 保持文档格式一致
- 添加实际的使用示例

---

**文档版本:** 1.2.5  
**最后更新:** 2025-11-20

