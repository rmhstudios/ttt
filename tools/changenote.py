#!/usr/bin/env python3
"""Write the Workshop change note for a publish: a version line and what changed since the last publish.

    python3 tools/changenote.py [--since SHA] [--head SHA] [--note TEXT] [--repo-url URL]

The version is the date of the published commit plus its short hash ("Version 2026.12.20 (6b9efd4)"), the
same as the GitHub release's name. The list is every pull request merged into main since --since (the last
commit that was published), by its title, linked to it; commits pushed straight to main are listed by their
first line. --note (the manual run's text) goes above the list. Without --since, or when that commit isn't
in the history, only the newest change is listed.

Steam shows it on the item's Change Notes tab, which takes BBCode. Prints the note to stdout.
"""
import argparse
import re
import subprocess
import sys

LIMIT = 7000  # tools/workshop.py cuts the change note there; Steam's own limit is 8000
MERGE = re.compile(r"^Merge pull request #(\d+) from \S+")


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def has_commit(sha):
    return subprocess.run(["git", "cat-file", "-e", sha + "^{commit}"], capture_output=True).returncode == 0


def changes(since, head):
    # first parent only: one entry per merged pull request, not every commit inside it
    rng = f"{since}..{head}" if since and has_commit(since) else f"-1 {head}"
    out = git("log", "--first-parent", "--format=%H%x1f%s%x1f%b%x1e", *rng.split())
    items = []
    for rec in out.split("\x1e"):
        rec = rec.strip("\n")
        if not rec:
            continue
        _, subject, body = (rec.split("\x1f") + ["", ""])[:3]
        m = MERGE.match(subject)
        if m:
            title = next((line.strip() for line in body.splitlines() if line.strip()), "")
            items.append((title or subject, int(m.group(1))))
        elif not subject.startswith("Merge "):
            items.append((subject, None))
    items.reverse()  # oldest first, like a changelog
    return items


def bbcode_text(s):
    # change notes are BBCode: keep square brackets in titles from being read as tags
    return s.replace("[", "(").replace("]", ")")


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", default="")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--note", default="")
    ap.add_argument("--repo-url", default="")
    a = ap.parse_args(argv)

    sha = git("rev-parse", a.head).strip()
    date = git("show", "-s", "--format=%cd", "--date=format-local:%Y.%m.%d", sha).strip()
    url = a.repo_url.rstrip("/")
    head = f"[b]Version {date}[/b] ({sha[:7]})"
    if url:
        head = f"[b]Version {date}[/b] ([url={url}/commit/{sha}]{sha[:7]}[/url])"

    parts = [head]
    if a.note.strip():
        parts.append(a.note.strip())
    items = changes(a.since.strip(), sha)
    if items:
        lines = ["[list]"]
        for title, pr in items:
            line = "[*]" + bbcode_text(title)
            if pr is not None:
                line += f" ([url={url}/pull/{pr}]#{pr}[/url])" if url else f" (#{pr})"
            lines.append(line)
        lines.append("[/list]")
        body = "\n".join(lines)
        # a long gap between publishes: keep the newest entries
        while len(body.encode()) > LIMIT - 400 and len(items) > 1:
            items = items[1:]
            lines = ["[list]", "[*]... and earlier changes"]
            for title, pr in items:
                line = "[*]" + bbcode_text(title)
                if pr is not None:
                    line += f" ([url={url}/pull/{pr}]#{pr}[/url])" if url else f" (#{pr})"
                lines.append(line)
            lines.append("[/list]")
            body = "\n".join(lines)
        parts.append(body)
    if url:
        parts.append(f"Full history: [url={url}/commits/main]{url.split('github.com/')[-1]}[/url]")
    sys.stdout.write("\n\n".join(parts) + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
