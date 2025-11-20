#!/bin/bash

# Docker Copilot - 修复 shared_preferences_android AndroidManifest 问题
# 此脚本修复 shared_preferences_android 包中的 AndroidManifest.xml 
# 移除已弃用的 package 属性，解决构建失败问题

echo "🔧 修复 shared_preferences_android AndroidManifest 问题..."
echo ""

# 检查文件是否存在
MANIFEST_PATH="$HOME/.pub-cache/hosted/pub.flutter-io.cn/shared_preferences_android-2.4.13/android/src/main/AndroidManifest.xml"

if [ ! -f "$MANIFEST_PATH" ]; then
    echo "❌ 未找到文件: $MANIFEST_PATH"
    echo "💡 请先运行 'flutter pub get'"
    exit 1
fi

# 备份原文件（如果还没有备份）
if [ ! -f "${MANIFEST_PATH}.bak" ]; then
    echo "📦 备份原文件..."
    cp "$MANIFEST_PATH" "${MANIFEST_PATH}.bak"
fi

# 移除 package 属性
echo "✏️  移除 package 属性..."
sed -i '' 's/package="io.flutter.plugins.sharedpreferences"//' "$MANIFEST_PATH"

# 验证修复
if grep -q 'package=' "$MANIFEST_PATH"; then
    echo "❌ 修复失败，package 属性仍然存在"
    exit 1
else
    echo "✅ 修复成功！"
    echo ""
    echo "修复后的内容："
    cat "$MANIFEST_PATH"
    echo ""
    echo "💡 现在可以正常构建项目了"
fi

