---
description: Check on dispatched remote tasks and bring their results back (e.g. "bench-compaction", or empty for all)
agent: build
subagent: false
---
Collect the results of tasks dispatched with /dispatch, using `hc-task`. The
user's request: $ARGUMENTS

1. Run `hc-task ps --all` to list the tasks on all connected machines. If a
   machine is reported as not connected, say so: its tasks are missing from
   the list, not lost.

2. Pick the tasks: the ones the user named, otherwise every task in the
   current repository. For each, run `hc-task collect <task>` from inside the
   repository it was dispatched from. This fetches `remote/<task>` into the
   local repo, saves RESULTS.md under `.git/hc-task/<task>/`, and prints the
   commits, the diff stat, uncommitted remote changes and the agent's screen.

3. Summarize each task in a few lines: status (running, done, blocked,
   failed, or pending if it has not written RESULTS.md; the STATUS column is
   the main signal, ACTIVITY is usually `-` for OpenCode workers), the key results and
   numbers, the commits, and open questions or blockers. Read the commits
   (`git log -p <base>..remote/<task>`) before judging the work; do not take
   RESULTS.md on trust. Point out uncommitted work left in a remote worktree:
   it is not collected.

4. Offer what to do next for each finished task, and wait for the user's
   decision before acting:
   - **Apply**: cherry-pick the commits `<base>..remote/<task>` onto the
     current branch. The base may be a snapshot of uncommitted work (the
     report says so); its own changes are already in the working tree, so
     never apply the snapshot commit itself. If the working tree has changes
     that would conflict, ask how to proceed.
   - **Keep**: leave the branch and the remote task as they are.
   - **Follow up**: send more instructions to a running agent with
     `hc send <machine>/<task> "<instructions>"`, or dispatch a new task.
   - **Clean up**: `hc-task clean <task>` stops the agent and removes its
     terminal, remote worktree and remote branch (it refuses if the worktree
     has uncommitted changes; `--force` overrides). Add `--drop-branch` to
     delete the local `remote/<task>` branch too. The saved RESULTS.md stays.

For blocked tasks, explain the blocker and suggest an answer the user can
send with `hc send`, or a new dispatch.
