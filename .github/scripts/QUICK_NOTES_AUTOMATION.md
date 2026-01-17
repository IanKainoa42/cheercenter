# Quick Notes to GitHub Issues Automation

Automatically convert handwritten iPad Quick Notes into GitHub Issues for Claude Code to handle.

## 🎯 What This Does

When you're debugging on your iPad and find a bug or have an idea:

1. **Swipe from bottom-right corner** to create a Quick Note with Apple Pencil
2. **Write the bug/idea** details in your own handwriting
3. **Every hour** (automatically):
   - System exports your Quick Notes
   - Apple's OCR converts handwriting to text
   - **Intelligent routing** determines which GitHub repo it belongs to
   - GitHub issues are created automatically with proper labels
   - Notes are marked as processed
4. **Claude Code / Jules** picks up the issues and handles them

## 🚀 **NEW:** Multi-Repo Intelligent Routing

The system can now route notes to different repos automatically! See **[REPO_ROUTING.md](REPO_ROUTING.md)** for complete guide.

**Quick examples:**
- `@owner/repo` - Explicit repo (100% confidence)
- `#projectname` - Use hashtag (95% confidence)
- Keywords in note - Auto-detects project (60%+ confidence)
- No match - Goes to inbox repo for triage (50% confidence)

## 📋 Prerequisites

Before installing, ensure you have:

- **macOS** (required for Apple Notes integration)
- **Python 3** - Check with: `python3 --version`
- **GitHub CLI** - Install with: `brew install gh`
  - Authenticate with: `gh auth login`
- **iCloud** - Quick Notes sync between iPad and Mac
- **Apple Notes** - Ensure Quick Notes feature is enabled

## 🚀 Installation

### ⚡ **NEW: One-Command Install (Recommended)**

```bash
# From anywhere - finds cheercenter automatically!
/path/to/cheercenter/.github/scripts/quickstart.sh

# Or if you're already in the cheercenter directory:
./.github/scripts/quickstart.sh
```

**What it does automatically:**
- ✓ Finds cheercenter repo (no need to cd!)
- ✓ Checks & installs prerequisites (Python, gh CLI)
- ✓ Auto-discovers all your GitHub repos
- ✓ Generates smart configuration
- ✓ Tests routing before installing
- ✓ Installs hourly automation
- ✓ Creates convenient shell aliases

**Interactive & friendly** - guides you through each step!

---

### Alternative: Step-by-Step Install

If you prefer more control:

```bash
cd /path/to/cheercenter
./.github/scripts/install_quick_notes_automation.sh
```

This will:
- ✓ Check all prerequisites
- ✓ Set up the automation scripts
- ✓ Install an hourly background service
- ✓ Run an initial test

### Manual Install

If you want full manual control:

```bash
# 1. Make scripts executable
chmod +x .github/scripts/export_quick_notes.applescript
chmod +x .github/scripts/quick_notes_to_issues.py
chmod +x .github/scripts/sync_quick_notes.sh

# 2. Create cache directory
mkdir -p ~/.claude-notes-cache

# 3. Copy launch agent (edit paths first!)
cp .github/scripts/com.cheercenter.quicknotes.plist ~/Library/LaunchAgents/
# Edit the plist file to set correct paths
nano ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist

# 4. Load the launch agent
launchctl load ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
```

## 📱 iPad Workflow

### Creating Quick Notes on iPad

1. **Enable Quick Notes**:
   - Settings → Notes → Access Notes from Lock Screen → ON
   - Settings → Apple Pencil → "Show Quick Note" when swiping from corner

2. **When you find a bug while debugging**:
   - Swipe from bottom-right corner with Apple Pencil
   - Write the bug details (handwritten)
   - Include:
     - What's broken
     - Where you found it (which screen/feature)
     - Keywords like "critical", "urgent", or component names

3. **That's it!** The automation handles the rest.

### Tips for Better Bug Notes

To help the system create better GitHub issues:

- **Be specific**: "Scoring button crashes on TeamView" is better than "button broken"
- **Use keywords**: Include words like "bug", "crash", "ui", "performance"
- **Mention priority**: Use words like "critical", "urgent", "minor"
- **Note the component**: Mention "routine", "athlete", "scoring", "stunt" etc.
- **Add hashtags**: `#ui #scoring #critical` will become labels

### Example Quick Note

```
Bug in scoring screen
Tap "Calculate Score" button → app crashes
Happens when routine has no skills
#critical #scoring
```

