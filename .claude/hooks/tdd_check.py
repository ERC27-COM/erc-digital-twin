#!/usr/bin/env python3
"""Claude Code runs this before every file edit and shell command. It keeps the agent to one test at a time.

It counts the new tests that are not committed yet:
  - adding a test is allowed only if that makes one
  - changing code in src/ is allowed only if there is exactly one
  - changing only comments or blank lines in src/ is always allowed
After code-review, a code change without a new test is allowed, and the agent is told when that is fine.
A commit is allowed only if all tests have passed on the files as they are now (scripts/run_tests.sh).
Exit code 2 blocks the edit and shows the message to the agent.
"""
import json, os, re, subprocess, sys
from pathlib import Path

event = json.load(sys.stdin)
edit = event["tool_input"]
if event["tool_name"] == "Bash":  # a shell edit would skip the checks below
    file = r"[^\s;|&]*\b(src|tests)/[^\s;|&]*\.m\b"
    shell = rf">\s*{file}|\btee\b[^;|&]*{file}|\bsed\s+(-\w+\s+)*-i.*{file}"
    script = r"write_text|open\([^)]*['\"][wa]\+?['\"]"
    command = edit["command"]
    if re.search(shell, command) or (re.search(script, command) and re.search(file, command)):
        sys.exit(print("TDD check: change files in src/ and tests/ with the Edit or Write tool, "
                       "not with a shell command, so that this check can see the change.",
                       file=sys.stderr) or 2)
    if re.search(r"\bgit\s+(-[cC]\s+\S+\s+)*commit\b", command):
        root = Path(os.environ["CLAUDE_PROJECT_DIR"])
        now = subprocess.run(["bash", "scripts/run_tests.sh", "fingerprint"], cwd=root,
                             capture_output=True, text=True).stdout
        tested = root / ".git/tests_passed"
        if not tested.exists() or tested.read_text() != now:
            sys.exit(print("TDD check: the files have changed since all the tests last passed. Run "
                           "`bash scripts/run_tests.sh` on its own. If any test fails, fix the code and "
                           "run it again. Commit only after FAILED=0.", file=sys.stderr) or 2)
    sys.exit(0)
root = Path(os.environ["CLAUDE_PROJECT_DIR"]).resolve()
path = Path(edit["file_path"]).resolve()
folder = path.relative_to(root).parts[0] if root in path.parents else ""
if folder not in ("src", "tests") or path.suffix != ".m":
    sys.exit(0)


def count(text):
    return len(re.findall(r"^\s*function\s+test\w*\(", text, re.M))


def code(text):
    """The text without comments and blank lines. A line with a quote before the % is kept whole."""
    lines = [re.sub(r"^([^%'\"]*)%.*$", r"\1", line).strip() for line in text.splitlines()]
    return [line for line in lines if line]


committed = subprocess.run(["git", "-C", root, "grep", "-h", "function", "HEAD", "--", "tests"],
                           capture_output=True, text=True).stdout
new_tests = sum(count(f.read_text()) for f in (root / "tests").rglob("*.m")) - count(committed)

if folder == "tests":
    old = edit.get("old_string", path.read_text() if path.exists() else "")
    adding = count(edit.get("new_string", edit.get("content", ""))) - count(old)
    if adding > 0 and new_tests + adding > 1:
        sys.exit(print(f"TDD check: one new test at a time. This would make {new_tests + adding} "
                       "uncommitted new tests. Commit what is already there, then add one.",
                       file=sys.stderr) or 2)
elif new_tests != 1:
    before = path.read_text() if path.exists() else ""
    after = edit["content"] if "content" in edit else before.replace(
        edit["old_string"], edit["new_string"], -1 if edit.get("replace_all") else 1)
    if code(before) == code(after):
        sys.exit(0)  # only comments or blank lines change
    reviewing = re.search(r'"skill": ?"[^"]*code-review"', Path(event["transcript_path"]).read_text())
    if reviewing:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse", "permissionDecision": "allow",
            "additionalContext": "TDD check: this change has no new test. That is only for a rename or a "
            "clean-up that keeps the results the same. New behaviour needs a failing test first."}}))
        sys.exit(0)
    sys.exit(print("TDD check: code in src/ needs exactly one uncommitted new test, and there "
                   f"are {new_tests}. Commit what is already there, add one test, see it fail, "
                   "then write the code.", file=sys.stderr) or 2)
