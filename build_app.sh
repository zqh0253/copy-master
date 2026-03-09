#!/bin/bash

# CopyMaster 打包脚本
# 将 Swift Package 编译并打包为 macOS .app

set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="CopyMaster"
BUILD_DIR="$PROJECT_DIR/.build/release"
APP_BUNDLE="$PROJECT_DIR/$APP_NAME.app"

# 重置 CopyMaster 的辅助功能权限（避免旧权限缓存导致问题）
echo "🔑 重置辅助功能权限..."
tccutil reset Accessibility com.copymaster.app 2>/dev/null || true

echo "🔨 编译 Release 版本..."
cd "$PROJECT_DIR"
swift build -c release 2>&1

echo "📦 创建 .app 包..."

# 清理旧的 .app
rm -rf "$APP_BUNDLE"

# 创建 .app 目录结构
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# 复制可执行文件
cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

# 复制 Info.plist
cp "$PROJECT_DIR/CopyMaster/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# 创建 PkgInfo
echo -n "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

echo "✅ 打包完成: $APP_BUNDLE"
echo ""
echo "你可以通过以下方式使用:"
echo "  1. 双击 $APP_BUNDLE 运行"
echo "  2. 拖到 /Applications 文件夹安装"
echo "  3. 命令行运行: open $APP_BUNDLE"
