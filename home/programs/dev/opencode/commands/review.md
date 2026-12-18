---
description: Review the last commit, or whatever scope you describe (e.g. "last 3 commits and uncommitted changes")
agent: reviewer
subagent: true
---

Review a change set. The user's request: $ARGUMENTS

Determine the scope from the request:
- If it names a scope (a number of commits, a range, a branch, "uncommitted",
  "staged", a commit hash, ...), review exactly that. Use `git log`, `git show`
  and `git diff` to collect it. "Uncommitted" means `git diff HEAD` against
  the working tree (staged and unstaged); also run `git status --short` and
  read any untracked files that are part of the change.
- If the request is empty or only gives review focus (e.g. "look at error
  handling"), review the last commit: `git log -1` and `git diff HEAD~1 HEAD`.

State the scope you chose at the top of your report. Treat any remaining text
in the request as extra review instructions.
