#!/usr/bin/env python3
"""
Process Quick Notes exports and create GitHub Issues for Claude Code.
Designed for handwritten iPad notes about bugs/issues.
"""

import os
import sys
import json
import re
import subprocess
from pathlib import Path
from datetime import datetime
from typing import List, Dict, Optional
import html


class QuickNoteParser:
    """Parse Quick Notes text and extract bug information."""

    def __init__(self, note_data: Dict):
        self.note_id = note_data.get('id', '')
        self.name = note_data.get('name', 'Untitled Note')
        self.body = self._clean_html(note_data.get('body', ''))
        self.created = note_data.get('created', '')
        self.modified = note_data.get('modified', '')
        self.folder = note_data.get('folder', '')

    def _clean_html(self, text: str) -> str:
        """Remove HTML tags and convert to plain text."""
        # Remove HTML tags
        text = re.sub(r'<[^>]+>', ' ', text)
        # Decode HTML entities
        text = html.unescape(text)
        # Remove multiple spaces
        text = re.sub(r'\s+', ' ', text)
        # Remove processed marker
        text = re.sub(r'#processed-by-claude', '', text)
        return text.strip()

    def parse_as_bug_report(self) -> Optional[Dict]:
        """
        Parse the note as a bug report.
        Returns a dict with title, description, labels, etc.
        """
        # Skip if note is too short (probably not a bug report)
        if len(self.body) < 10:
            return None

        # Try to extract structured information
        title = self._extract_title()
        description = self._extract_description()
        priority = self._extract_priority()
        component = self._extract_component()
        labels = self._extract_labels()

        # Add default labels
        labels.extend(['bug', 'from-quick-notes', 'ipad-debugging'])
        if priority:
            labels.append(f'priority:{priority}')
        if component:
            labels.append(f'component:{component}')

        # Remove duplicates
        labels = list(set(labels))

        return {
            'title': title,
            'description': description,
            'labels': labels,
            'note_id': self.note_id,
            'created': self.created,
            'original_text': self.body
        }

    def _extract_title(self) -> str:
        """Extract or generate a title from the note."""
        # If note has a name that's not just the first line, use it
        if self.name and self.name != 'Quick Note' and len(self.name) < 100:
            return self.name

        # Try to find first sentence or line
        first_sentence = re.split(r'[.!?\n]', self.body)[0].strip()
        if first_sentence and len(first_sentence) > 5:
            # Limit to 80 chars
            if len(first_sentence) > 80:
                return first_sentence[:77] + '...'
            return first_sentence

        # Fallback: use first 50 chars
        return self.body[:50] + '...' if len(self.body) > 50 else self.body

    def _extract_description(self) -> str:
        """Format the full note as a description."""
        desc = f"**Bug found during iPad debugging**\n\n"
        desc += f"{self.body}\n\n"
        desc += f"---\n"
        desc += f"*Quick Note created: {self.created}*\n"
        desc += f"*Note ID: {self.note_id}*\n"
        return desc

    def _extract_priority(self) -> Optional[str]:
        """Try to detect priority from text."""
        body_lower = self.body.lower()

        if any(word in body_lower for word in ['critical', 'urgent', 'crash', 'broken']):
            return 'high'
        elif any(word in body_lower for word in ['important', 'should fix', 'bug']):
            return 'medium'
        elif any(word in body_lower for word in ['minor', 'polish', 'nice to have']):
            return 'low'

        # Default for bugs
        return 'medium'

    def _extract_component(self) -> Optional[str]:
        """Try to detect which component/feature the bug is in."""
        body_lower = self.body.lower()

        # Map keywords to components
        components = {
            'ui': ['ui', 'button', 'layout', 'screen', 'view'],
            'scoring': ['score', 'scoring', 'points', 'deduction'],
            'routine': ['routine', 'sequence', 'choreography'],
            'athlete': ['athlete', 'team member', 'roster'],
            'stunt': ['stunt', 'pyramid', 'basket'],
            'practice': ['practice', 'session', 'training'],
            'analytics': ['analytics', 'chart', 'graph', 'statistics'],
            'performance': ['slow', 'lag', 'performance', 'crash']
        }

        for component, keywords in components.items():
            if any(keyword in body_lower for keyword in keywords):
                return component

        return None

    def _extract_labels(self) -> List[str]:
        """Extract additional labels from hashtags."""
        # Find hashtags in the note
        hashtags = re.findall(r'#(\w+)', self.body)
        # Clean and return
        return [tag.lower() for tag in hashtags if tag.lower() != 'processed']


