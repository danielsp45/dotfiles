# hc-task: dispatch coding agents to remote machines and collect their results.
#
# Layout on each remote machine (paths relative to the remote $HOME):
#   work/<repo>.git                     bare repository that receives the task branches
#   work/<repo>/<task>/                 git worktree on branch remote/<task>
#   work/<repo>/<task>/.hc-task/        TASK.md (instructions) and RESULTS.md (written
#                                       by the agent); ignored by git
#   work/<repo>/.tasks/<task>/meta      task metadata (key=value)
# The agent runs in an hc terminal named <task> with labels kind=dispatch,
# task, repo, branch and agent. It is started with --outlive-parent, so it
# keeps running when the dispatching agent or this machine goes away.

usage() {
  cat <<'EOF'
Usage: hc-task <command> [args]

  machines                         load, memory, free disk, agent logins and
                                   running tasks for every dispatch machine
  ps [--all]                       tasks on all connected machines (--all adds
                                   tasks whose terminal is gone)
  dispatch [options] <machine> <task> <prompt-file>
                                   snapshot the current repo (including
                                   uncommitted work), create a worktree on
                                   <machine> and start an agent there
      --model <provider/model>     model for the OpenCode worker (e.g.
                                   anthropic/claude-opus-5-5); default: the
                                   machine's own OpenCode default
      --cmd <command>              custom agent command instead of OpenCode,
                                   run with bash -lc in the worktree;
                                   {task_file} is replaced by the path of TASK.md
      --repo <dir>                 repository to snapshot (default: current)
      --force                      allow a machine that is not in the
                                   dispatch list
  collect <task>                   fetch remote/<task> into the local repo,
                                   save RESULTS.md, and print a report
  clean [--force] [--drop-branch] <task>
                                   stop the agent, remove its terminal,
                                   worktree and remote branch; --drop-branch
                                   also deletes the local branch

Task names: lowercase letters, digits and dashes (e.g. bench-lsm-compaction).

Dispatch machines: ~/.config/hc-task/machines lists the hc machines that take
new tasks, one per line (# starts a comment). Without it, every connected hc
machine does. ps, collect and clean always look at every connected machine,
so tasks on a machine removed from the list stay visible.
EOF
}

die() {
  printf 'hc-task: %s\n' "$*" >&2
  exit 1
}

warn() {
  printf 'hc-task: %s\n' "$*" >&2
}

ssh_opts=(-o BatchMode=yes -o ConnectTimeout=10)

short_host() {
  local h
  h=$(uname -n)
  printf '%s\n' "${h%%.*}"
}

valid_task() {
  [[ $1 =~ ^[a-z0-9][a-z0-9-]{0,31}$ ]] || die "invalid task name '$1' (use a-z, 0-9 and -, at most 32 characters)"
}

# Connected hc machines as "name<TAB>ssh-target" lines.
machines_tsv() {
  hc machine ls --json | jq -r '.machines[] | select(.state == "connected") | [.name, .target] | @tsv'
}

allow_file="${XDG_CONFIG_HOME:-$HOME/.config}/hc-task/machines"

# Machine names from the dispatch list, or nothing when there is no list.
allowed_machines() {
  [[ -f $allow_file ]] || return 0
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$allow_file" | grep -v '^$' || true
}

is_allowed() {
  [[ -f $allow_file ]] || return 0
  grep -qxF -- "$1" < <(allowed_machines)
}

# Connected machines that may take new tasks, as "name<TAB>ssh-target".
dispatch_machines_tsv() {
  local name target
  while IFS=$'\t' read -r name target; do
    if is_allowed "$name"; then printf '%s\t%s\n' "$name" "$target"; fi
  done < <(machines_tsv)
}

machine_target() {
  local name=$1 target
  target=$(hc machine ls --json | jq -r --arg n "$name" '.machines[] | select(.name == $n) | .target')
  [[ -n $target ]] || die "unknown machine '$name' (see: hc machine ls)"
  printf '%s\n' "$target"
}

# Runs the script on stdin on <target> with bash, with the Nix profiles on PATH.
remote() {
  local target=$1
  shift
  ssh "${ssh_opts[@]}" "$target" \
    'PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH" bash -s --' "$@"
}

# Dispatch terminals (live, or with --all also finished) as
# "machine<TAB>name<TAB>address<TAB>state".
terminals_tsv() {
  local flags=()
  [[ ${1:-} == --all ]] && flags=(--all)
  hc ls --label kind=dispatch "${flags[@]}" --json |
    jq -r '.terminals[] | [(.address | split("/") | if length > 1 then .[0] else "local" end), .name, .address, .state] | @tsv'
}

# What the agent in a terminal reports to hc: working, idle, done, blocked
# (with the reason), error, or "-" when the agent reports nothing (OpenCode
# usually does not; rely on the STATUS column from RESULTS.md).
activity() {
  hc get "$1" --json 2>/dev/null |
    jq -r '.status | if . == null then "-" elif .state == "blocked" and (.msg // "") != "" then "blocked: \(.msg)" else .state end' ||
    printf -- '-\n'
}

# Prints one line per task found on the machine:
# task, repo, created, status, commits since base, uncommitted files, last commit age
REMOTE_SCAN=$(
  cat <<'EOF'
shopt -s nullglob
for meta in "$HOME"/work/*/.tasks/*/meta; do
  task= repo= base= created=
  while IFS='=' read -r k v; do
    case $k in task) task=$v ;; repo) repo=$v ;; base) base=$v ;; created) created=$v ;; esac
  done <"$meta"
  wt="$HOME/work/$repo/$task"
  status=pending
  [[ -f $wt/.hc-task/RESULTS.md ]] && status=$(sed -n '1s/^[Ss]tatus:[[:space:]]*//p' "$wt/.hc-task/RESULTS.md")
  commits=- dirty=- last=-
  if [[ -d $wt ]]; then
    commits=$(git -C "$wt" rev-list --count "$base..HEAD" 2>/dev/null || echo '?')
    dirty=$(git -C "$wt" status --porcelain 2>/dev/null | wc -l)
    last=$(git -C "$wt" log -1 --format=%cr 2>/dev/null)
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$task" "$repo" "$created" "${status:-?}" "$commits" "$dirty" "$last"
done
EOF
)

