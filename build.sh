#!/bin/bash
# 构建 dtab.app —— 无需 Xcode GUI，仅用命令行工具链
set -e
cd "$(dirname "$0")"

APP="dtab.app"
echo "==> 清理旧产物"
rm -rf "$APP"

echo "==> 生成图标"
if [ ! -f dtab.icns ]; then
    rm -rf dtab.iconset
    swift Tools/make_icon.swift
    iconutil -c icns dtab.iconset -o dtab.icns
    rm -rf dtab.iconset
fi

echo "==> 编译"
mkdir -p "$APP/Contents/MacOS"
swiftc -O Sources/main.swift \
    -o "$APP/Contents/MacOS/dtab" \
    -framework Cocoa -framework Carbon

echo "==> 写入 Info.plist 与图标"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp dtab.icns "$APP/Contents/Resources/dtab.icns"

echo "==> ad-hoc 签名（让辅助功能授权在重新编译后保持稳定）"
codesign --force --sign - "$APP"

echo "==> 完成：$(pwd)/$APP"
echo "    运行：open $APP   （首次会提示开启“辅助功能”授权）"
