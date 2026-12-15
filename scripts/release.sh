#!/bin/bash

# =============================================================================
# TTDock 一键发布脚本
# 
# 功能：
#   0. 自动构建 .app (xcodebuild)
#   1. 打包 .app 为 DMG
#   2. Sparkle EdDSA 签名
#   3. 上传到 GitHub Releases (默认 sseen/TTDock)
#   4. 更新 appcast.xml
#   5. 推送更新
#   6. 清理临时文件
#
# 使用方法：
#   export DEVELOPER_ID="Developer ID Application: Your Name (TEAM_ID)"
#   export TEAM_ID="TEAM_ID"                  # 可选，用于公证提示
#   export NOTARY_PROFILE="ttdock-notary"     # 可选，默认 ttdock-notary
#   export RELEASE_REPO="sseen/TTDock"        # 可选，默认 sseen/TTDock
#   ./scripts/release.sh
#
# 前置依赖：
#   - brew install create-dmg
#   - brew install gh && gh auth login
# =============================================================================

set -e

# 配置
RELEASE_REPO="${RELEASE_REPO:-sseen/TTDock}"
APP_NAME="TTDock"
DMG_VOLUME_NAME="${DMG_VOLUME_NAME:-TTDock}"
SCHEME="TTDock"
CONFIGURATION="Release"

# 签名和公证配置（通过环境变量注入，避免硬编码个人开发者信息）
DEVELOPER_ID="${DEVELOPER_ID:-}"
TEAM_ID="${TEAM_ID:-}"
# 公证凭据存储在 Keychain 中，profile 名称
NOTARY_PROFILE="${NOTARY_PROFILE:-ttdock-notary}"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 获取项目目录
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# 临时目录
WORK_DIR=$(mktemp -d)
BUILD_DIR="${WORK_DIR}/build"

log_info "=========================================="
log_info "TTDock 一键发布"
log_info "=========================================="

# 检查依赖
check_dependency() {
    if ! command -v "$1" &> /dev/null; then
        log_error "缺少依赖: $1"
        log_info "请运行: brew install $1"
        rm -rf "$WORK_DIR"
        exit 1
    fi
}

check_dependency "create-dmg"
check_dependency "gh"

# 检查 gh 登录状态
if ! gh auth status &> /dev/null; then
    log_error "GitHub CLI 未登录"
    log_info "请运行: gh auth login"
    rm -rf "$WORK_DIR"
    exit 1
fi

# 检查签名环境变量
if [ -z "$DEVELOPER_ID" ]; then
    log_error "未设置环境变量 DEVELOPER_ID"
    log_info '请先设置: export DEVELOPER_ID="Developer ID Application: Your Name (TEAM_ID)"'
    rm -rf "$WORK_DIR"
    exit 1
fi

# 步骤 0: 构建 .app
log_info "步骤 0/8: 构建 ${APP_NAME}.app..."

cd "$PROJECT_DIR"
xcodebuild -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -derivedDataPath "$BUILD_DIR" \
    -destination 'platform=macOS' \
    clean build \
    > /dev/null 2>&1

# 找到构建产物
APP_PATH=$(find "$BUILD_DIR" -name "${APP_NAME}.app" -type d | head -1)

if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
    log_error "构建失败，找不到 ${APP_NAME}.app"
    rm -rf "$WORK_DIR"
    exit 1
fi

log_info "构建成功: $APP_PATH"

# 自动从 .app 中提取版本号
INFO_PLIST="${APP_PATH}/Contents/Info.plist"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$INFO_PLIST" 2>/dev/null)
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$INFO_PLIST" 2>/dev/null)

if [ -z "$VERSION" ]; then
    log_error "无法从 Info.plist 提取版本号"
    rm -rf "$WORK_DIR"
    exit 1
fi

log_info "版本: ${VERSION} (Build ${BUILD_NUMBER})"

DMG_NAME="${APP_NAME}-${VERSION}.dmg"
DMG_PATH="${WORK_DIR}/${DMG_NAME}"

