#!/bin/bash

# =============================================================================
# Sparkle 发布辅助脚本
# 
# 功能：
#   1. 生成 EdDSA 签名
#   2. 更新 appcast.xml
#
# 前置条件：
#   - 安装 Sparkle 后，签名工具位于：
#     ~/.../Sparkle.framework/Resources/sign_update
#   - 或者从 SPM 缓存中获取
#
# 使用方法：
#   ./scripts/sparkle_release.sh /path/to/TTDock.dmg 1.0.1
# =============================================================================

DMG_PATH="$1"
VERSION="$2"

if [ -z "$DMG_PATH" ] || [ -z "$VERSION" ]; then
    echo "Usage: $0 <dmg_path> <version>"
    echo "Example: $0 ~/Downloads/TTDock.dmg 1.0.1"
    exit 1
fi

if [ ! -f "$DMG_PATH" ]; then
    echo "Error: DMG file not found at $DMG_PATH"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
APPCAST_FILE="$PROJECT_DIR/appcast.xml"

# 查找 Sparkle sign_update 工具
SIGN_TOOL=""
for path in \
    "$HOME/Library/Developer/Xcode/DerivedData/"*"/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update" \
    "/Applications/Sparkle.framework/Resources/sign_update" \
    "$PROJECT_DIR/Sparkle/bin/sign_update"; do
    if [ -x "$path" ]; then
        SIGN_TOOL="$path"
        break
    fi
done

if [ -z "$SIGN_TOOL" ]; then
    echo "⚠️  找不到 Sparkle sign_update 工具"
    echo "请先在 Xcode 中构建项目以下载 Sparkle 包，或手动指定路径"
    echo ""
    echo "手动签名命令（需要 Sparkle 私钥）:"
    echo "  sign_update \"$DMG_PATH\""
    exit 1
fi

echo "=========================================="
echo "Sparkle Release Helper"
echo "=========================================="
echo "DMG:     $DMG_PATH"
echo "Version: $VERSION"
echo "Tool:    $SIGN_TOOL"
echo "=========================================="

# 签名
echo ""
echo "正在生成签名..."
SIGNATURE=$("$SIGN_TOOL" "$DMG_PATH" 2>&1)

if [ $? -ne 0 ]; then
    echo "签名失败: $SIGNATURE"
    exit 1
fi

echo "✅ 签名结果:"
echo "$SIGNATURE"
echo ""
echo "=========================================="
echo "下一步："
echo "1. 将 DMG 上传到 GitHub Releases"
echo "2. 更新 appcast.xml 中的 URL 和签名"
echo "3. 将 appcast.xml 推送到 GitHub"
echo "=========================================="
