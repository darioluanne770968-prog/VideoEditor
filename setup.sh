#!/bin/bash

# VideoEditor 项目设置脚本

echo "🎬 VideoEditor 项目设置"
echo "========================"

# 检查是否安装了 xcodegen
if ! command -v xcodegen &> /dev/null; then
    echo ""
    echo "⚠️  未检测到 xcodegen，正在安装..."

    # 检查是否有 Homebrew
    if command -v brew &> /dev/null; then
        brew install xcodegen
    else
        echo "❌ 请先安装 Homebrew: https://brew.sh"
        echo ""
        echo "或者手动在 Xcode 中创建项目，参考 README.md"
        exit 1
    fi
fi

echo ""
echo "📦 正在生成 Xcode 项目..."

# 生成项目
xcodegen generate

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 项目生成成功！"
    echo ""
    echo "📂 项目位置: $(pwd)/VideoEditor.xcodeproj"
    echo ""
    echo "🚀 下一步："
    echo "   1. 运行: open VideoEditor.xcodeproj"
    echo "   2. 在 Xcode 中选择 scheme（macOS 或 iOS）"
    echo "   3. 点击运行按钮 (⌘R)"
    echo ""

    # 询问是否打开项目
    read -p "是否现在打开项目? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        open VideoEditor.xcodeproj
    fi
else
    echo ""
    echo "❌ 项目生成失败，请检查错误信息"
    exit 1
fi
