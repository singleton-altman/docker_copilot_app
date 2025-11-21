#!/bin/bash

# Docker Copilot - 统一打包脚本
# Android/iOS 使用通用配置，鸿蒙使用特殊配置

set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_ROOT"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# 临时文件标记
ORIGINAL_YAML_SAVED=false
ORIGINAL_YAML_PATH="${PROJECT_ROOT}/.pubspec.yaml.original"
CLEANUP_REGISTERED=false

# 保存原始 pubspec.yaml
save_original_yaml() {
    if [ -f "pubspec.yaml" ] && [ "$ORIGINAL_YAML_SAVED" = false ]; then
        echo -e "${CYAN}💾 保存原始配置...${NC}"
        cp pubspec.yaml "$ORIGINAL_YAML_PATH"
        ORIGINAL_YAML_SAVED=true
        echo -e "${GREEN}✓ 原始配置已保存${NC}"
    fi
}

# 恢复原始 pubspec.yaml
restore_original_yaml() {
    if [ -f "$ORIGINAL_YAML_PATH" ]; then
        echo ""
        echo -e "${CYAN}🔄 恢复原始配置...${NC}"
        cp "$ORIGINAL_YAML_PATH" pubspec.yaml
        rm -f "$ORIGINAL_YAML_PATH"
        ORIGINAL_YAML_SAVED=false
        echo -e "${GREEN}✓ 原始配置已恢复${NC}"
    fi
    
    # 清理备份文件
    rm -f pubspec.yaml.backup
}

# 清理函数 - 在脚本退出时自动调用
cleanup() {
    local exit_code=$?
    
    if [ "$ORIGINAL_YAML_SAVED" = true ]; then
        echo ""
        if [ $exit_code -ne 0 ]; then
            echo -e "${YELLOW}⚠️  构建过程中断，正在清理...${NC}"
        fi
        restore_original_yaml
    fi
    
    exit $exit_code
}

# 注册清理函数
register_cleanup() {
    if [ "$CLEANUP_REGISTERED" = false ]; then
        trap cleanup EXIT INT TERM
        CLEANUP_REGISTERED=true
    fi
}

# 显示 Logo
show_logo() {
    echo ""
    echo -e "${BLUE}╔═══════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║                                           ║${NC}"
    echo -e "${BLUE}║       ${CYAN}Docker Copilot 统一打包工具${BLUE}        ║${NC}"
    echo -e "${BLUE}║                                           ║${NC}"
    echo -e "${BLUE}╚═══════════════════════════════════════════╝${NC}"
    echo ""
}

# 显示使用说明
show_usage() {
    show_logo
    echo "用法: $0 <platform> [build_type]"
    echo ""
    echo "平台选项:"
    echo "  ${CYAN}android${NC}     - Android APK (使用通用配置)"
    echo "  ${CYAN}ios${NC}         - iOS IPA (使用通用配置, 需 macOS)"
    echo "  ${CYAN}ohos${NC}        - 鸿蒙 HAP (使用鸿蒙特殊配置)"
    echo "  ${CYAN}all${NC}         - 构建所有平台"
    echo ""
    echo "构建类型 (可选, 默认 release):"
    echo "  ${CYAN}debug${NC}       - Debug 调试版本"
    echo "  ${CYAN}profile${NC}     - Profile 性能分析版本"
    echo "  ${CYAN}release${NC}     - Release 发布版本"
    echo ""
    echo "示例:"
    echo "  ${GREEN}$0 android${NC}              # 构建 Android Release APK"
    echo "  ${GREEN}$0 ios release${NC}          # 构建 iOS Release"
    echo "  ${GREEN}$0 ohos${NC}                 # 构建鸿蒙 Release HAP"
    echo "  ${GREEN}$0 all${NC}                  # 构建所有平台 Release 版本"
    echo ""
}

# 切换 Flutter 环境到标准版本
switch_flutter_standard() {
    echo -e "${BLUE}🔄 切换 Flutter 环境到标准版本...${NC}"
    
    # 检查是否有 fs 命令
    if command -v fs &> /dev/null; then
        fs 1 > /dev/null 2>&1 || true
        echo -e "${GREEN}✓ Flutter 环境已切换到标准版本${NC}"
    else
        echo -e "${YELLOW}⚠️  未找到 fs 命令，跳过环境切换${NC}"
    fi
}

