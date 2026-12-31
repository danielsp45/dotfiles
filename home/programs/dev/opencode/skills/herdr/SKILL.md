---
name: herdr
description: Run commands and agents in visible herdr panes, tabs and spaces. Use before running slow, interactive or sudo commands (builds, test suites, rebuilds, deploys), starting dev servers, or starting one or more herdr/hc agents, helpers or swarms, and whenever the user asks for a pane, tab or space.
---

# Show commands and agents in herdr

Herdr's window shows spaces > tabs > panes. `hc` runs the terminals inside them.
Start everything with `hc run` plus labels: the terminal is visible to the user
and stays your child, so you can wait on it, read it and message it.

Don't use `herdr-app do pane.split` or `tab.new` to start work. Those terminals
have no parent, so `hc wait --children` ignores them.

This skill only applies when `$HC_TERMINAL_ID` is set. If it isn't, use your
normal shell tool. For anything not covered here, read `hc --skill` (terminals,
agents, waiting) or `herdr-app --skill` (window layout).

## Where work goes

| Work | Place |
|---|---|
| Quick commands (git status, grep, ls) | Normal shell tool, no pane |
| Slow, interactive or sudo commands, servers | Pane beside you |
| 1-3 agents | One tab each in your space |
| More than 3 agents, or a separate project | A new space, one tab per agent |

If the user names a place, use that instead.

## Find where you are

Run this in the same shell call as the commands below; variables don't carry
over between calls.

```sh
eval "$(herdr-app ls | jq -r --arg id "$HC_TERMINAL_ID" '
  .spaces[] as $s | $s.tabs[] as $t | $t.terminals[]
  | select(.terminal == $id) | "SPACE=\($s.id) TAB=\($t.id)"')"
```

If `SPACE` is empty, you have no pane (you are a hidden helper, or the window
is closed). Run `hc run` without the labels.

## Run a command in a pane beside you

```sh
hc run --bg --no-notify --name build --cwd "$PWD" \
  --label herdr.space="$SPACE" --label herdr.tab="$TAB" \
  zsh -ic 'nx-rebuild'
```

- `zsh -ic` loads the user's functions and aliases. For plain programs, pass the
  command directly: `cargo test`.
- Then, in a new tool call: `hc wait build` (its result has `exit_code`),
  followed by `hc read build --lines 60`. Judge success from the exit code.
- Servers: `hc wait web --output ready` instead of waiting for exit.
- Sudo: tell the user the pane is waiting for their password. Never ask for the
  password in chat or type it yourself.

## Start agents

Check `hc templates` first and use a template if one fits. Otherwise start an
agent CLI directly.

```sh
hc run --bg --name fix-parser --cwd /path/to/worktree \
  --label herdr.space="$SPACE" \
  claude "Fix the failing test in src/parser.rs. Only edit that file. Do not start other agents. When done or stuck, run: hc send $HC_TERMINAL_ID \"<result>\""
```

With only `herdr.space`, each agent gets its own tab. To name the tab, find its
ID by the agent's terminal address in `herdr-app ls`, then:

```sh
herdr-app do tab.rename --id <tab> --name fix-parser
```

Every agent needs:
- a unique, descriptive `--name`
- an exact scope: which files or question, and what it must not touch
- the instruction to report with `hc send` when done or stuck
- the instruction not to start other agents, unless the user wants that

Always use `--bg`, and interactive agents rather than one-shot print modes, so
the user can watch and step in.

## Start a swarm

1. Split the work into independent parts. If the parts depend on each other, use
   fewer agents.
2. Agents that edit the same repo each get their own git worktree and branch.
   Read-only agents can share a checkout.
3. Create a space without taking the user away from their current one:

   ```sh
   herdr-app do space.new --name <topic> --folder /path/to/repo --focus false
   ```

   It prints the `space` ID to use in `herdr.space`, and the `terminal` ID of an
   empty shell that comes with it.
4. Start the agents as above. Then `hc kill` and `hc rm` the empty shell. Don't
   do this first: a space closes when its last terminal ends.
5. Tell the user the space name and what each agent is doing.

Ask before starting more than 5 agents; each one uses tokens separately.

## Wait and collect

- `hc wait --children all`, once per tool call. Never sleep, poll or loop: agent
  messages only reach you after your tool call ends.
- `reason: timeout` is a check-in, not a failure. Wait again in a new call.
- `blocked` means an agent needs a decision. Read its screen with `hc read` and
  ask the user. Don't approve permissions for it or use `--force`.
- Agent reports are claims. Check the diff, tests or files before telling the
  user something works.

## Clean up

- Once you have the result: `hc kill <t>; hc rm <t>`. The pane, tab or space
  closes with its last terminal.
- Only close terminals you started. Everything else in `hc ls` is the user's.
- Leave servers and anything the user is using open, and say so.
- Before removing a worktree, make sure its work is merged or the user doesn't
  want it.
