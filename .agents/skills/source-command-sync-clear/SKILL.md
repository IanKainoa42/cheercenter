---
name: "source-command-sync-clear"
description: "Post progress update to Linear, then compact context"
---

# source-command-sync-clear

Use this skill when the user asks to run the migrated source command `sync-clear`.

## Command Template

## Your Task

You are about to sync the current conversation's progress to Linear and then clear context. Follow these steps exactly:

### Step 1: Identify the Linear Project

Determine which Linear project matches the current working directory:

| Directory contains | Linear Project Name |
|---|---|
| `CheerCenter` | CheerCenter |
| `formation-flow` | FormationFlow |

If none match, search Linear projects with `list_projects` using the repo/directory name as a query. If still no match, ask the user which project to update.

### Step 2: Summarize Progress

Review the full conversation and produce a concise progress summary covering:

- **What was done** (features built, bugs fixed, refactors completed)
- **Key decisions made** (architecture choices, trade-offs)
- **Current state** (does it build? any known issues?)
- **What's next** (unfinished work, next steps if any)

Keep it tight -- bullet points, no fluff. This is an engineering log, not a report.

### Step 3: Post to Linear

Use `mcp__claude_ai_Linear__save_status_update` with:
- `type`: "project"
- `project`: the matched project name from Step 1
- `health`: "onTrack" (unless there are known blockers, then "atRisk")
- `body`: the summary from Step 2, formatted as Markdown

### Step 4: Confirm and Clear

After posting, output a short confirmation message showing:
- The project updated
- A one-line summary of what was posted

Then tell the user: "Run `/compact` or `/clear` to reset context."