# 切换 Flutter 环境到鸿蒙版本
switch_flutter_ohos() {
    echo -e "${BLUE}🔄 切换 Flutter 环境到鸿蒙版本...${NC}"
    
    # 检查是否有 fs 命令
    if command -v fs &> /dev/null; then
        fs 2 > /dev/null 2>&1
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✓ Flutter 环境已切换到鸿蒙版本${NC}"
        else
            echo -e "${RED}❌ 切换到鸿蒙 Flutter 环境失败${NC}"
            exit 1
        fi
    else
        echo -e "${YELLOW}⚠️  未找到 fs 命令，跳过环境切换${NC}"
        echo -e "${YELLOW}⚠️  如需使用鸿蒙 Flutter，请确保已安装 fvm 或 fs 工具${NC}"
    fi
}

# 切换到通用配置 (Android/iOS)
switch_to_standard() {
    echo -e "${BLUE}🔄 切换到通用配置 (Android/iOS)...${NC}"
    
    # 保存原始配置
    save_original_yaml
    
    # 切换 Flutter 环境
    switch_flutter_standard
    
    if [ ! -f "pubspec.yaml.standard" ]; then
        echo -e "${RED}❌ 错误: 未找到 pubspec.yaml.standard${NC}"
        exit 1
    fi
    
    cp pubspec.yaml.standard pubspec.yaml
    echo -e "${GREEN}✓ 已切换到通用配置${NC}"
}

# 切换到鸿蒙配置
switch_to_ohos() {
    echo -e "${BLUE}🔄 切换到鸿蒙特殊配置...${NC}"
    
    # 保存原始配置
    save_original_yaml
    
    # 切换 Flutter 环境到鸿蒙版本
    switch_flutter_ohos
    
    if [ ! -f "pubspec.yaml.ohos" ]; then
        echo -e "${RED}❌ 错误: 未找到 pubspec.yaml.ohos${NC}"
        exit 1
    fi
    
    cp pubspec.yaml.ohos pubspec.yaml
    echo -e "${GREEN}✓ 已切换到鸿蒙配置${NC}"
}

# 清理并获取依赖
refresh_dependencies() {
    echo -e "${BLUE}📦 更新依赖...${NC}"
    
    flutter clean > /dev/null 2>&1 || true
    rm -f pubspec.lock
    
    echo -e "${CYAN}   正在获取依赖...${NC}"
    flutter pub get
    
    echo -e "${GREEN}✓ 依赖更新完成${NC}"
}

# 显示当前 Flutter 环境信息
show_flutter_info() {
    echo -e "${CYAN}📍 当前 Flutter 环境:${NC}"
    
    # 获取 Flutter 版本
    local flutter_version=$(flutter --version 2>/dev/null | head -n 1 || echo "未知")
    echo -e "${CYAN}   版本: ${NC}${flutter_version}"
    
    # 获取 Flutter 路径
    local flutter_path=$(which flutter 2>/dev/null || echo "未知")
    echo -e "${CYAN}   路径: ${NC}${flutter_path}"
    
    echo ""
}

# 应用鸿蒙特殊修复
apply_ohos_fix() {
    echo -e "${BLUE}🔧 应用鸿蒙特殊修复...${NC}"
    
    if [ -f "scripts/fix_shared_preferences.sh" ]; then
        bash scripts/fix_shared_preferences.sh > /dev/null 2>&1 || true
        echo -e "${GREEN}✓ 鸿蒙修复已应用${NC}"
    fi
}

