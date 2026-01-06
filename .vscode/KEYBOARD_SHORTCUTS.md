# Keyboard Shortcuts for CheerCenter Development

## Debug & Run

| Shortcut | Action |
|----------|--------|
| `F5` | Start debugging with selected configuration |
| `Shift+F5` | Stop debugging |
| `Cmd+Shift+D` | Open Run and Debug sidebar |
| `Ctrl+F5` | Run without debugging |

## Build & Tasks

| Shortcut | Action |
|----------|--------|
| `Cmd+Shift+B` | Run default build task (build-ios-simulator) |
| `Cmd+P` → type `task` → `Space` | Quick task picker |

## Quick Commands

| Shortcut | Action |
|----------|--------|
| `Cmd+Shift+P` | Command Palette (access all tasks) |
| `Cmd+P` | Quick Open (files) |
| `Cmd+Shift+M` | Show Problems panel (errors/warnings) |
| `Cmd+J` | Toggle integrated terminal |

## Navigation

| Shortcut | Action |
|----------|--------|
| `Cmd+Click` | Go to definition |
| `F12` | Go to definition |
| `Shift+F12` | Show all references |
| `Cmd+T` | Go to symbol in workspace |
| `Cmd+Shift+O` | Go to symbol in file |

## Editing

| Shortcut | Action |
|----------|--------|
| `Cmd+/` | Toggle line comment |
| `Option+Shift+F` | Format document |
| `Cmd+.` | Quick fix |

## Custom Task Shortcuts (Add these to keybindings.json)

To add custom shortcuts:
1. Open Command Palette (`Cmd+Shift+P`)
2. Type "Preferences: Open Keyboard Shortcuts (JSON)"
3. Add these:

```json
[
    {
        "key": "cmd+r",
        "command": "workbench.action.tasks.runTask",
        "args": "build-ios-simulator"
    },
    {
        "key": "cmd+shift+r",
        "command": "workbench.action.tasks.runTask",
        "args": "run-tests"
    },
    {
        "key": "cmd+shift+k",
        "command": "workbench.action.tasks.runTask",
        "args": "clean-and-build"
    },
    {
        "key": "cmd+shift+l",
        "command": "workbench.action.tasks.runTask",
        "args": "run-swiftlint"
    }
]
```

This gives you:
- `Cmd+R` - Quick build
- `Cmd+Shift+R` - Run tests
- `Cmd+Shift+K` - Clean & rebuild
- `Cmd+Shift+L` - Run SwiftLint
