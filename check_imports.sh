#!/bin/bash

# Script to check for import issues after reorganization
# This script identifies files that may need import statement updates

echo "🔍 Checking for potential import issues after reorganization..."

# Find all Swift files
find CheerCenter -name "*.swift" -type f | while read file; do
    echo "📄 Checking: $file"
    
    # Check for imports that might be affected
    if grep -q "import.*CheerCenter" "$file"; then
        echo "  ⚠️  Contains 'import CheerCenter' - may need updating"
    fi
    
    # Check for relative imports that might be broken
    if grep -q "import.*\.\./" "$file"; then
        echo "  ⚠️  Contains relative import - may need updating"
    fi
    
    # Check for specific patterns that commonly need updating
    if grep -q "import.*Utils" "$file"; then
        echo "  ⚠️  References Utils - may need updating to Core/Utilities"
    fi
    
    if grep -q "import.*Services" "$file"; then
        echo "  ⚠️  References Services - may need updating to Core/Services"
    fi
    
    if grep -q "import.*Models" "$file"; then
        echo "  ⚠️  References Models - may need updating to Core/Data/Models"
    fi
    
    if grep -q "import.*Data" "$file"; then
        echo "  ⚠️  References Data - may need updating to Core/Data or Features/*/Data"
    fi
    
    if grep -q "import.*ViewModels" "$file"; then
        echo "  ⚠️  References ViewModels - may need updating to Features/*/ViewModels or Shared"
    fi
    
    if grep -q "import.*Views" "$file"; then
        echo "  ⚠️  References Views - may need updating to Features/*/Views"
    fi
done

echo ""
echo "✅ Import check completed!"
echo ""
echo "📋 Next steps:"
echo "1. Open the project in Xcode"
echo "2. Let Xcode attempt to fix import issues automatically"
echo "3. Manually review and fix any remaining issues"
echo "4. Test compilation"
echo "5. Run the app to ensure everything works"
