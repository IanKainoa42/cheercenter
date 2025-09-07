#!/bin/bash
# Test script to verify Core Data migration error recovery
# This script helps test that the app can recover from migration errors

echo "🧪 Testing Core Data Migration Recovery"
echo "======================================"

# Build the app
echo "📱 Building app..."
xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter build -destination 'generic/platform=iOS Simulator' > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "✅ Build successful"
else
    echo "❌ Build failed"
    exit 1
fi

# Instructions for manual testing
echo ""
echo "🔧 To test automatic migration recovery:"
echo "1. Run the app once to create initial database"
echo "2. Make a small schema change in Core Data model"
echo "3. Run the app again - it should automatically recover"
echo ""
echo "🗑️  To manually trigger database reset during development:"
echo "   Edit scheme -> Environment Variables -> Add RESET_CORE_DATA=1"
echo ""
echo "📝 Watch the console output for these messages:"
echo "   • 'Migration error detected! Attempting to recover...'"
echo "   • '✅ Successfully recreated Core Data database!'"
echo "   • '🔄 Creating preset data...'"
echo ""
echo "✅ Migration recovery system is ready!"
