#!/usr/bin/env python3
"""
Process Quick Notes exports and create GitHub Issues for Claude Code.
Designed for handwritten iPad notes about bugs/issues.
Includes intelligent repo routing for multi-repo workflows.
"""

import os
import sys
import json
import re
import subprocess
from pathlib import Path
from datetime import datetime
from typing import List, Dict, Optional, Tuple
import html


class RepoRouter:
    """Route notes to the correct GitHub repository based on content."""

    def __init__(self, config_path: str):
        self.config_path = Path(config_path)
        self.config = self._load_config()
        self.repos = self.config.get('repos', {})
        self.inbox = self.config.get('inbox', {})
        self.routing_config = self.config.get('routing', {})

    def _load_config(self) -> Dict:
        """Load repo configuration."""
        if not self.config_path.exists():
            print(f"Warning: Config file not found at {self.config_path}")
            return self._default_config()

        with open(self.config_path, 'r') as f:
            return json.load(f)

    def _default_config(self) -> Dict:
        """Return default config if file doesn't exist."""
        return {
            'repos': {},
            'inbox': {'owner': None, 'name': None},
            'routing': {
                'default_to_inbox': True,
                'require_explicit_repo': False,
                'confidence_threshold': 0.6
            }
        }

    def route_note(self, note_text: str, note_title: str = "") -> Tuple[str, float, str]:
        """
        Determine which repo this note should go to.

        Returns:
            (repo_full_name, confidence, reason)
            e.g., ("IanKainoa42/cheercenter", 0.95, "explicit mention")
        """
        # 1. Check for explicit repo mention: @owner/repo
        explicit_repo = self._find_explicit_repo(note_text)
        if explicit_repo:
            return (explicit_repo, 1.0, "explicit @mention")

        # 2. Check for repo alias/hashtag: #cheercenter or [cc]
        alias_repo = self._find_repo_by_alias(note_text)
        if alias_repo:
            return (alias_repo, 0.95, "alias/hashtag match")

        # 3. Keyword matching for project detection
        keyword_repo, confidence = self._find_repo_by_keywords(note_text + " " + note_title)
        if keyword_repo and confidence >= self.routing_config.get('confidence_threshold', 0.6):
            return (keyword_repo, confidence, f"keyword match ({confidence:.0%})")

        # 4. Fall back to inbox
        if self.routing_config.get('default_to_inbox', True):
            inbox_repo = f"{self.inbox['owner']}/{self.inbox['name']}"
            return (inbox_repo, 0.5, "no match - using inbox")

        # 5. No repo found and inbox disabled
        return (None, 0.0, "no matching repo found")

    def _find_explicit_repo(self, text: str) -> Optional[str]:
        """Find explicit @owner/repo mention."""
        # Match @owner/repo pattern
        match = re.search(r'@([\w-]+)/([\w-]+)', text)
        if match:
            return f"{match.group(1)}/{match.group(2)}"
        return None

    def _find_repo_by_alias(self, text: str) -> Optional[str]:
        """Find repo by alias or hashtag."""
        text_lower = text.lower()

        for repo_key, repo_config in self.repos.items():
            # Check repo name
            if f"#{repo_key}" in text_lower or f"[{repo_key}]" in text_lower:
                return f"{repo_config['owner']}/{repo_config['name']}"

            # Check aliases
            for alias in repo_config.get('aliases', []):
                if f"#{alias}" in text_lower or f"[{alias}]" in text_lower:
                    return f"{repo_config['owner']}/{repo_config['name']}"

        return None

    def _find_repo_by_keywords(self, text: str) -> Tuple[Optional[str], float]:
        """Find repo by keyword matching. Returns (repo, confidence)."""
        text_lower = text.lower()
        best_match = None
        best_score = 0.0
        generic_keywords = {"swift", "swiftui", "ios", "ios app", "app", "analysis", "tool", "video"}

        for _, repo_config in self.repos.items():
            keywords = repo_config.get('keywords', [])
            if not keywords:
                continue

            weighted_matches = 0.0
            matched_count = 0

            for keyword in keywords:
                keyword_lower = keyword.lower()
                if keyword_lower not in text_lower:
                    continue

                matched_count += 1
                if keyword_lower in generic_keywords:
                    weighted_matches += 0.35
                elif " " in keyword_lower:
                    weighted_matches += 1.8
                else:
                    weighted_matches += 1.0

            if matched_count == 0:
                continue

            score = min(weighted_matches / 3.0, 1.0)
            if matched_count > 1:
                score = min(score + 0.15, 1.0)

            if score > best_score:
                best_score = score
                best_match = f"{repo_config['owner']}/{repo_config['name']}"

        return (best_match, best_score)


