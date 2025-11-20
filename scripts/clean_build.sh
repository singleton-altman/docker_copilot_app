#!/bin/bash

# Docker Copilot - 清理构建脚本
# 用于清理 Flutter 项目的构建缓存和依赖

echo "🧹 开始清理 Docker Copilot 项目..."
echo ""

# 进入项目根目录
cd "$(dirname "$0")/.."

# 1. 清理 Flutter 构建产物
echo "📦 清理 Flutter 构建产物..."
flutter clean

# 2. 删除 pubspec.lock
echo "🔒 删除 pubspec.lock..."
rm -f pubspec.lock

# 3. 清理 Android 构建
echo "🤖 清理 Android 构建..."
cd android
./gradlew clean 2>/dev/null || true
cd ..

# 4. 清理 iOS 构建（如果在 macOS 上）
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "🍎 清理 iOS 构建..."
    cd ios
    rm -rf Pods
    rm -f Podfile.lock
    cd ..
fi

# 5. 获取依赖
echo "📥 重新获取依赖..."
flutter pub get

# 6. 修复 shared_preferences_android 问题
echo "🔧 修复 shared_preferences_android AndroidManifest 问题..."
bash "$(dirname "$0")/fix_shared_preferences.sh"

# 7. 运行代码生成（如果需要）
echo "⚙️  运行代码生成..."
flutter pub run build_runner build --delete-conflicting-outputs

echo ""
echo "✅ 清理完成！"
echo ""
echo "提示："
echo "  - shared_preferences_android 问题已自动修复"
echo "  - 现在可以正常构建项目了"
echo "  - 详情请查看 KNOWN_ISSUES.md"
echo ""