cmd_machines() {
  local tmp name target
  tmp=$(mktemp -d)
  while IFS=$'\t' read -r name target; do
    remote "$target" >"$tmp/$name" 2>/dev/null <<'EOF' &
cores=$(nproc)
load=$(cut -d' ' -f1 /proc/loadavg)
mem=$(awk '/MemAvailable/ {printf "%.1fG", $2/1048576}' /proc/meminfo)
root=$(df -h --output=avail / | tail -1 | tr -d ' ')
nix=$(df -h --output=avail /nix 2>/dev/null | tail -1 | tr -d ' ')
home=$(df -h --output=avail "$HOME" | tail -1 | tr -d ' ')
if command -v opencode >/dev/null; then
  oc=$(opencode auth list 2>/dev/null | grep -v '^No authenticated' | awk -F'  +' '{print $1}' | sort -u | paste -sd, -)
else
  oc="not installed"
fi
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$cores" "$load" "$mem" "$root" "${nix:-$root}" "$home" "${oc:-none}"
EOF
  done < <(dispatch_machines_tsv)
  wait
  local running n
  running=$(terminals_tsv | awk -F'\t' '$4 == "live" {print $1}' | sort | uniq -c)
  {
    printf 'MACHINE\tCORES\tLOAD\tMEM-FREE\tROOT-FREE\tNIX-FREE\tHOME-FREE\tOPENCODE-LOGINS\tMY-TASKS\n'
    for f in "$tmp"/*; do
      [[ -e $f ]] || continue
      name=${f##*/}
      n=$(awk -v m="$name" '$2 == m {print $1}' <<<"$running")
      if [[ -s $f ]]; then
        printf '%s\t%s\t%s\n' "$name" "$(cat "$f")" "${n:-0}"
      else
        printf '%s\t(unreachable over ssh)\n' "$name"
      fi
    done
  } | column -t -s $'\t'
  rm -rf "$tmp"
  local m connected
  connected=$(machines_tsv | cut -f1)
  for m in $(allowed_machines); do
    if ! grep -qxF -- "$m" <<<"$connected"; then
      warn "note: $m is in $allow_file but not connected in hc"
    fi
  done
}