class GitHubIssueCreator:
    """Create GitHub Issues from parsed Quick Notes."""

    def __init__(self, repo: str, dry_run: bool = False):
        self.repo = repo
        self.dry_run = dry_run

    def create_issue(self, bug_report: Dict) -> Optional[str]:
        """Create a GitHub Issue from a bug report."""
        title = f"[iPad Bug] {bug_report['title']}"
        body = self._format_body(bug_report)
        labels = ','.join(bug_report['labels'])

        if self.dry_run:
            print(f"\n{'='*60}")
            print(f"DRY RUN - Would create issue:")
            print(f"Title: {title}")
            print(f"Labels: {labels}")
            print(f"Body:\n{body[:200]}...")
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
            print(f"✗ Failed to create issue: {e.stderr}")
            return None

    def _format_body(self, bug_report: Dict) -> str:
        """Format the GitHub issue body."""
        body = bug_report['description']
        body += "\n\n---\n\n"
        body += "**🤖 Automated Issue from Quick Notes**\n\n"
        body += "This issue was automatically created from an iPad Quick Note. "
        body += "The description above is from handwritten notes that were OCR'd.\n\n"
        body += "**For Claude Code / Jules:**\n"
        body += "- Review the bug description above\n"
        body += "- Investigate the issue in the codebase\n"
        body += "- Fix the bug following project standards\n"
        body += "- Add tests if applicable\n"
        body += "- Commit and push your fix\n"

        return body


def process_quick_notes(cache_dir: str, repo: str, dry_run: bool = False) -> List[str]:
    """
    Process all Quick Notes in the cache directory.
    Returns list of created issue URLs.
    """
    cache_path = Path(cache_dir)
    if not cache_path.exists():
        print(f"Cache directory not found: {cache_dir}")
        return []

    # Find all JSON files
    note_files = list(cache_path.glob('*.json'))
    if not note_files:
        print("No new Quick Notes found")
        return []

    print(f"Found {len(note_files)} Quick Notes to process")

    creator = GitHubIssueCreator(repo, dry_run)
    created_issues = []

    for note_file in note_files:
        try:
            # Read note data
            with open(note_file, 'r') as f:
                note_data = json.load(f)

            # Parse as bug report
            parser = QuickNoteParser(note_data)
            bug_report = parser.parse_as_bug_report()

            if not bug_report:
                print(f"Skipping note (too short or invalid): {note_file.name}")
                # Delete the file so we don't process it again
                note_file.unlink()
                continue

            # Create GitHub issue
            issue_url = creator.create_issue(bug_report)
            if issue_url:
                created_issues.append(issue_url)

            # Delete processed note file
            note_file.unlink()

        except Exception as e:
            print(f"Error processing {note_file.name}: {e}")
            continue

    return created_issues


def main():
    import argparse

    parser = argparse.ArgumentParser(
        description='Convert iPad Quick Notes to GitHub Issues'
    )
    parser.add_argument(
        '--cache-dir',
        default=os.path.expanduser('~/.claude-notes-cache'),
        help='Directory where Quick Notes are cached'
    )
    parser.add_argument(
        '--repo',
        default=None,
        help='GitHub repository (owner/repo)'
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='Preview without creating issues'
    )

    args = parser.parse_args()

    # Get repo from environment or git
    repo = args.repo or os.getenv('GITHUB_REPOSITORY')
    if not repo:
        try:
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
    print(f"Cache directory: {args.cache_dir}")

    # Process notes
    created = process_quick_notes(args.cache_dir, repo, args.dry_run)

    print(f"\n{'='*60}")
    print(f"Summary: Created {len(created)} GitHub issues from Quick Notes")
    if created:
        print("\nCreated issues:")
        for url in created:
            print(f"  - {url}")
    print(f"{'='*60}")


if __name__ == '__main__':
    main()
