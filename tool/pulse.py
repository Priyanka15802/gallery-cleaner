#!/usr/bin/env python3
"""Is everyone still working? Runs on GitHub after every check of new work, and by timer.

It looks at commits, pull requests and checks, writes the answer into one issue
and tells the owner when something has stopped or waits for a yes. It cannot see
inside a Claude project, so "stopped" can also mean that a project waits for an
answer, has used up its allowance, or has finished its list.

    python3 tool/pulse.py --dry-run    shows what it would write, and writes nothing
"""

import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime, timedelta, timezone

REPO = os.environ.get("GITHUB_REPOSITORY", "Priyanka15802/gallery-cleaner")
OWNER = REPO.split("/")[0]
DRY_RUN = "--dry-run" in sys.argv
NOW = datetime.now(timezone.utc)
INDIA = timezone(timedelta(hours=5, minutes=30))
LAST_DAY = datetime(2027, 1, 5, tzinfo=INDIA)
TITLE = "Is everything running?"
# Work of the planning chat says nothing about whether a helper is running.
FROM_PLANNING = ("Planning:", "Next task for Track")
LABEL = "pulse"

# After so many minutes without a sign of life a helper is quiet, then stopped.
HELPERS = {
    "a": ("Track A Engine", 45, 100),
    "b": ("Track B Experience", 45, 100),
    "c": ("Claude Duet", 120, 240),
}
FOLDERS = {
    "a": r"^(packages/engine/|apps/engine_lab/|testdata/|tool/|\.github/|docs/(TRACK|DECISIONS)_A\.md$)",
    "b": r"^(apps/app/|packages/ui_kit/|store/|brand/|docs/(TRACK|DECISIONS)_B\.md$)",
}
# Every thread of a project writes into its pull request who asked for it.
ASKED_BY = {"Priyanka": "a", "Nitin": "b"}
IN_THE_BUILD = r"^(apps|packages|brand)/"
BUILD_EVERY = 120
OWNER_FILES = r"^(packages/contracts/|CLAUDE\.md$|docs/PRODUCT\.md$|docs/PROJECT_INSTRUCTIONS_[AB]\.md$)"


def run(*args, check=True):
    done = subprocess.run(args, capture_output=True, text=True)
    if check and done.returncode != 0:
        raise RuntimeError(f"{' '.join(args[:4])}: {done.stderr.strip()[:300]}")
    return done.stdout


def api(path, method="GET", check=True, **fields):
    args = ["gh", "api", "-X", method, path]
    if fields:
        done = subprocess.run(
            args + ["--input", "-"], input=json.dumps(fields), capture_output=True, text=True
        )
        if check and done.returncode != 0:
            raise RuntimeError(f"{method} {path}: {done.stderr.strip()[:300]}")
        out = done.stdout
    else:
        out = run(*args, check=check)
    return json.loads(out) if out.strip() else None


def when(text):
    return datetime.fromisoformat(text.replace("Z", "+00:00"))