cmd_ps() {
  local show_all=0
  [[ ${1:-} == --all ]] && show_all=1
  local tmp name target
  tmp=$(mktemp -d)
  while IFS=$'\t' read -r name target; do
    remote "$target" <<<"$REMOTE_SCAN" >"$tmp/$name" 2>/dev/null &
  done < <(machines_tsv)
  wait
  local terms
  terms=$(terminals_tsv --all)
  {
    printf 'TASK\tMACHINE\tTERMINAL\tACTIVITY\tSTATUS\tCOMMITS\tUNCOMMITTED\tLAST-COMMIT\tREPO\tCREATED\n'
    local f task repo created status commits dirty last line term addr act
    for f in "$tmp"/*; do
      [[ -e $f ]] || continue
      name=${f##*/}
      while IFS=$'\t' read -r task repo created status commits dirty last; do
        line=$(awk -F'\t' -v m="$name" -v t="$task" '$1 == m && $2 == t {print $3 "\t" $4; exit}' <<<"$terms")
        addr=${line%%$'\t'*}
        term=${line#*$'\t'}
        [[ -z $line ]] && term=gone
        if [[ $show_all == 0 && $term == gone ]]; then continue; fi
        act=-
        [[ $term == live ]] && act=$(activity "$addr")
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$task" "$name" "$term" "$act" "$status" "$commits" "$dirty" "${last:--}" "$repo" "$created"
      done <"$f"
    done
  } | column -t -s $'\t'
  rm -rf "$tmp"
  local m
  for m in $(hc machine ls --json | jq -r '.machines[] | select(.state != "connected") | .name'); do
    warn "note: $m is not connected; its tasks are not listed"
  done
}