class QuickNoteParser:
    """Parse Quick Notes text and extract bug information."""

    def __init__(self, note_data: Dict, repo_router: Optional['RepoRouter'] = None):
        self.note_id = note_data.get('id', '')
        self.name = note_data.get('name', 'Untitled Note')
        self.body = self._clean_html(note_data.get('body', ''))
        self.created = note_data.get('created', '')
        self.modified = note_data.get('modified', '')
        self.folder = note_data.get('folder', '')
        self.repo_router = repo_router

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
        Parse the note as a bug report or idea.
        Returns a dict with title, description, labels, repo, etc.
        Only processes notes that have an explicit repo tag.
        """
        # Skip if note is too short
        if len(self.body) < 10:
            return None

        # Check if note has explicit repo tag - skip if not
        if not self._has_repo_tag():
            return None

        # Try to extract structured information
        title = self._extract_title()
        description = self._extract_description()
        priority = self._extract_priority()
        component = self._extract_component()
        labels = self._extract_labels()
        note_type = self._detect_note_type()

        # Route to correct repo
        target_repo = None
        routing_confidence = 0.0
        routing_reason = "no router configured"

        if self.repo_router:
            target_repo, routing_confidence, routing_reason = self.repo_router.route_note(
                self.body, self.name
            )

        # Add type-specific labels (only safe ones)
        if note_type == 'bug':
            labels.extend(['bug', 'from-quick-notes'])
        elif note_type == 'idea':
            labels.extend(['enhancement', 'from-quick-notes'])
        elif note_type == 'task':
            labels.extend(['from-quick-notes'])
        else:
            labels.extend(['from-quick-notes'])

        # ALWAYS add jules label for autonomous agent processing
        labels.append('jules')

        # Add priority and component labels
        if priority:
            labels.append(f'priority:{priority}')
        if component:
            labels.append(f'component:{component}')

        # Add routing confidence label if not explicit
        if routing_confidence < 1.0 and routing_confidence > 0.5:
            labels.append('auto-routed')
        elif routing_confidence <= 0.5:
            labels.append('needs-triage')

        # Remove duplicates
        labels = list(set(labels))

        return {
            'title': title,
            'description': description,
            'labels': labels,
            'note_id': self.note_id,
            'created': self.created,
            'original_text': self.body,
            'note_type': note_type,
            'target_repo': target_repo,
            'routing_confidence': routing_confidence,
            'routing_reason': routing_reason
        }

    def _detect_note_type(self) -> str:
        """Detect if this is a bug, idea, task, or general note."""
        body_lower = self.body.lower()

        # Bug indicators
        bug_keywords = ['bug', 'crash', 'error', 'broken', 'not working', 'issue', 'problem']
        if any(keyword in body_lower for keyword in bug_keywords):
            return 'bug'

        # Idea indicators
        idea_keywords = ['idea', 'feature', 'should add', 'what if', 'could we', 'improve']
        if any(keyword in body_lower for keyword in idea_keywords):
            return 'idea'

        # Task indicators
        task_keywords = ['todo', 'need to', 'remember to', 'task', 'action']
        if any(keyword in body_lower for keyword in task_keywords):
            return 'task'

        # Default to bug if it mentions technical things
        return 'bug' if len(self.body) < 100 else 'note'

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
        note_type = self._detect_note_type()

        if note_type == 'bug':
            desc = f"**Bug found during iPad debugging**\n\n"
        elif note_type == 'idea':
            desc = f"**💡 Idea from Quick Notes**\n\n"
        elif note_type == 'task':
            desc = f"**📋 Task from Quick Notes**\n\n"
        else:
            desc = f"**Note from iPad**\n\n"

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

    def _has_repo_tag(self) -> bool:
        """Check if note has an explicit repo tag like #cheercenter or #repo/name."""
        body_lower = self.body.lower()

        # Check for explicit @owner/repo mention
        if re.search(r'@[\w-]+/[\w-]+', self.body):
            return True

        # Check for #repo/name pattern
        if re.search(r'#repo/[\w-]+', body_lower):
            return True

        # Check for known repo aliases (from router config if available)
        if self.repo_router:
            for repo_key, repo_config in self.repo_router.repos.items():
                # Check repo name hashtag
                if f"#{repo_key}" in body_lower or f"[{repo_key}]" in body_lower:
                    return True
                # Check aliases
                for alias in repo_config.get('aliases', []):
                    if f"#{alias}" in body_lower or f"[{alias}]" in body_lower:
                        return True

        return False

    def _extract_labels(self) -> List[str]:
        """Extract additional labels from hashtags."""
        # Find hashtags in the note
        hashtags = re.findall(r'#(\w+)', self.body)
        # Clean and return - exclude processed and repo tags
        return [tag.lower() for tag in hashtags if tag.lower() != 'processed' and tag.lower() != 'jules']


