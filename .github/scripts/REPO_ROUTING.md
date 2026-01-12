# Multi-Repo Intelligent Routing

When you have multiple GitHub repositories or write random ideas in Quick Notes, the system needs to know where to create the issue. This document explains how repo routing works.

## 🎯 How It Works

The system uses **4 levels of routing** (in priority order):

1. **Explicit @mentions** - Highest priority, 100% confidence
2. **Hashtags/Aliases** - High priority, 95% confidence
3. **Keyword Matching** - Medium priority, varies by keywords found
4. **Inbox Fallback** - Low priority, 50% confidence

## 📝 Configuration File

Edit `.github/scripts/repos_config.json` to configure your repos:

```json
{
  "repos": {
    "project-name": {
      "owner": "YourGitHubUsername",
      "name": "repo-name",
      "keywords": ["keyword1", "keyword2", "specific terms"],
      "aliases": ["short", "alias"]
    }
  },
  "inbox": {
    "owner": "YourGitHubUsername",
    "name": "ideas-inbox",
    "description": "Default repo for random ideas"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.6
  }
}
```

## 📌 Routing Methods

### 1. Explicit @mention (100% confidence)

The most reliable way - explicitly state the repo in your note:

```
Bug in payment processing
@myusername/finance-app

The checkout flow crashes when...
```

✅ **Will route to:** `myusername/finance-app`
📊 **Confidence:** 100%
🏷️ **Labels:** Determined by content, no `auto-routed` or `needs-triage`

---

### 2. Hashtag/Alias (95% confidence)

Use a hashtag or bracket notation with the repo name or alias:

```
#cheercenter
Bug in the routine scoring screen

The deduction calculator is wrong
```

Or with brackets at the start:

```
[cc] Add video attachment feature

Users want to upload videos of routines
```

✅ **Will route to:** `IanKainoa42/cheercenter` (if configured with alias "cc")
📊 **Confidence:** 95%
🏷️ **Labels:** Includes `auto-routed`

---

### 3. Keyword Matching (60-100% confidence)

The system analyzes your note content for project-specific keywords:

```
Routine scoring is broken
Athletes can't be assigned to stunts
The pyramid builder crashes
```

**How it works:**
- Counts how many configured keywords appear in your note
- Calculates confidence = (matches / total keywords)
- Boosts confidence if multiple keywords match
- Only routes if confidence ≥ threshold (default 60%)

**Example:**

If `cheercenter` is configured with keywords: `["cheerleading", "routine", "stunt", "athlete", "scoring"]`

And your note says: *"The routine scoring is broken for stunts"*

- Matches: routine, scoring, stunts (3 keywords)
- Confidence: ~60% → Routes to cheercenter
- Label: `auto-routed`

✅ **Will route to:** `IanKainoa42/cheercenter`
📊 **Confidence:** 60% (varies by keywords)
🏷️ **Labels:** Includes `auto-routed`

---

### 4. Inbox Fallback (50% confidence)

If no match found, routes to your "inbox" repo for triage:

```
Random idea for a new app

What if we built a habit tracker
with AI suggestions?
```

✅ **Will route to:** Configured inbox repo
📊 **Confidence:** 50%
🏷️ **Labels:** Includes `needs-triage`

**Inbox Purpose:**
- Catch random ideas that don't belong to existing projects
- Place for you to manually triage and move issues
- Or use a dedicated "ideas" repository

---

## ⚙️ Configuration Examples

### Single Project Setup

If you only work on one project, minimal config:

```json
{
  "repos": {
    "myproject": {
      "owner": "myusername",
      "name": "myproject",
      "keywords": ["app", "feature", "bug"],
      "aliases": ["mp"]
    }
  },
  "inbox": {
    "owner": "myusername",
    "name": "myproject",
    "description": "Everything goes to the same repo"
  },
  "routing": {
    "default_to_inbox": true
  }
}
```

**Result:** All notes go to `myusername/myproject`

---

### Multi-Project Setup

For multiple active projects:

```json
{
  "repos": {
    "cheercenter": {
      "owner": "IanKainoa42",
      "name": "cheercenter",
      "keywords": [
        "cheercenter", "cheerleading", "routine", "stunt",
        "athlete", "scoring", "pyramid", "basket toss",
        "ios app", "swiftui"
      ],
      "aliases": ["cc", "cheer"]
    },
    "fitness-tracker": {
      "owner": "IanKainoa42",
      "name": "fitness-app",
      "keywords": [
        "fitness", "workout", "exercise", "gym",
        "calories", "health", "training"
      ],
      "aliases": ["fit", "health"]
    },
    "website": {
      "owner": "IanKainoa42",
      "name": "portfolio-site",
      "keywords": [
        "website", "portfolio", "blog", "nextjs",
        "react", "frontend"
      ],
      "aliases": ["web", "site"]
    }
  },
  "inbox": {
    "owner": "IanKainoa42",
    "name": "ideas-inbox",
    "description": "For random ideas that don't fit existing projects"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.6
  }
}
```

---

### Dedicated Ideas Repo

Have a separate repo for random ideas:

```json
{
  "repos": {
    "main-project": {
      "owner": "myusername",
      "name": "main-app",
      "keywords": ["specific", "project", "terms"],
      "aliases": ["main"]
    }
  },
  "inbox": {
    "owner": "myusername",
    "name": "brainstorm",
    "description": "Random ideas and future projects"
  },
  "routing": {
    "default_to_inbox": true,
    "confidence_threshold": 0.7
  }
}
```

**Result:**
- Clear project bugs → `main-app`
- Random ideas → `brainstorm`
- Ambiguous notes (< 70% confidence) → `brainstorm`

---

## 🎨 Quick Note Examples

### Example 1: Clear Project Bug

```
Scoring screen crashes
#cheercenter

When I tap "Calculate Score"
the app crashes if routine has no skills
```

**Routing:**
- Method: Hashtag (#cheercenter)
- Repo: `IanKainoa42/cheercenter`
- Confidence: 95%
- Labels: `bug`, `from-quick-notes`, `auto-routed`, `component:scoring`

---

### Example 2: Multi-Keyword Match

```
Athletes can't be assigned to pyramid stunts

The stunt group builder doesn't show
flyer positions for pyramid attempts
```

**Routing:**
- Method: Keyword matching (athletes, pyramid, stunts, stunt, flyer, positions)
- Repo: `IanKainoa42/cheercenter`
- Confidence: ~85% (6 keyword matches)
- Labels: `bug`, `from-quick-notes`, `auto-routed`, `component:stunt`

---

### Example 3: Random Idea

```
Idea for a new meal planning app

What if we had an app that
suggests recipes based on what's
in your fridge?
```

**Routing:**
- Method: Inbox fallback (no keywords match)
- Repo: `IanKainoa42/ideas-inbox`
- Confidence: 50%
- Labels: `idea`, `from-quick-notes`, `needs-triage`

---

### Example 4: Explicit Repo

```
@IanKainoa42/fitness-app

Add Apple Health integration

Users want to sync their workouts
```

**Routing:**
- Method: Explicit @mention
- Repo: `IanKainoa42/fitness-app`
- Confidence: 100%
- Labels: `enhancement`, `idea`, `from-quick-notes`

---

## 🔧 Advanced Configuration

### Adjusting Confidence Threshold

Lower threshold = more auto-routing (may misroute):
```json
"routing": {
  "confidence_threshold": 0.4
}
```

Higher threshold = safer routing (more goes to inbox):
```json
"routing": {
  "confidence_threshold": 0.8
}
```

**Recommended:** 0.6 (default)

---

### Disable Inbox Fallback

Require explicit routing or keywords:

```json
"routing": {
  "default_to_inbox": false,
  "require_explicit_repo": true
}
```

**Warning:** Notes without matches will be skipped!

---

### Adding Keywords

**Good keywords:**
- Project-specific terms
- Feature names unique to that project
- Technology stack (if project-specific)
- Domain terminology

**Bad keywords:**
- Generic terms ("bug", "fix", "app")
- Common words ("user", "feature")
- Too broad terms

**Example - CheerCenter keywords:**
```json
"keywords": [
  "cheerleading",      // Domain-specific
  "routine",          // Feature
  "stunt",            // Feature
  "pyramid",          // Specific feature type
  "basket toss",      // Very specific
  "scoring",          // Feature
  "athlete",          // Domain term
  "swiftui"           // Tech (if only this project uses it)
]
```

---

## 📊 Routing Transparency

All issues include routing metadata:

**Issue Body:**
```
> **Routing:** keyword match (75% confidence)

---
🤖 Automated Issue from Quick Notes
```

**Labels:**
- `auto-routed` - Routed by keyword/hashtag (not explicit)
- `needs-triage` - Low confidence, may be wrong repo

This helps you identify and fix mis-routed issues.

---

## 🛠️ Testing Your Configuration

Test without creating issues:

```bash
# Dry run - see where notes would route
./.github/scripts/quick_notes_to_issues.py --dry-run
```

Output shows:
```
DRY RUN - Would create issue:
Title: [iPad Bug] Scoring screen crashes
Repo: IanKainoa42/cheercenter (keyword match (75%), confidence: 75%)
Labels: bug, from-quick-notes, auto-routed
```

---

## 💡 Best Practices

1. **Start simple** - Configure your main project(s) first
2. **Use explicit routing** - When uncertain, use @mentions
3. **Review auto-routed issues** - Check issues with `auto-routed` label
4. **Refine keywords** - Add keywords when you notice misrouting
5. **Keep inbox clean** - Periodically triage `needs-triage` issues
6. **Use aliases** - Short hashtags are faster to write on iPad

---

## 🐛 Troubleshooting

### Issue went to wrong repo

1. Check what keywords triggered it (routing metadata in issue)
2. Add more specific keywords to correct repo config
3. Adjust confidence threshold if needed

### All issues going to inbox

1. Check if your keywords are too specific
2. Lower confidence threshold
3. Use hashtags/aliases for reliability

### Can't find repos_config.json

Script looks in `.github/scripts/repos_config.json` by default.
Specify custom path:

```bash
./.github/scripts/quick_notes_to_issues.py --config /path/to/config.json
```

---

## 📚 Next Steps

1. Edit `.github/scripts/repos_config.json` with your repos
2. Run a dry-run test with sample notes
3. Adjust keywords and thresholds
4. Enable automation and monitor for a few days
5. Refine configuration based on results

Happy note-taking! 📝→🤖→✅
