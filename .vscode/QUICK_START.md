# Quick Start Guide - CheerCenter Debug Configurations

## TL;DR - Fastest Way to Build

### Option 1: Quick Build (Recommended for checking errors)
1. Press `Cmd+Shift+D`
2. Select **"⚡ Quick Build (No Launch)"**
3. Press `F5`

This just builds the project and shows any errors. No waiting, no simulator launching.

### Option 2: Just Use Xcode (Recommended for running the app)
1. Press `Cmd+Shift+D`
2. Select **"📱 Open in Xcode"**
3. Press `F5`
4. In Xcode, press `Cmd+R` to build and run

Xcode is still the best way to actually run and debug iOS apps!

---

## Understanding "Waiting for preLaunchTask"

When you see this message, it means VS Code is building your project before launching. This is **normal** and expected.

### What's Happening:
1. VS Code runs `xcodebuild` to compile your app
2. This takes 30 seconds to 2 minutes on first build
3. Subsequent builds are much faster (5-30 seconds)
4. The terminal shows build progress

### While It's Building:
- ✅ Watch the terminal for build progress
- ✅ Look for errors in red
- ✅ Click on errors to jump to the file
- ❌ Don't press F5 again (it won't speed it up)

---

## Configuration Descriptions

### ⚡ Quick Build (No Launch) ⭐ **Fastest**
**Use when:** Checking for syntax errors, SwiftLint issues, or compile problems
- Just builds, doesn't launch
- Finishes immediately after build
- Perfect for quick checks
- **Typical time:** 30-60 seconds (first build), 5-15 seconds (incremental)

### ▶️ Build & Run iOS Simulator
**Use when:** Actually testing the app in simulator
- Builds the app
- Boots iPhone 16 simulator (if needed)
- Installs the app
- Launches the app
- **Typical time:** 1-3 minutes (includes simulator boot + build)
- **Note:** May show "waiting for preLaunchTask" for a while - this is normal!

### 🔨 Build Only (Check for Errors)
**Use when:** You want to build but not launch
- Same as Quick Build
- Shows build output
- Stops after successful build

### 🐛 Debug Build Failure (Verbose)
**Use when:** Build is failing and you need details
- Cleans everything first
- Shows ALL build output (very verbose)
- Saves output to `build-output.log`
- Helps diagnose mysterious errors
- **Typical time:** 2-4 minutes (clean build)

### 🧪 Run Tests
**Use when:** Running unit tests
- Builds for testing
- Runs all CheerCenterTests
- Shows pass/fail in terminal
- **Typical time:** 1-2 minutes

### 🧹 Clean & Rebuild
**Use when:** Build cache seems corrupted
- Deletes all build artifacts
- Rebuilds from scratch
- Fixes weird "it works in Xcode but not here" issues
- **Typical time:** 2-4 minutes

### 📱 Open in Xcode ⭐ **Best for actually running the app**
**Use when:** You want to run/debug the app properly
- Opens project in Xcode
- Use Xcode's built-in build and run (`Cmd+R`)
- Full debugging features
- Better simulator control

---

## Troubleshooting

### "Still waiting for preLaunchTask after 5 minutes"

**The build might have failed.** Look at the terminal output:

1. **Check for errors in terminal** (look for red text or "error:")
2. **Common issues:**
   - SwiftLint errors - Fix the linting issues or run `swiftlint --fix`
   - Missing files - File was deleted but still referenced in project
   - Syntax errors - Fix the Swift code errors

3. **Try this:**
   ```bash
   # From terminal
   xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 16' build
   ```
   This will show you exactly what's wrong.

### "Build succeeds but simulator doesn't launch"

This is **normal for VS Code iOS development**. The LLDB debugger has limited iOS simulator support.

**Solutions:**
1. **Use "📱 Open in Xcode"** configuration instead
2. **Or manually:** After build completes, open Simulator.app and run the app from there
3. **Or use:** "⚡ Quick Build" just to check for errors

### "I just want to check if my code compiles"

Use **"⚡ Quick Build (No Launch)"** - fastest option, no simulator needed!

---

## Keyboard Shortcuts

| Action | Shortcut |
|--------|----------|
| Open Run/Debug | `Cmd+Shift+D` |
| Start selected config | `F5` |
| Quick build | `Cmd+Shift+B` |
| Open terminal | `Cmd+J` |
| Show problems | `Cmd+Shift+M` |

---

## Pro Tips

### For Quick Error Checking:
1. Use **"⚡ Quick Build"**
2. Press `Cmd+Shift+M` to see Problems panel
3. Click errors to jump to code
4. Fix and press `Cmd+Shift+B` to rebuild

### For Actually Running the App:
1. Use **"📱 Open in Xcode"**
2. In Xcode: `Cmd+R` to run
3. Or just: `open CheerCenter.xcodeproj` from terminal

### For Debugging Build Failures:
1. Use **"🐛 Debug Build Failure"**
2. Wait for complete output
3. Search `build-output.log` for errors
4. Or grep: `cat build-output.log | grep -i error`

---

## Remember

- **VS Code is great for:** Editing code, quick builds, checking errors
- **Xcode is better for:** Actually running the app, debugging, UI work
- **Use both!** Edit in VS Code, run in Xcode

The configurations are designed to help you **catch errors quickly** without leaving VS Code, not to replace Xcode entirely.
