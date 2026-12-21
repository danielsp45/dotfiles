---
description: Send a task to an unattended agent on a remote machine (e.g. "cloud105 bench-compaction: run the compaction benchmark with 1-8 threads")
agent: build
subagent: false
---
Dispatch work to an agent on a remote machine with `hc-task`. The user's request: $ARGUMENTS

The remote agent runs unattended in its own git worktree, commits on branch
`remote/<task>` and writes a RESULTS.md. It keeps running when this session or
this computer shuts down. Results come back later with /collect.

1. **Understand the request.** It may name a machine and a task name; the rest
   is the task. If what should be done is unclear, ask before dispatching.
   Several independent pieces of work may be split into several tasks.

2. **Choose the machine.** Run `hc-task machines`; it lists only the machines
   in the dispatch list (`~/.config/hc-task/machines`). If the user named one,
   use it; if it is not in the list, tell them and dispatch there with
   `--force` only if they confirm. Otherwise prefer the machine with the most
   idle cores (CORES minus LOAD) and enough free disk for the work: builds
   through Nix need NIX-FREE, others need HOME-FREE. Avoid machines under
   heavy load or with less than 5G free where it matters. Say which machine
   you picked and why.

   **Choose the model.** Every worker is an OpenCode agent. By default it
   uses the machine's own default model. If the user names a model (or a
   provider such as Claude or Codex), pass `--model <provider/model>` (list
   the options with `opencode models`). The OPENCODE-LOGINS column must
   include that model's provider (for example `anthropic` or `openai`). If
   the needed login is missing on every candidate, stop and tell the user.

3. **Name the task**: short, lowercase, dashes, at most 32 characters
   (e.g. `bench-compaction`). It must not be in use (`hc-task ps --all`).

4. **Write the brief** to a temporary file. The remote agent knows nothing
   about this conversation, so make it self-contained:
   - the goal, and what "done" looks like;
   - the relevant files, commands, prior findings and constraints from this
     conversation;
   - for experiments: what to measure, how many runs, and how to report it;
   - anything it must not do.
   Do not repeat the generic rules (worktree, commits, RESULTS.md, shared
   machine); `hc-task` adds those.

5. **Dispatch** from inside the repository:
   `hc-task dispatch [--model <provider/model>] <machine> <task> <brief-file>`.
   Uncommitted changes are included automatically as a snapshot commit; the
   local working tree is not touched. Use `--repo <dir>` for another
   repository. If the output warns that the agent is waiting for input, read
   its screen (`hc read <machine>/<task>`) and tell the user what it asks.

6. **Report** the machine, model, task name, and how to follow up:
   `hc attach <machine>/<task>` to watch or steer it, `/collect <task>` for
   results. Do not wait for the task to finish unless the user asked you to
   stay with it. Then use `hc wait <machine>/<task> --timeout <s>` and
   `hc-task ps` instead of sleep (workers report progress through their
   RESULTS.md, so read the STATUS column; ACTIVITY is usually `-`). While you
   stay, hc may notify you that a worker exited: check it with `hc read`, and
   answer only what the task already settles; ask the user otherwise.
