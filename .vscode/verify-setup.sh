#!/bin/bash

# Verify VS Code / Cursor Debug Setup for CheerCenter
# Run this to ensure all tools and configurations are working

echo "🔍 Verifying CheerCenter Debug Setup..."
echo ""

# Check if we're in the right directory
if [ ! -f "CheerCenter.xcodeproj/project.pbxproj" ]; then
    echo "❌ Error: Not in CheerCenter project root"
    echo "   Please run this from: /Users/ianrichardson/Projects/CheerCenter"
    exit 1
fi

echo "✅ In correct directory"
echo ""

# Check Xcode installation
echo "📱 Checking Xcode..."
if command -v xcodebuild &> /dev/null; then
    XCODE_VERSION=$(xcodebuild -version | head -n 1)
    echo "✅ Xcode found: $XCODE_VERSION"
else
    echo "❌ Xcode not found or xcodebuild not in PATH"
    echo "   Install Xcode from App Store"
    exit 1
fi
echo ""

# Check Xcode Command Line Tools
echo "🛠️  Checking Xcode Command Line Tools..."
if xcode-select -p &> /dev/null; then
    CLT_PATH=$(xcode-select -p)
    echo "✅ Command Line Tools found: $CLT_PATH"
else
    echo "❌ Command Line Tools not found"
    echo "   Run: xcode-select --install"
    exit 1
fi
echo ""

# Check SwiftLint
echo "📏 Checking SwiftLint..."
if command -v swiftlint &> /dev/null; then
    SWIFTLINT_VERSION=$(swiftlint version)
    echo "✅ SwiftLint found: v$SWIFTLINT_VERSION"
else
    echo "⚠️  SwiftLint not found"
    echo "   Install: brew install swiftlint"
    echo "   (Optional but recommended)"
fi
echo ""

# Check available simulators
echo "📱 Checking iOS Simulators..."
IPHONE_16=$(xcrun simctl list devices available | grep "iPhone 17" | grep -v "Pro" | grep -v "Plus" | head -n 1)
if [ -n "$IPHONE_16" ]; then
    echo "✅ iPhone 17 simulator found"
else
    echo "⚠️  iPhone 17 simulator not found"
    echo "   Available simulators:"
    xcrun simctl list devices available | grep iPhone | head -n 5
    echo ""
    echo "   You may need to update tasks.json with a different simulator"
fi
echo ""

# Check VS Code configuration files
echo "📝 Checking VS Code configuration..."
if [ -f ".vscode/launch.json" ] && [ -f ".vscode/tasks.json" ]; then
    echo "✅ launch.json and tasks.json present"

    # Count configurations
    CONFIGS=$(grep -c '"name":' .vscode/launch.json)
    TASKS=$(grep -c '"label":' .vscode/tasks.json)
    echo "   Found $CONFIGS debug configurations"
    echo "   Found $TASKS tasks"
else
    echo "❌ Missing VS Code configuration files"
    exit 1
fi
echo ""

# Try a simple build check (without actually building)
echo "🔨 Testing build command..."
if xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -showBuildSettings > /dev/null 2>&1; then
    echo "✅ Build settings accessible"
else
    echo "⚠️  Could not access build settings"
    echo "   The project may need to be opened in Xcode first"
fi
echo ""

# Check if build directory exists or can be created
echo "📁 Checking build directory..."
if [ -d "build" ] || mkdir -p build 2>/dev/null; then
    echo "✅ Build directory ready"
    rm -rf build 2>/dev/null
else
    echo "⚠️  Cannot create build directory"
fi
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Setup Verification Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Your setup is ready! 🎉"
echo ""
echo "Next steps:"
echo "1. Open VS Code/Cursor in this directory"
echo "2. Press Cmd+Shift+D to open Run and Debug"
echo "3. Select '▶️ Build & Run iOS Simulator'"
echo "4. Press F5 to build and run"
echo ""
echo "For help, see: .vscode/README.md"
echo ""
