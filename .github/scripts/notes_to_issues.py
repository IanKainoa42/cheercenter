#!/usr/bin/env python3
"""
Convert markdown notes to GitHub Issues for Claude Code automation.

This script parses structured markdown files and creates GitHub Issues
that Claude Code can work on automatically.
"""

import os
import sys
import json
import re
from pathlib import Path
from typing import List, Dict, Optional
import argparse


class MarkdownParser:
    """Parse markdown notes and extract task information."""

    def __init__(self, file_path: str):
        self.file_path = Path(file_path)
        self.content = self.file_path.read_text()

    def parse_tasks(self) -> List[Dict]:
        """
        Parse tasks from markdown file.

        Supports formats:
        - ## Task: Title
        - ### Priority: high|medium|low|critical
        - **Description:** text
        - **Files:** comma-separated list
        - **Subtasks:** (bullet list)
        """
        tasks = []
        current_task = None

        lines = self.content.split('\n')
        i = 0

        while i < len(lines):
            line = lines[i].strip()

            # Task header
            if line.startswith('## ') or line.startswith('### ') and 'Task:' not in line:
                # Start new task from header
                if current_task:
                    tasks.append(current_task)

                title = re.sub(r'^#+\s+', '', line)
                # Remove numbering like "1. " or "### 4."
                title = re.sub(r'^\d+\.\s+', '', title)

                current_task = {
                    'title': title,
                    'description': '',
                    'priority': 'medium',
                    'labels': ['claude-code', 'automated'],
                    'files': [],
                    'subtasks': []
                }

            # Priority field
            elif line.startswith('**Priority:**') or line.startswith('### Priority:'):
                if current_task:
                    priority = re.search(r'(critical|high|medium|low)', line, re.IGNORECASE)
                    if priority:
                        current_task['priority'] = priority.group(1).lower()
                        current_task['labels'].append(f'priority:{current_task["priority"]}')

            # Description field
            elif line.startswith('**Description:**') or line.startswith('**Problem:**'):
                if current_task:
                    desc = re.sub(r'\*\*.*?:\*\*\s*', '', line)
                    current_task['description'] = desc

            # Files field
            elif line.startswith('**Files:**') or line.startswith('**Files Affected:**'):
                if current_task:
                    files_text = re.sub(r'\*\*.*?:\*\*\s*', '', line)
                    current_task['files'] = [f.strip() for f in files_text.split(',') if f.strip()]

            # Category/Labels
            elif line.startswith('**Category:**') or line.startswith('**Impact:**'):
                if current_task:
                    label = re.sub(r'\*\*.*?:\*\*\s*', '', line).strip()
                    if label and label not in current_task['labels']:
                        current_task['labels'].append(label.lower().replace(' ', '-'))

            # Subtasks (bullet points)
            elif line.startswith('- ') or line.startswith('* '):
                if current_task:
                    subtask = re.sub(r'^[-*]\s+', '', line)
                    # Skip checkbox items that are already checked
                    if not subtask.startswith('[x]'):
                        subtask = re.sub(r'^\[[ ]\]\s*', '', subtask)
                        current_task['subtasks'].append(subtask)

            # Add to description if we're in a task but it's not a special field
            elif current_task and line and not line.startswith('#'):
                if current_task['description']:
                    current_task['description'] += '\n' + line
                else:
                    current_task['description'] = line

            i += 1

        # Add last task
        if current_task:
            tasks.append(current_task)

        return self._clean_tasks(tasks)

    def _clean_tasks(self, tasks: List[Dict]) -> List[Dict]:
        """Clean and validate parsed tasks."""
        cleaned = []
        for task in tasks:
            # Skip empty tasks
            if not task['title']:
                continue

            # Trim descriptions
            task['description'] = task['description'].strip()

            # Ensure we have at least a basic description
            if not task['description'] and task['subtasks']:
                task['description'] = f"Complete the following:\n- " + "\n- ".join(task['subtasks'])

            # Add file references to description
            if task['files']:
                task['description'] += f"\n\n**Files to modify:**\n"
                for file in task['files']:
                    task['description'] += f"- `{file}`\n"

            # Add subtasks to description
            if task['subtasks']:
                task['description'] += f"\n\n**Subtasks:**\n"
                for subtask in task['subtasks']:
                    task['description'] += f"- [ ] {subtask}\n"

            cleaned.append(task)

        return cleaned