def minutes(moment):
    return max(0, int((NOW - moment).total_seconds() // 60))


def ago(total):
    if total < 60:
        return f"{total} min ago"
    return f"{total // 60} h {total % 60} min ago"


def plain(text):
    """Nothing in a title can call a person or break the table."""
    return re.sub(r"[|<>`\r\n]", " ", text).replace("@", "@\u200b").strip()[:90]


def helper_of(files, branch="", text=""):
    """Whose work it is, by its branch, the words of its pull request and its files.

    All three helpers change files in docs/input, so those say nothing."""
    if branch.startswith("claude/c-"):
        return "c"
    asked = re.search(r"Requested by \*\*(\w+)\*\*", text)
    if asked and asked[1] in ASKED_BY:
        return ASKED_BY[asked[1]]
    for key, folders in FOLDERS.items():
        if branch.startswith(f"claude/{key}-") or any(re.search(folders, f) for f in files):
            return key
    return None


def pull_requests(since):
    """Branch and text of every pull request that has changed since then, by number."""
    found = {}
    for page in range(1, 11):
        items = api(f"repos/{REPO}/pulls?state=all&sort=updated&direction=desc&per_page=100&page={page}")
        for item in items:
            found[item["number"]] = (item["head"]["ref"], item["body"] or "")
        if len(items) < 100 or when(items[-1]["updated_at"]) < since:
            break
    return found


def look():
    """The signs of life of each helper: moment, text, and whether a test is running."""
    signs = {key: [] for key in HELPERS}
    since = NOW - timedelta(days=3)
    changes = pull_requests(since)
    texts = {}
    # The newest one last, because a thread can use its branch again.
    for number in sorted(changes):
        branch, text = changes[number]
        texts[branch] = text

    log = run("git", "log", "origin/main", f"--since={since.isoformat()}", "--name-only", "--format=%x00%cI%x09%s")
    for entry in filter(None, log.split("\0")):
        head, _, names = entry.partition("\n")
        moment, _, subject = head.partition("\t")
        number = re.search(r"\(#(\d+)\)$", subject)
        branch, text = changes.get(int(number[1]), ("", "")) if number else ("", "")
        key = helper_of(names.split(), branch, text)
        if key and not subject.startswith(FROM_PLANNING):
            signs[key].append((when(moment), f"finished: {subject}"))

    testing = set()
    for status in ("in_progress", "queued"):
        runs = api(f"repos/{REPO}/actions/runs?status={status}&per_page=50")
        testing |= {r["head_branch"] for r in runs["workflow_runs"]}

    busy = set()
    refs = run("git", "for-each-ref", "refs/remotes/origin/claude", "--format=%(refname:lstrip=3)%09%(committerdate:iso-strict)%09%(subject)")
    for line in refs.splitlines():
        branch, moment, subject = line.split("\t", 2)
        if when(moment) < since:
            continue
        files = run("git", "diff", "--name-only", f"origin/main...origin/{branch}", check=False).split()
        key = helper_of(files, branch, texts.get(branch, ""))
        if not key or subject.startswith(FROM_PLANNING):
            continue
        signs[key].append((when(moment), subject))
        if branch in testing:
            busy.add(key)

    site = api(f"repos/{REPO}-site/commits?per_page=1", check=False)
    if isinstance(site, list) and site:
        commit = site[0]["commit"]
        signs["b"].append((when(commit["committer"]["date"]), f"website: {commit['message'].splitlines()[0]}"))

    return signs, busy


def asked_again(number):
    """The change as GitHub knows it. Right after `main` has moved GitHub does not
    know yet whether a change still fits, and it starts to look only when asked."""
    for pause in (4, 6, 10, 0):
        detail = api(f"repos/{REPO}/pulls/{number}")
        if detail.get("mergeable") is not None:
            break
        time.sleep(pause)
    return detail


def open_changes():
    """Changes that wait for the owner, changes that cannot move by themselves,
    and the numbers of those that GitHub could not tell us about."""
    waiting, stuck, unknown = [], [], []
    for item in api(f"repos/{REPO}/pulls?state=open&per_page=50"):
        number = item["number"]
        detail = asked_again(number)
        files = [f["filename"] for f in api(f"repos/{REPO}/pulls/{number}/files?per_page=100")]
        sha = detail["head"]["sha"]
        commit = api(f"repos/{REPO}/commits/{sha}")["commit"]["committer"]["date"]
        change = {
            "number": number,
            "title": plain(item["title"]),
            "url": item["html_url"],
            "sha": sha,
            "age": minutes(when(commit)),
        }
        if not item["draft"] and any(re.search(OWNER_FILES, f) for f in files):
            waiting.append(change)
        elif detail.get("mergeable") is False and change["age"] >= 20:
            stuck.append(change)
        elif detail.get("mergeable") is None:
            unknown.append(number)
    return waiting, stuck, unknown


def tasks(key):
    try:
        text = run("git", "show", f"origin/main:docs/TRACK_{key.upper()}.md")
    except RuntimeError:
        return "-"
    done = len(re.findall(r"^- \[x\]", text, re.M))
    return f"{done} of {done + len(re.findall(r'^- \[ \]', text, re.M))}"


def fresh_build():
    """Starts a test build when the app has changed and the last one is two hours
    old, but never while one is running or waiting. Builds have no timer of their
    own: GitHub started that hours late, and it cut off the build of this one."""
    build = f"repos/{REPO}/actions/workflows/nightly.yml"
    runs = api(f"{build}/runs?per_page=20")["workflow_runs"]
    if any(r["status"] != "completed" for r in runs):
        return
    if runs:
        last = runs[0]
        if minutes(when(last["created_at"])) < BUILD_EVERY:
            return
        since = run("git", "diff", "--name-only", last["head_sha"], "origin/main", check=False).split()
        if not any(re.search(IN_THE_BUILD, f) for f in since):
            return
    print("Starting a fresh test build.")
    if not DRY_RUN:
        api(f"{build}/dispatches", "POST", ref="main")


def main():
    if NOW > LAST_DAY:
        print("The build is over, so there is nothing to check.")
        return

    signs, busy = look()
    waiting, stuck, unknown = open_changes()

    found = api(f"repos/{REPO}/issues?labels={LABEL}&state=open&per_page=5") or []
    issue = found[0] if found else None
    saved = re.search(r"<!-- state (.*?) -->", (issue or {}).get("body") or "", re.S)
    told = json.loads(saved.group(1)).get("told", []) if saved else []

    rows, news = [], []
    # What was said about a change stays said while GitHub cannot tell us about it.
    keys = [mark for mark in told if mark.split()[0] == "stuck" and int(mark.split()[1]) in unknown]
    for key, (name, quiet, stopped) in HELPERS.items():
        latest = sorted(signs[key], reverse=True)
        if not latest:
            rows.append(f"| **{name}** | ⚪ Nothing yet | - | - | {tasks(key)} |")
            continue
        moment, _ = latest[0]
        age = minutes(moment)
        if age < quiet or key in busy:
            state = "🟢 Working"
        elif age < stopped:
            state = "🟡 Quiet"
        else:
            state = "🔴 Stopped"
            mark = f"stopped {key} {moment.isoformat()}"
            keys.append(mark)
            if mark not in told:
                news.append(
                    f"- **{name} has sent nothing for {ago(age).removesuffix(' ago')}.** Open it and answer "
                    "anything that waits for you. If nothing does, ask it to carry on. It may also have "
                    "reached its usage limit or finished its list."
                )
        recent = [plain(text) for time, text in latest if minutes(time) < 90][:3] or [plain(latest[0][1])]
        rows.append(f"| **{name}** | {state} | {ago(age)} | {'<br>'.join(recent)} | {tasks(key)} |")

    body = [
        f"Checked on {NOW.astimezone(INDIA):%d %b at %H:%M} India time, and again each time new work is checked. "
        "**If this time is more than an hour old, nothing new has arrived since.** Then please look at both projects and at Duet.",
        "",
        "| | State | Last sign of life | Latest work | Tasks done |",
        "| --- | --- | --- | --- | --- |",
        *rows,
        "",
        "## Waiting for your yes",
        *([f"- [#{c['number']} {c['title']}]({c['url']}), for {ago(c['age']).removesuffix(' ago')}" for c in waiting] or ["Nothing."]),
    ]
    for change in waiting:
        mark = f"waiting {change['number']}"
        keys.append(mark)
        if mark not in told:
            news.append(f"- **[#{change['number']} {change['title']}]({change['url']}) waits for your yes.**")
    if stuck:
        body += ["", "## Clashing with newer work", *[f"- [#{c['number']} {c['title']}]({c['url']})" for c in stuck]]
        body += ["", "Its author has been told on the pull request."]
    for change in stuck:
        mark = f"stuck {change['number']} {change['sha'][:9]}"
        keys.append(mark)
        if mark not in told:
            say(
                f"repos/{REPO}/issues/{change['number']}/comments",
                "This branch clashes with `main`, so GitHub cannot start its checks and it cannot merge. "
                "Please merge `main` into it, push, and make sure that the checks start.",
            )
    body += [
        "",
        "It sees only what reaches GitHub. A helper that thinks for a long time looks quiet, and Claude Duet "
        "shows up only when a finished file arrives.",
        "",
        f"<!-- state {json.dumps({'told': keys})} -->",
    ]
    text = "\n".join(body)

    if DRY_RUN:
        print(text)
        print("\n--- would tell the owner:\n" + ("\n".join(news) or "nothing"))
        fresh_build()
        return

    if issue is None:
        api(f"repos/{REPO}/labels", "POST", check=False, name=LABEL, color="0B5570")
        issue = api(f"repos/{REPO}/issues", "POST", title=TITLE, body=text, labels=[LABEL])
    else:
        api(f"repos/{REPO}/issues/{issue['number']}", "PATCH", body=text)
    if news:
        say(f"repos/{REPO}/issues/{issue['number']}/comments", f"@{OWNER}\n\n" + "\n".join(news))
    print(f"Updated {issue['html_url']}")
    fresh_build()


def say(path, text):
    if DRY_RUN:
        print(f"--- would write to {path}:\n{text}\n")
    else:
        api(path, "POST", body=text)


if __name__ == "__main__":
    main()
