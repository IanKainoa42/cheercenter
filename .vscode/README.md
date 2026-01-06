# VS Code / Cursor Debug & Run Configurations

This directory contains launch configurations and tasks for building and debugging CheerCenter in VS Code or Cursor.

## 🚀 Quick Start

**New here? Read `QUICK_START.md` first!**

### Running the App

1. Press `Cmd+Shift+D` (or click the Run icon in the sidebar)
2. Select a configuration from the dropdown
3. Press `F5` or click the green play button

**Note:** The first build takes 1-3 minutes. You'll see "waiting for preLaunchTask" - this is normal!

### Available Configurations

#### ⚡ Quick Build (No Launch) ⭐ **Recommended for quick checks**
**Fastest option** - Just builds the app without launching. Perfect for:
- Checking for syntax/compile errors
- Verifying SwiftLint compliance
- Quick feedback while coding
- No simulator needed!

#### ▶️ Build & Run iOS Simulator
Builds the app and launches it in iPhone 17 simulator.
- Boots the simulator if needed
- Installs the app
- Launches the app automatically
- **Takes 1-3 minutes on first run** (normal!)

#### 🔨 Build Only (Check for Errors)
Just builds the app without running it. Use this to:
- Check for compilation errors
- Verify SwiftLint compliance
- Quick syntax checking

#### 🐛 Debug Build Failure (Verbose)
**Use this when builds fail!** This configuration:
- Cleans the build folder first
- Shows ALL build output with `-verbose` flag
- Shows build settings with `-showBuildSettings`
- Saves output to `build-output.log` for detailed inspection
- Helps diagnose mysterious build failures

#### 🧪 Run Tests
Runs all unit tests in the CheerCenterTests target.
- Useful for TDD workflow
- Shows test results in Problems panel

#### 🧹 Clean & Rebuild
Performs a clean build:
1. Cleans derived data
2. Rebuilds from scratch
- Use when build cache seems corrupted

#### 📱 Open in Xcode
Opens the project in Xcode. Use when you need:
- Interface Builder
- Asset catalog editing
- Advanced debugging features

---

## 🛠️ Available Tasks

Tasks can be run via:
- Command Palette (`Cmd+Shift+P`) → "Tasks: Run Task"
- Terminal menu → "Run Task..."

### Build Tasks

- **build-ios-simulator** - Standard build for iPhone 17 simulator (default build task: `Cmd+Shift+B`)
- **build-for-device** - Build for physical iOS devices
- **build-and-install-simulator** - Build + install + launch in simulator
- **clean-build** - Clean build artifacts
- **clean-and-build** - Clean then rebuild from scratch

### Debug Tasks

- **debug-build-verbose** - Verbose build with full output saved to `build-output.log`
- **check-build-settings** - Show all Xcode build settings
- **show-simulators** - List all available iOS simulators

### Test Tasks

- **run-tests** - Run all unit tests (default test task)

### Code Quality Tasks

- **run-swiftlint** - Run SwiftLint and show warnings/errors
- **swiftlint-fix** - Auto-fix SwiftLint violations

### Simulator Tasks

- **boot-simulator** - Boot iPhone 17 simulator
- **reset-simulator** - Reset all simulators (erases data)

### Utility Tasks

- **open-xcode** - Open project in Xcode

---

## 🐛 Debugging Build Failures

When your build fails and you're not sure why:

1. **Use "🐛 Debug Build Failure (Verbose)" configuration**
   - This will clean, rebuild with verbose output
   - Output is saved to `build-output.log`

2. **Check the build log**
   ```bash
   cat build-output.log | grep -i error
   ```

3. **Common issues:**
   - **SwiftLint errors**: Run `swiftlint-fix` task or manually fix
   - **Missing dependencies**: Check if Xcode command line tools are installed
   - **Simulator issues**: Try `reset-simulator` task
   - **Derived data corruption**: Use "🧹 Clean & Rebuild"

4. **Check build settings**
   - Run `check-build-settings` task
   - Look for unexpected paths or configuration issues

---

## ⚙️ Configuration Details

### Simulator Configuration

By default, all configurations use **iPhone 17** simulator. To change:

1. Run `show-simulators` task to see available devices
2. Edit `.vscode/tasks.json`
3. Replace `iPhone 17` with your preferred device

### Build Output Location

Builds are placed in `build/Debug-iphonesimulator/` (gitignored).

This keeps build artifacts separate from Xcode's derived data.

---

## 💡 Tips

### Keyboard Shortcuts

- `F5` - Start debugging (with selected configuration)
- `Shift+F5` - Stop debugging
- `Cmd+Shift+B` - Run default build task
- `Cmd+Shift+D` - Open Run and Debug sidebar

### Terminal Access

All tasks run in the integrated terminal, so you can:
- See real-time build output
- Copy error messages
- Scroll through logs
- Run follow-up commands

### Problem Matchers

Errors and warnings are automatically parsed and shown in:
- Problems panel (`Cmd+Shift+M`)
- Editor inline (red squiggles)
- File explorer (decorations)

Click on any error to jump directly to the source location.

---

## 🔧 Troubleshooting

### "lldb" errors when launching

This is normal for iOS simulator debugging in VS Code. The configurations are primarily for **building** the app. The simulator will still launch correctly.

### Simulator doesn't open

1. Run `show-simulators` task
2. Check if iPhone 17 exists
3. If not, either:
   - Create it in Xcode (Window → Devices and Simulators)
   - Or change configurations to use a different simulator

### Build takes too long

- First build is always slow (compiling everything)
- Subsequent builds should be faster (incremental)
- Use "🔨 Build Only" for quick syntax checks

### Want to use a different simulator?

Edit `tasks.json` and replace all instances of:
```json
"platform=iOS Simulator,name=iPhone 17"
```

With your preferred device, e.g.:
```json
"platform=iOS Simulator,name=iPhone 14 Pro"
```

---

## 📝 Notes

- These configurations use `xcodebuild` command-line tools
- Full Xcode debugging features require opening in Xcode
- SwiftLint must be installed (`brew install swiftlint`)
- Configurations are optimized for the CheerCenter project structure

---

## 🆘 Still Having Issues?

1. Try opening in Xcode first to ensure project builds there
2. Check Xcode Command Line Tools: `xcode-select --install`
3. Verify SwiftLint: `which swiftlint`
4. Clean Xcode derived data: `rm -rf ~/Library/Developer/Xcode/DerivedData/*`
5. Reset simulator: Run `reset-simulator` task