# Finds the machine that holds <task>: prints "name<TAB>target".
locate_task() {
  local task=$1 name target found=()
  while IFS=$'\t' read -r name target; do
    if ssh "${ssh_opts[@]}" "$target" "ls -d \"\$HOME\"/work/*/.tasks/$task" </dev/null >/dev/null 2>&1; then
      found+=("$name"$'\t'"$target")
    fi
  done < <(machines_tsv)
  [[ ${#found[@]} -eq 0 ]] && die "task '$task' not found on any connected machine"
  [[ ${#found[@]} -gt 1 ]] && die "task '$task' exists on several machines: ${found[*]}"
  printf '%s\n' "${found[0]}"
}

cmd_dispatch() {
  local repo_dir=. agent=opencode agent_cmd='' model='' force=0
  while [[ $# -gt 0 ]]; do
    case $1 in
      --repo) repo_dir=$2; shift 2 ;;
      --model) model=$2; shift 2 ;;
      --cmd) agent_cmd=$2; agent=custom; shift 2 ;;
      --force) force=1; shift ;;
      -*) die "unknown option $1" ;;
      *) break ;;
    esac
  done
  [[ $# -eq 3 ]] || die "usage: hc-task dispatch [--model provider/model | --cmd command] [--repo dir] [--force] <machine> <task> <prompt-file>"
  local machine=$1 task=$2 prompt_file=$3
  if [[ -n $model && $agent == custom ]]; then die "--model cannot be combined with --cmd"; fi
  if [[ -n $model && ! $model =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._:/#-]+$ ]]; then
    die "invalid model '$model' (use provider/model, e.g. anthropic/claude-opus-5-5)"
  fi
  valid_task "$task"
  [[ -s $prompt_file ]] || die "prompt file '$prompt_file' is missing or empty"
  if [[ $force == 0 ]] && ! is_allowed "$machine"; then
    die "machine '$machine' is not in the dispatch list ($allow_file); use --force to dispatch anyway"
  fi

  local state
  state=$(hc machine ls --json | jq -r --arg n "$machine" '.machines[] | select(.name == $n) | .state')
  [[ $state == connected ]] || die "machine '$machine' is not connected (state: ${state:-unknown})"
  local target
  target=$(machine_target "$machine")

  if [[ -n $(hc ls --all --label "task=$task" --json | jq -r '.terminals[].address') ]]; then
    die "a terminal for task '$task' already exists (see: hc ls --all --label task=$task)"
  fi

  if [[ $agent != custom ]]; then
    remote "$target" <<'EOF' || die "opencode is not installed or not signed in on $machine (see: hc-task machines)"
opencode auth list 2>/dev/null | grep -qv '^No authenticated'
EOF
  fi

  local root repo head tree base idx
  root=$(git -C "$repo_dir" rev-parse --show-toplevel) || die "'$repo_dir' is not inside a git repository"
  repo=$(basename "$root")
  head=$(git -C "$root" rev-parse HEAD)

  # Snapshot tracked and untracked (not ignored) files without touching the
  # working tree or the real index.
  idx=$(mktemp)
  cp "$(git -C "$root" rev-parse --path-format=absolute --git-path index)" "$idx"
  GIT_INDEX_FILE=$idx git -C "$root" add -A
  tree=$(GIT_INDEX_FILE=$idx git -C "$root" write-tree)
  rm -f "$idx"
  if [[ $tree == "$(git -C "$root" rev-parse 'HEAD^{tree}')" ]]; then
    base=$head
  else
    base=$(git -C "$root" commit-tree "$tree" -p "$head" -m "wip: snapshot of uncommitted work for task $task")
  fi

  local rhome
  rhome=$(ssh "${ssh_opts[@]}" "$target" 'printf %s "$HOME"') || die "cannot reach $machine over ssh ($target)"
  local wt="$rhome/work/$repo/$task"
  local task_file="$wt/.hc-task/TASK.md" results="$wt/.hc-task/RESULTS.md"

  remote "$target" "$repo" "$task" <<'EOF' || die "remote preparation failed on $machine"
set -eu
repo=$1 task=$2
if [ -e "$HOME/work/$repo/.tasks/$task" ] || [ -e "$HOME/work/$repo/$task" ]; then
  echo "task '$task' already exists in ~/work/$repo" >&2
  exit 1
fi
mkdir -p "$HOME/work"
[ -d "$HOME/work/$repo.git" ] || git init -q --bare "$HOME/work/$repo.git"
EOF

  printf 'Sending %s (%s) to %s...\n' "$repo" "$(git -C "$root" rev-parse --short "$base")" "$machine"
  git -C "$root" push -q "$target:work/$repo.git" "$base:refs/heads/remote/$task" ||
    die "git push to $machine failed"

  local created
  created=$(date -u +%Y-%m-%dT%H:%MZ)
  remote "$target" "$repo" "$task" "$base" "$head" "$created" "$(short_host)" "$agent" "${model:--}" <<'EOF' || die "worktree setup failed on $machine"
set -eu
repo=$1 task=$2 base=$3 head=$4 created=$5 origin=$6 agent=$7 model=$8
git -C "$HOME/work/$repo.git" worktree add -q "$HOME/work/$repo/$task" "remote/$task"
mkdir -p "$HOME/work/$repo/$task/.hc-task" "$HOME/work/$repo/.tasks/$task"
exclude="$HOME/work/$repo.git/info/exclude"
mkdir -p "${exclude%/*}"
grep -qxF '/.hc-task/' "$exclude" 2>/dev/null || echo '/.hc-task/' >>"$exclude"
printf 'task=%s\nrepo=%s\nbranch=remote/%s\nbase=%s\nhead=%s\ncreated=%s\norigin=%s\nagent=%s\nmodel=%s\n' \
  "$task" "$repo" "$task" "$base" "$head" "$created" "$origin" "$agent" "$model" >"$HOME/work/$repo/.tasks/$task/meta"
EOF

  {
    cat <<EOF
# Task: $task

Dispatched $created from $(short_host). You are running unattended on $machine.

- Working directory: $wt (git worktree of $repo, branch remote/$task)
- Results file: $results

## Rules

1. Work only inside the working directory. Outside it, write only temporary
   files under \${TMPDIR:-/tmp}.
2. Commit your work as you go on branch remote/$task with clear messages. Never
   push, switch branches, or rewrite existing commits. The .hc-task folder is
   ignored by git: do not commit it.
3. Nobody is watching and nobody will answer questions. Never wait for input.
   If you are blocked, explain why in the results file with Status: blocked,
   then stop.
4. Create the results file right away with Status: running and keep it current.
   When finished, set Status: done (or failed) and commit any remaining work.
5. Results file format: the first line is exactly "Status: running", "Status:
   done", "Status: blocked" or "Status: failed". Then these sections: Summary,
   What I did, Results (numbers, how to reproduce), Commits, Open questions.
6. This machine is shared. Check the load (nproc, uptime) before heavy jobs, use
   at most half of the cores unless the task says otherwise, and watch free disk
   space (df -h / \$HOME).

## Task

EOF
    cat "$prompt_file"
  } | ssh "${ssh_opts[@]}" "$target" "cat >'$task_file'"

  local kickoff="Read .hc-task/TASK.md and carry out the task it describes. Follow its rules exactly."
  case $agent in
    opencode)
      # --auto approves everything not explicitly denied, so the agent never
      # stops for approval. The model, if given, overrides the machine default
      # through an inline config.
      agent_cmd="exec opencode --auto --prompt '$kickoff'"
      if [[ -n $model ]]; then
        agent_cmd="export OPENCODE_CONFIG_CONTENT='{\"model\":\"$model\"}'; $agent_cmd"
      fi
      ;;
    custom)
      agent_cmd=${agent_cmd//\{task_file\}/$task_file}
      ;;
  esac
  # Worker commits are not the user's: never sign them (the signing key usually
  # isn't on the remote machine, which would make every commit fail).
  agent_cmd="export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=false HC_TASK_FILE='$task_file'; $agent_cmd"

  local addr
  addr=$(hc run --bg --json --on "$machine" --outlive-parent --name "$task" --cwd "$wt" \
    --label kind=dispatch --label "task=$task" --label "repo=$repo" --label "branch=remote/$task" --label "agent=$agent" \
    -- bash -lc "$agent_cmd" | jq -r '.address') || die "could not start the agent on $machine"

  cat <<EOF
Dispatched task '$task' to $machine (${model:-default model}).
  terminal  $addr   (hc attach $addr to watch or steer it)
  activity  $(activity "$addr")
  worktree  $wt
  results   $results
  base      $(git -C "$root" rev-parse --short "$base")$([[ $base != "$head" ]] && printf ' (snapshot of uncommitted work on %s)' "$(git -C "$root" rev-parse --short "$head")")
Check progress with: hc-task ps    Collect with: hc-task collect $task
EOF
}

cmd_collect() {
  [[ $# -eq 1 ]] || die "usage: hc-task collect <task>"
  local task=$1 loc name target
  valid_task "$task"
  loc=$(locate_task "$task")
  name=${loc%%$'\t'*}
  target=${loc#*$'\t'}

  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || die "run collect inside the repository the task was dispatched from"
  local meta repo base head agent model
  meta=$(ssh "${ssh_opts[@]}" "$target" "cat \"\$HOME\"/work/*/.tasks/$task/meta")
  repo=$(sed -n 's/^repo=//p' <<<"$meta")
  base=$(sed -n 's/^base=//p' <<<"$meta")
  head=$(sed -n 's/^head=//p' <<<"$meta")
  agent=$(sed -n 's/^agent=//p' <<<"$meta")
  model=$(sed -n 's/^model=//p' <<<"$meta")
  [[ $repo == "$(basename "$root")" ]] || die "task '$task' belongs to repo '$repo', but you are in '$(basename "$root")'"

  git -C "$root" fetch -q "$target:work/$repo.git" "+refs/heads/remote/$task:refs/heads/remote/$task" ||
    die "fetching remote/$task from $name failed"

  local save
  save="$(git -C "$root" rev-parse --path-format=absolute --git-common-dir)/hc-task/$task"
  mkdir -p "$save"
  printf '%s\n' "$meta" >"$save/meta"
  ssh "${ssh_opts[@]}" "$target" "cat \"\$HOME/work/$repo/$task/.hc-task/RESULTS.md\"" >"$save/RESULTS.md" 2>/dev/null ||
    printf 'Status: pending\n\n(the agent has not written RESULTS.md yet)\n' >"$save/RESULTS.md"

  local addr term act dirty
  addr=$(hc ls --all --label "task=$task" --json | jq -r '.terminals[0].address // ""')
  term=gone act=-
  if [[ -n $addr ]]; then
    term=$(hc get "$addr" --json | jq -r '.state')
    [[ $term == live ]] && act=$(activity "$addr")
  fi
  dirty=$(ssh "${ssh_opts[@]}" "$target" "git -C \"\$HOME/work/$repo/$task\" status --short 2>/dev/null" || true)

  printf '== Task %s on %s (agent: %s, model: %s, terminal: %s, activity: %s)\n' "$task" "$name" "${agent:-?}" "${model:--}" "$term" "$act"
  printf 'Local branch: remote/%s   base: %s' "$task" "$(git -C "$root" rev-parse --short "$base")"
  if [[ $base != "$head" ]]; then
    printf ' (snapshot of uncommitted work on top of %s)' "$(git -C "$root" rev-parse --short "$head")"
  fi
  printf '\nSaved results: %s/RESULTS.md\n\n== RESULTS.md\n' "$save"
  cat "$save/RESULTS.md"
  printf '\n== Commits since base (git log %s..remote/%s)\n' "${base:0:9}" "$task"
  git -C "$root" log --oneline "$base..remote/$task" || true
  printf '\n== Changes since base\n'
  git -C "$root" diff --stat "$base" "remote/$task" || true
  if [[ -n $dirty ]]; then
    printf '\n== Uncommitted in the remote worktree (not collected)\n%s\n' "$dirty"
  fi
  if [[ $term == live ]]; then
    printf '\n== Agent screen (last lines)\n'
    hc read "$addr" --lines 0 2>/dev/null | grep -v '^[[:space:]]*$' | tail -15 || true
  fi
}

cmd_clean() {
  local force=0 drop=0
  while [[ $# -gt 0 ]]; do
    case $1 in
      --force) force=1; shift ;;
      --drop-branch) drop=1; shift ;;
      -*) die "unknown option $1" ;;
      *) break ;;
    esac
  done
  [[ $# -eq 1 ]] || die "usage: hc-task clean [--force] [--drop-branch] <task>"
  local task=$1 loc name target
  valid_task "$task"
  loc=$(locate_task "$task")
  name=${loc%%$'\t'*}
  target=${loc#*$'\t'}

  remote "$target" "$task" "$force" <<'EOF' || die "clean aborted"
set -eu
task=$1 force=$2
meta=$(ls "$HOME"/work/*/.tasks/"$task"/meta)
repo=$(sed -n 's/^repo=//p' "$meta")
wt="$HOME/work/$repo/$task"
if [ -d "$wt" ] && [ "$force" != 1 ] && [ -n "$(git -C "$wt" status --porcelain)" ]; then
  echo "the worktree $wt has uncommitted changes; collect them first or use --force" >&2
  git -C "$wt" status --short >&2
  exit 1
fi
EOF

  local addr
  for addr in $(hc ls --all --label "task=$task" --json | jq -r '.terminals[].address'); do
    hc kill "$addr" >/dev/null 2>&1 || true
    hc rm "$addr" >/dev/null 2>&1 || true
  done

  remote "$target" "$task" <<'EOF' || die "remote cleanup failed on $name"
set -eu
task=$1
meta=$(ls "$HOME"/work/*/.tasks/"$task"/meta)
repo=$(sed -n 's/^repo=//p' "$meta")
git -C "$HOME/work/$repo.git" worktree remove --force "$HOME/work/$repo/$task" 2>/dev/null || rm -rf "$HOME/work/$repo/$task"
git -C "$HOME/work/$repo.git" worktree prune
git -C "$HOME/work/$repo.git" branch -q -D "remote/$task" 2>/dev/null || true
rm -rf "$HOME/work/$repo/.tasks/$task"
EOF
  printf 'Cleaned task %s on %s.\n' "$task" "$name"

  if [[ $drop == 1 ]] && git rev-parse --verify -q "refs/heads/remote/$task" >/dev/null; then
    git branch -q -D "remote/$task" && printf 'Deleted local branch remote/%s.\n' "$task"
  fi
}

main() {
  local cmd=${1:-}
  [[ $# -gt 0 ]] && shift
  case $cmd in
    machines) cmd_machines "$@" ;;
    ps) cmd_ps "$@" ;;
    dispatch) cmd_dispatch "$@" ;;
    collect) cmd_collect "$@" ;;
    clean) cmd_clean "$@" ;;
    -h | --help | help | '') usage ;;
    *) usage >&2; exit 2 ;;
  esac
}

main "$@"