class GitHubIssueCreator:
    """Create GitHub Issues from parsed Quick Notes."""

    def __init__(self, repo: str, dry_run: bool = False):
        self.repo = repo
        self.dry_run = dry_run

    def create_issue(self, bug_report: Dict) -> Optional[str]:
        """Create a GitHub Issue from a bug report."""
        # Determine note type for title prefix
        note_type = bug_report.get('note_type', 'bug')
        if note_type == 'bug':
            title_prefix = "[iPad Bug]"
        elif note_type == 'idea':
            title_prefix = "[💡 Idea]"
        elif note_type == 'task':
            title_prefix = "[📋 Task]"
        else:
            title_prefix = "[iPad Note]"

        title = f"{title_prefix} {bug_report['title']}"
        body = self._format_body(bug_report)
        labels = ','.join(bug_report['labels'])

        # Use target repo from routing, or fall back to default
        target_repo = bug_report.get('target_repo') or self.repo
        routing_confidence = bug_report.get('routing_confidence', 0)
        routing_reason = bug_report.get('routing_reason', 'default')

        if self.dry_run:
            print(f"\n{'='*60}")
            print(f"DRY RUN - Would create issue:")
            print(f"Title: {title}")
            print(f"Repo: {target_repo} ({routing_reason}, confidence: {routing_confidence:.0%})")
            print(f"Labels: {labels}")
            print(f"Body:\n{body[:200]}...")
            print(f"{'='*60}\n")
            return None

        # Skip if no repo determined
        if not target_repo:
            print(f"✗ Skipping - no target repo determined for: {title}")
            return None

        try:
            # Use GitHub CLI to create issue
            cmd = [
                'gh', 'issue', 'create',
                '--title', title,
                '--body', body,
                '--label', labels,
                '--repo', target_repo
            ]

            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                check=True
            )

            issue_url = result.stdout.strip()
            print(f"✓ Created issue: {issue_url}")
            print(f"  Routed to: {target_repo} ({routing_reason}, {routing_confidence:.0%} confidence)")
            return issue_url

        except subprocess.CalledProcessError as e:
            print(f"✗ Failed to create issue: {e.stderr}")
            return None

    def _format_body(self, bug_report: Dict) -> str:
        """Format the GitHub issue body."""
        body = bug_report['description']

        # Add routing information if available
        routing_confidence = bug_report.get('routing_confidence', 0)
        routing_reason = bug_report.get('routing_reason', '')
        if routing_confidence < 1.0 and routing_reason:
            body += f"\n> **Routing:** {routing_reason} (confidence: {routing_confidence:.0%})\n"

        body += "\n\n---\n\n"
        body += "**🤖 Automated Issue from Quick Notes**\n\n"
        body += "This issue was automatically created from an iPad Quick Note. "
        body += "The description above is from handwritten notes that were OCR'd.\n\n"

        note_type = bug_report.get('note_type', 'bug')
        if note_type == 'bug':
            body += "**For Claude Code / Jules:**\n"
            body += "- Review the bug description above\n"
            body += "- Investigate the issue in the codebase\n"
            body += "- Fix the bug following project standards\n"
            body += "- Add tests if applicable\n"
            body += "- Commit and push your fix\n"
        elif note_type == 'idea':
            body += "**For Claude Code / Jules:**\n"
            body += "- Evaluate the idea and its feasibility\n"
            body += "- Design an implementation approach if viable\n"
            body += "- Create a plan with subtasks\n"
            body += "- Implement following project standards\n"
        elif note_type == 'task':
            body += "**For Claude Code / Jules:**\n"
            body += "- Review the task requirements\n"
            body += "- Complete the task as described\n"
            body += "- Follow project standards and best practices\n"

        return body


def process_quick_notes(cache_dir: str, repo: str, dry_run: bool = False, config_path: Optional[str] = None) -> List[str]:
    """
    Process all Quick Notes in the cache directory.
    Returns list of created issue URLs.

    Args:
        cache_dir: Directory containing exported Quick Notes
        repo: Default repo (used as fallback if routing fails)
        dry_run: If True, don't create issues, just print what would happen
        config_path: Path to repos_config.json for intelligent routing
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

    # Load repo router if config exists
    repo_router = None
    if config_path and Path(config_path).exists():
        repo_router = RepoRouter(config_path)
        print(f"Loaded repo configuration with {len(repo_router.repos)} repos")
    else:
        print("No repo config found - using default repo for all notes")

    creator = GitHubIssueCreator(repo, dry_run)
    created_issues = []

    for note_file in note_files:
        try:
            # Read note data
            with open(note_file, 'r') as f:
                note_data = json.load(f)

            # Parse with repo router
            parser = QuickNoteParser(note_data, repo_router)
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
            import traceback
            traceback.print_exc()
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
    parser.add_argument(
        '--config',
        default=None,
        help='Path to repos_config.json for intelligent repo routing'
    )

    args = parser.parse_args()

    # Determine config file path
    config_path = args.config
    if not config_path:
        # Try to find config in script directory
        script_dir = Path(__file__).parent
        default_config = script_dir / 'repos_config.json'
        if default_config.exists():
            config_path = str(default_config)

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

    print(f"Default repository: {repo}")
    print(f"Cache directory: {args.cache_dir}")
    if config_path:
        print(f"Config file: {config_path}")

    # Process notes
    created = process_quick_notes(args.cache_dir, repo, args.dry_run, config_path)

    print(f"\n{'='*60}")
    print(f"Summary: Created {len(created)} GitHub issues from Quick Notes")
    if created:
        print("\nCreated issues:")
        for url in created:
            print(f"  - {url}")
    print(f"{'='*60}")


if __name__ == '__main__':
    main()
