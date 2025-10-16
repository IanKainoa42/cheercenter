#!/bin/bash

# SwiftLint Integration Setup Script for CheerCenter
# This script helps set up SwiftLint as an Xcode build phase

echo "🔧 Setting up SwiftLint integration for CheerCenter..."

# Check if SwiftLint is installed
if ! command -v swiftlint &> /dev/null; then
    echo "❌ SwiftLint is not installed. Please install it first:"
    echo "   brew install swiftlint"
    echo ""
    echo "   Or download from: https://github.com/realm/SwiftLint"
    exit 1
fi

echo "✅ SwiftLint is installed: $(swiftlint version)"

# Check if .swiftlint.yml exists
if [ ! -f ".swiftlint.yml" ]; then
    echo "❌ .swiftlint.yml configuration file not found"
    exit 1
fi

echo "✅ SwiftLint configuration file found"

# Test SwiftLint on the project
echo "🧪 Testing SwiftLint on the project..."
swiftlint lint --quiet

if [ $? -eq 0 ]; then
    echo "✅ SwiftLint test passed - no issues found"
else
    echo "⚠️  SwiftLint found some issues. Run 'swiftlint lint' to see details"
fi

echo ""
echo "📋 Manual Setup Instructions:"
echo "=============================="
echo ""
echo "To add SwiftLint as an Xcode build phase:"
echo ""
echo "1. Open CheerCenter.xcodeproj in Xcode"
echo "2. Select the CheerCenter target"
echo "3. Go to Build Phases tab"
echo "4. Click the '+' button and select 'New Run Script Phase'"
echo "5. Name it 'SwiftLint'"
echo "6. Add this script:"
echo ""
echo "   if which swiftlint >/dev/null; then"
echo "     swiftlint"
echo "   else"
echo "     echo \"warning: SwiftLint not installed, download from https://github.com/realm/SwiftLint\""
echo "   fi"
echo ""
echo "7. Move the SwiftLint phase to run before 'Compile Sources'"
echo "8. Build the project to test"
echo ""
echo "🎯 Alternative: Run SwiftLint manually:"
echo "   swiftlint lint                    # Check for issues"
echo "   swiftlint lint --fix             # Auto-fix issues"
echo "   swiftlint lint --reporter html   # Generate HTML report"
echo ""
echo "✨ SwiftLint setup complete!"