This creates a GitHub issue with:
- Title: "[iPad Bug] Bug in scoring screen"
- Priority: high (because of "crash" and #critical)
- Labels: bug, from-quick-notes, critical, scoring
- Full description with all details

## 🔧 Usage & Management

### Testing the Automation

Run a manual sync anytime:

```bash
./.github/scripts/sync_quick_notes.sh
```

### Viewing Logs

```bash
# View sync log
tail -f ~/.claude-notes-cache/sync.log

# View system logs
tail -f ~/.claude-notes-cache/quicknotes-stdout.log
tail -f ~/.claude-notes-cache/quicknotes-stderr.log
```

### Checking Status

```bash
# Check if the service is running
launchctl list | grep cheercenter

# Should show: com.cheercenter.quicknotes
```

### Controlling the Service

```bash
# Stop the hourly automation
launchctl unload ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist

# Start it again
launchctl load ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist

# Restart the service
launchctl unload ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
launchctl load ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
```

### Adjusting Sync Frequency

Default is hourly (3600 seconds). To change:

1. Edit the plist file:
   ```bash
   nano ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
   ```

2. Change `<integer>3600</integer>` to:
   - 1800 = every 30 minutes
   - 7200 = every 2 hours
   - 900 = every 15 minutes

3. Reload:
   ```bash
   launchctl unload ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
   launchctl load ~/Library/LaunchAgents/com.cheercenter.quicknotes.plist
   ```

## 🔍 How It Works

### Architecture

```
┌─────────────────┐
│  iPad (Pencil)  │  ← You write bug notes here
└────────┬────────┘
         │ iCloud Sync
         ▼
┌─────────────────┐
│ Mac Apple Notes │
└────────┬────────┘
         │ Hourly check (launchd)
         ▼
┌─────────────────────────────────────┐
│  export_quick_notes.applescript     │  ← Exports notes, converts handwriting
└────────┬────────────────────────────┘
         │ Creates JSON files
         ▼
┌─────────────────────────────────────┐
│  quick_notes_to_issues.py           │  ← Parses text, creates issues
└────────┬────────────────────────────┘
         │ Uses GitHub CLI (gh)
         ▼
┌─────────────────┐
│  GitHub Issues  │  ← Claude Code picks up from here
└─────────────────┘
```

### Components

1. **export_quick_notes.applescript**
   - Accesses Apple Notes app
   - Finds Quick Notes folder
   - Exports note content (OCR happens automatically)
   - Saves to JSON files in cache
   - Marks notes as processed

2. **quick_notes_to_issues.py**
   - Reads JSON files from cache
   - Parses text for bug information
   - Detects priority, component, labels
   - Creates GitHub issues via `gh` CLI
   - Cleans up processed files

3. **sync_quick_notes.sh**
   - Orchestrates the whole process
   - Logging and error handling
   - Called by launchd hourly

4. **com.cheercenter.quicknotes.plist**
   - macOS launch agent configuration
   - Runs sync script every hour
   - Manages logs and environment

### Data Flow

```
Quick Note → OCR → JSON → Parser → GitHub Issue → Claude Code
```

## 🛠️ Troubleshooting

### No issues are being created

1. **Check if notes are syncing**:
   - Open Notes on Mac
   - Verify Quick Notes appear
   - Wait a few minutes for iCloud sync

2. **Check the logs**:
   ```bash
   tail -f ~/.claude-notes-cache/sync.log
   ```

3. **Test manually**:
   ```bash
   ./.github/scripts/sync_quick_notes.sh
   ```

4. **Verify GitHub auth**:
   ```bash
   gh auth status
   ```

### Notes are processed but no text

This happens if Apple hasn't finished OCR:

- Wait a few minutes after writing
- OCR processes in background
- Longer notes take longer to process

### Permission errors

If you get permission errors:

```bash
# Grant Notes access
# System Settings → Privacy & Security → Automation
# Allow Terminal/Script Editor to control Notes

# Or run with elevated permissions
sudo ./.github/scripts/install_quick_notes_automation.sh
```

### Duplicate issues

The system marks processed notes to avoid duplicates. If you get duplicates:

```bash
# Clear processed notes list
rm ~/.claude-notes-cache/processed_notes.txt
```

## 🔐 Privacy & Security

- **Local processing**: All OCR happens on your Mac via Apple Notes
- **No cloud AI**: Doesn't use external OCR services
- **GitHub only**: Issues only go to your GitHub repos
- **Cache cleanup**: Processed notes are deleted from cache
- **Original notes**: Marked with `#processed-by-claude` tag but not deleted

## 📝 Multiple Repositories

To use with multiple repos:

1. **Create separate installations**:
   ```bash
   # For each repo
   cd /path/to/repo1
   ./.github/scripts/install_quick_notes_automation.sh
   ```

2. **Or modify notes to specify repo**:
   Include repo name in note: `@owner/repo-name`
   (Requires custom modification of parser script)

## 🎨 Customization

### Custom Label Detection

Edit `quick_notes_to_issues.py`, function `_extract_component()`:

```python
components = {
    'my-feature': ['keyword1', 'keyword2'],
    # Add your own mappings
}
```

### Custom Priority Detection

Edit `_extract_priority()`:

```python
if any(word in body_lower for word in ['your', 'keywords']):
    return 'high'
```

### Custom Issue Template

Edit `_format_body()` in `GitHubIssueCreator` class.

## 📚 Additional Resources

- [GitHub CLI Documentation](https://cli.github.com/manual/)
- [Apple Notes AppleScript Dictionary](https://developer.apple.com/library/archive/documentation/AppleScript/Conceptual/AppleScriptLangGuide/)
- [launchd Plist Format](https://www.launchd.info/)

## 🐛 Reporting Issues

If you encounter problems with the automation itself:

1. Check logs first
2. Test manually
3. Create a GitHub issue with:
   - Error messages from logs
   - macOS version
   - Python version (`python3 --version`)
   - GitHub CLI version (`gh --version`)

## 📄 License

Part of the CheerCenter project.

---

**Happy bug hunting! 🐛→📝→🤖→✅**