log_info "App: $APP_PATH"
log_info "DMG: $DMG_PATH"
log_info "=========================================="

# 步骤 1: Developer ID 签名
log_info "步骤 1/8: Developer ID 签名..."

codesign --deep --force --verify --verbose \
    --sign "$DEVELOPER_ID" \
    --options runtime \
    "$APP_PATH" \
    > /dev/null 2>&1

if ! codesign --verify --deep --strict "$APP_PATH" > /dev/null 2>&1; then
    log_error "签名验证失败"
    rm -rf "$WORK_DIR"
    exit 1
fi

log_info "签名成功"

# 步骤 2: 创建 DMG
log_info "步骤 2/8: 创建 DMG..."
create-dmg \
    --volname "$DMG_VOLUME_NAME" \
    --window-pos 200 120 \
    --window-size 600 400 \
    --icon-size 100 \
    --icon "${APP_NAME}.app" 150 190 \
    --app-drop-link 450 190 \
    "$DMG_PATH" \
    "$APP_PATH" \
    > /dev/null 2>&1

if [ ! -f "$DMG_PATH" ]; then
    log_error "DMG 创建失败"
    rm -rf "$WORK_DIR"
    exit 1
fi

DMG_SIZE=$(stat -f%z "$DMG_PATH")
log_info "DMG 创建成功 (${DMG_SIZE} bytes)"

# 步骤 3: 签名 DMG
log_info "步骤 3/8: 签名 DMG..."

codesign --force --sign "$DEVELOPER_ID" "$DMG_PATH" > /dev/null 2>&1
log_info "DMG 签名成功"

# 步骤 4: 公证
log_info "步骤 4/8: 提交公证 (可能需要几分钟)..."

# 检查公证凭据是否已存储
if ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" > /dev/null 2>&1; then
    log_warn "公证凭据未配置"
    log_warn "请运行以下命令配置:"
    log_warn "  xcrun notarytool store-credentials $NOTARY_PROFILE --apple-id YOUR_APPLE_ID --team-id ${TEAM_ID:-YOUR_TEAM_ID}"
    log_warn "跳过公证步骤"
else
    NOTARY_OUTPUT=$(xcrun notarytool submit "$DMG_PATH" \
        --keychain-profile "$NOTARY_PROFILE" \
        --wait 2>&1) || true
    
    if echo "$NOTARY_OUTPUT" | grep -q "status: Accepted"; then
        log_info "公证成功"
        
        # 步骤 5: 装订票据
        log_info "步骤 5/8: 装订公证票据..."
        xcrun stapler staple "$DMG_PATH" > /dev/null 2>&1
        log_info "装订成功"
    else
        log_warn "公证未完成: $NOTARY_OUTPUT"
    fi
fi

# 更新 DMG 大小（公证后可能变化）
DMG_SIZE=$(stat -f%z "$DMG_PATH")

# 步骤 6: Sparkle 签名
log_info "步骤 6/8: Sparkle 签名..."

# 查找 sign_update 工具（优先 artifacts 目录）
SIGN_TOOL=$(find "$BUILD_DIR" ~/Library/Developer/Xcode/DerivedData -path "*/artifacts/*/bin/sign_update" -type f 2>/dev/null | head -1 || true)

SIGNATURE=""
if [ -z "$SIGN_TOOL" ] || [ ! -x "$SIGN_TOOL" ]; then
    log_warn "找不到 Sparkle sign_update 工具"
    log_warn "跳过签名"
else
    # 使用 || true 避免 set -e 导致退出
    SIGN_OUTPUT=$("$SIGN_TOOL" "$DMG_PATH" 2>&1) || true
    # 提取签名值
    SIGNATURE=$(echo "$SIGN_OUTPUT" | grep -o 'sparkle:edSignature="[^"]*"' | cut -d'"' -f2 || true)
    if [ -n "$SIGNATURE" ]; then
        log_info "签名成功"
    else
        # 检查是否是缺少密钥的问题
        if echo "$SIGN_OUTPUT" | grep -qi "key\|secret\|generate"; then
            log_warn "签名失败：需要先生成 EdDSA 密钥"
            GENERATE_KEYS=$(find ~/Library/Developer/Xcode/DerivedData -path "*/artifacts/*/bin/generate_keys" -type f 2>/dev/null | head -1 || true)
            if [ -n "$GENERATE_KEYS" ]; then
                log_warn "运行: $GENERATE_KEYS"
            fi
        else
            log_warn "签名跳过：$SIGN_OUTPUT"
        fi
    fi