class GitHubIssueCreator:
    """Create GitHub Issues using the GitHub CLI."""

    def __init__(self, repo: str, dry_run: bool = False):
        self.repo = repo
        self.dry_run = dry_run

    def create_issue(self, task: Dict) -> Optional[str]:
        """Create a GitHub Issue from a task dictionary."""
        import subprocess

        title = task['title']
        body = task['description']
        labels = ','.join(task['labels'])

        # Format body for GitHub
        body = self._format_body(task)

        if self.dry_run:
            print(f"\n{'='*60}")
            print(f"DRY RUN - Would create issue:")
            print(f"Title: {title}")
            print(f"Labels: {labels}")
            print(f"Body:\n{body}")
            print(f"{'='*60}\n")
            return None

        try:
            # Use GitHub CLI to create issue
            cmd = [
                'gh', 'issue', 'create',
                '--title', title,
                '--body', body,
                '--label', labels,
                '--repo', self.repo
            ]

            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                check=True
            )

            issue_url = result.stdout.strip()
            print(f"✓ Created issue: {issue_url}")
            return issue_url

        except subprocess.CalledProcessError as e:
            print(f"✗ Failed to create issue '{title}': {e.stderr}")
            return None

    def _format_body(self, task: Dict) -> str:
        """Format the issue body with Claude Code instructions."""
        body = f"{task['description']}\n\n"

        # Add priority indicator
        priority_emoji = {
            'critical': '🔴',
            'high': '🟠',
            'medium': '🟡',
            'low': '🟢'
        }
        emoji = priority_emoji.get(task['priority'], '🟡')
        body += f"\n**Priority:** {emoji} {task['priority'].upper()}\n"

        # Add Claude Code specific instructions
        body += "\n---\n\n"
        body += "**For Claude Code:**\n"
        body += "- Review the task description and files listed above\n"
        body += "- Make the necessary changes following the project's coding standards\n"
        body += "- Run tests to ensure nothing breaks\n"
        body += "- Commit changes with a clear message\n"
        body += "- Push to a feature branch and create a PR\n"

        return body

    def create_issues_from_file(self, file_path: str) -> List[str]:
        """Parse a markdown file and create issues for all tasks."""
        parser = MarkdownParser(file_path)
        tasks = parser.parse_tasks()

        if not tasks:
            print(f"No tasks found in {file_path}")
            return []

        print(f"\nFound {len(tasks)} tasks in {file_path}")
        created_issues = []

        for task in tasks:
            issue_url = self.create_issue(task)
            if issue_url:
                created_issues.append(issue_url)

        return created_issues


def main():
    parser = argparse.ArgumentParser(
        description='Convert markdown notes to GitHub Issues for Claude Code'
    )
    parser.add_argument(
        'files',
        nargs='+',
        help='Markdown files to process'
    )
    parser.add_argument(
        '--repo',
        default=None,
        help='GitHub repository (owner/repo). Defaults to current repo.'
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='Print what would be created without actually creating issues'
    )
    parser.add_argument(
        '--filter-priority',
        choices=['critical', 'high', 'medium', 'low'],
        help='Only create issues with this priority or higher'
    )

    args = parser.parse_args()

    # Get repo from environment or git remote
    repo = args.repo or os.getenv('GITHUB_REPOSITORY')
    if not repo:
        try:
            import subprocess
            result = subprocess.run(
                ['gh', 'repo', 'view', '--json', 'nameWithOwner', '-q', '.nameWithOwner'],
                capture_output=True,
                text=True,
                check=True
            )
            repo = result.stdout.strip()
        except:
            print("Error: Could not determine repository. Use --repo or set GITHUB_REPOSITORY")
            sys.exit(1)

    print(f"Repository: {repo}")

    creator = GitHubIssueCreator(repo, dry_run=args.dry_run)

    all_created = []
    for file_path in args.files:
        if not os.path.exists(file_path):
            print(f"Warning: File not found: {file_path}")
            continue

        created = creator.create_issues_from_file(file_path)
        all_created.extend(created)

    print(f"\n{'='*60}")
    print(f"Summary: Created {len(all_created)} issues")
    if all_created:
        print("\nCreated issues:")
        for url in all_created:
            print(f"  - {url}")
    print(f"{'='*60}")


if __name__ == '__main__':
    main()