# 构建 Android
build_android() {
    local build_type=${1:-release}
    
    echo ""
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo -e "${CYAN}  📱 构建 Android APK (${build_type})${NC}"
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo ""
    
    switch_to_standard
    show_flutter_info
    refresh_dependencies
    
    echo -e "${BLUE}🔨 开始构建 Android...${NC}"
    flutter build apk --${build_type}
    
    echo ""
    echo -e "${GREEN}✅ Android 构建成功！${NC}"
    echo -e "${YELLOW}📦 输出位置: ${NC}build/app/outputs/flutter-apk/"
    
    # 显示生成的文件
    if [ -d "build/app/outputs/flutter-apk" ]; then
        echo -e "${CYAN}📄 生成的文件:${NC}"
        ls -lh build/app/outputs/flutter-apk/*.apk | awk '{print "   " $9 " (" $5 ")"}'
    fi
    
    # 恢复原始配置
    restore_original_yaml
    echo ""
}

# 构建 iOS
build_ios() {
    local build_type=${1:-release}
    
    echo ""
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo -e "${CYAN}  🍎 构建 iOS (${build_type})${NC}"
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo ""
    
    # 检查是否在 macOS 上
    if [[ "$OSTYPE" != "darwin"* ]]; then
        echo -e "${RED}❌ iOS 构建需要在 macOS 上运行${NC}"
        return 1
    fi
    
    switch_to_standard
    show_flutter_info
    refresh_dependencies
    
    echo -e "${BLUE}🔨 开始构建 iOS...${NC}"
    flutter build ios --${build_type} --no-codesign
    
    echo ""
    echo -e "${GREEN}✅ iOS 构建成功！${NC}"
    echo -e "${YELLOW}📦 输出位置: ${NC}build/ios/iphoneos/"
    echo -e "${CYAN}💡 提示: 使用 Xcode 打开 ios/Runner.xcworkspace 进行签名和发布${NC}"
    
    # 恢复原始配置
    restore_original_yaml
    echo ""
}

# 构建鸿蒙
build_ohos() {
    local build_type=${1:-release}
    
    echo ""
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo -e "${CYAN}  🔴 构建鸿蒙 HAP (${build_type})${NC}"
    echo -e "${CYAN}════════════════════════════════════════${NC}"
    echo ""
    
    switch_to_ohos
    show_flutter_info
    refresh_dependencies
    apply_ohos_fix
    
    echo -e "${BLUE}🔨 开始构建鸿蒙...${NC}"
    flutter build app --${build_type}
    
    echo ""
    echo -e "${GREEN}✅ 鸿蒙构建成功！${NC}"
    echo -e "${YELLOW}📦 输出位置: ${NC}build/ohos/hap/"
    
    # 显示生成的文件
    if [ -d "build/ohos/hap" ]; then
        echo -e "${CYAN}📄 生成的文件:${NC}"
        find build/ohos/hap -name "*.hap" -exec ls -lh {} \; | awk '{print "   " $9 " (" $5 ")"}'
    fi
    
    # 恢复原始配置
    restore_original_yaml
    echo ""
}

# 构建所有平台
build_all() {
    local build_type=${1:-release}
    
    show_logo
    echo -e "${BLUE}🚀 开始构建所有平台 (${build_type})${NC}"
    echo ""
    
    local success=0
    local failed=0
    
    # 构建 Android
    if build_android "$build_type"; then
        ((success++))
    else
        ((failed++))
    fi
    
    # 构建 iOS (仅 macOS)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        if build_ios "$build_type"; then
            ((success++))
        else
            ((failed++))
        fi
    else
        echo -e "${YELLOW}⊘ 跳过 iOS (需要 macOS)${NC}"
        echo ""
    fi
    
    # 构建鸿蒙
    if build_ohos "$build_type"; then
        ((success++))
    else
        ((failed++))
    fi
    
    # 显示总结
    echo ""
    echo -e "${BLUE}════════════════════════════════════════${NC}"
    echo -e "${BLUE}  📊 构建总结${NC}"
    echo -e "${BLUE}════════════════════════════════════════${NC}"
    echo ""
    echo -e "  ${GREEN}✅ 成功: ${success}${NC}"
    [ $failed -gt 0 ] && echo -e "  ${RED}❌ 失败: ${failed}${NC}"
    echo ""
}

# 主函数
main() {
    # 注册清理函数
    register_cleanup
    
    # 检查参数
    if [ $# -eq 0 ]; then
        show_usage
        exit 0
    fi
    
    local platform=$1
    local build_type=${2:-release}
    
    # 验证构建类型
    if [[ "$build_type" != "debug" && "$build_type" != "profile" && "$build_type" != "release" ]]; then
        echo -e "${RED}❌ 错误: 不支持的构建类型 '$build_type'${NC}"
        echo -e "${YELLOW}支持的类型: debug, profile, release${NC}"
        exit 1
    fi
    
    # 根据平台执行构建
    case $platform in
        android)
            show_logo
            build_android "$build_type"
            ;;
        ios)
            show_logo
            build_ios "$build_type"
            ;;
        ohos)
            show_logo
            build_ohos "$build_type"
            ;;
        all)
            build_all "$build_type"
            ;;
        *)
            echo -e "${RED}❌ 错误: 不支持的平台 '$platform'${NC}"
            echo ""
            show_usage
            exit 1
            ;;
    esac
}

# 运行主函数
main "$@"

