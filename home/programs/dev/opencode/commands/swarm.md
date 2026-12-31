---
description: Split work across several visible agents (e.g. "3 agents: find why compaction stalls")
agent: build
subagent: false
---
Load the `herdr` skill and follow its "Start a swarm" section. The user's
request: $ARGUMENTS

1. Split the work into independent parts. If it does not split cleanly, say so
   and recommend a single agent instead.
2. Show the plan before starting: each agent's name, scope, and whether it
   needs its own worktree. Wait for approval.
3. Give each agent its own herdr tab, and rename the tab to the agent's name.
4. When they finish, check their work, combine the results into one report,
   and point out where the agents disagree. Do not merge anything without
   asking.

If the request is empty, ask what to work on. If `$HC_TERMINAL_ID` is not set,
the skill does not apply: tell the user to run this from inside herdr.