fi

# 步骤 7: 上传到 GitHub Releases
log_info "步骤 7/8: 上传到 GitHub Releases..."

# Tag 格式: v{VERSION}.{BUILD} 例如 v1.0.34
TAG_NAME="v${VERSION}.${BUILD_NUMBER}"
RELEASE_TITLE="TTDock ${VERSION} (Build ${BUILD_NUMBER})"
RELEASE_NOTES="Release version ${VERSION} (Build ${BUILD_NUMBER})"

# 检查 release 是否已存在
if gh release view "$TAG_NAME" --repo "$RELEASE_REPO" &> /dev/null; then
    log_warn "Release $TAG_NAME 已存在，覆盖上传..."
    gh release upload "$TAG_NAME" "$DMG_PATH" --repo "$RELEASE_REPO" --clobber > /dev/null 2>&1
else
    # 创建新 release
    gh release create "$TAG_NAME" "$DMG_PATH" \
        --repo "$RELEASE_REPO" \
        --title "$RELEASE_TITLE" \
        --notes "$RELEASE_NOTES" \
        > /dev/null 2>&1
fi

log_info "上传成功"

# 获取下载 URL
DOWNLOAD_URL="https://github.com/${RELEASE_REPO}/releases/download/${TAG_NAME}/${DMG_NAME}"

# 步骤 8: 更新 appcast.xml
log_info "步骤 8/8: 更新 appcast.xml..."

# 克隆发布仓库
REPO_DIR="${WORK_DIR}/release-repo"
git clone --depth 1 "https://github.com/${RELEASE_REPO}.git" "$REPO_DIR" > /dev/null 2>&1

APPCAST_FILE="${REPO_DIR}/appcast.xml"

# 生成当前日期
PUB_DATE=$(date -R)

# 创建/更新 appcast.xml
cat > "$APPCAST_FILE" << EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:dc="http://purl.org/dc/elements/1.1/">
    <channel>
        <title>TTDock Updates</title>
        <description>TTDock application updates</description>
        <language>en</language>
        <item>
            <title>Version ${VERSION}</title>
            <description><![CDATA[
                <h2>TTDock ${VERSION}</h2>
                <p>Latest release</p>
            ]]></description>
            <pubDate>${PUB_DATE}</pubDate>
            <sparkle:version>${BUILD_NUMBER}</sparkle:version>
            <sparkle:shortVersionString>${VERSION}</sparkle:shortVersionString>
            <sparkle:minimumSystemVersion>14.6</sparkle:minimumSystemVersion>
            <enclosure 
                url="${DOWNLOAD_URL}"
                length="${DMG_SIZE}"
                type="application/octet-stream"
                sparkle:edSignature="${SIGNATURE}"
            />
        </item>
    </channel>
</rss>
EOF

# 提交并推送
cd "$REPO_DIR"
git add appcast.xml
git commit -m "📦 release: update appcast for v${VERSION}" > /dev/null 2>&1
git push > /dev/null 2>&1

log_info "appcast.xml 已更新并推送"

# 清理
log_info "清理临时文件..."
rm -rf "$WORK_DIR"

log_info "=========================================="
log_info "✅ 发布完成!"
log_info "=========================================="
log_info "版本: ${VERSION}"
log_info "Build: ${BUILD_NUMBER}"
log_info "下载: ${DOWNLOAD_URL}"
log_info "Appcast: https://raw.githubusercontent.com/${RELEASE_REPO}/main/appcast.xml"
log_info "=========================================="
