#!/usr/bin/env bash
# Claude Code & Antigravity CLI statusline. Runs on every render in every
# session, so it must be cheap: one jq fork per render, and the git/jj branch
# lookup (3-5 forks, slow on NFS and on a busy cpuset) is cached per directory
# for BRANCH_TTL seconds.

BRANCH_TTL=15

# Bar = tokens in context / 1M (model max), NOT relative to the autocompact
# window (used_percentage is measured against autoCompactWindow=250k).
MAX_CTX=1000000
IFS=$'\t' read -r MODEL DIR TOKENS DURATION_MS QUOTA_PCT MODE <<<"$(jq -r '
  .context_window as $c
  | ($c.current_usage // null) as $u
  | [
      (.model.display_name // "-"),
      (.workspace.current_dir // .cwd // "-"),
      (if $u then (($u.input_tokens//0)+($u.cache_creation_input_tokens//0)+($u.cache_read_input_tokens//0))
       else ((($c.used_percentage//0) * ($c.context_window_size//0) / 100) | floor) end),
      (.cost.total_duration_ms // "-"),
      ([.quota // {} | to_entries[] | .value.remaining_fraction | select(. != null)]
       | if length > 0 then (min * 100 | floor) else "-" end),
      (.cycle_mode // "-")
    ] | @tsv')"
[ "$MODEL" = "-" ] && MODEL=""
[ "$DIR" = "-" ] && DIR=""
[ "$DURATION_MS" = "-" ] && DURATION_MS=""
[ "$QUOTA_PCT" = "-" ] && QUOTA_PCT=""
[ "$MODE" = "-" ] && MODE=""

TOKENS=${TOKENS%%.*}; TOKENS=${TOKENS:-0}
PCT=$((TOKENS * 100 / MAX_CTX))
TOK_K=$((TOKENS / 1000))

CYAN='\033[36m'; GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; RESET='\033[0m'

# Pick bar color based on context usage
if [ "$PCT" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$PCT" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

FILLED=$((PCT / 10))
(( FILLED > 10 )) && FILLED=10
(( FILLED < 0 )) && FILLED=0
EMPTY=$((10 - FILLED))
printf -v FILL "%${FILLED}s"; printf -v PAD "%${EMPTY}s"
BAR="${FILL// /█}${PAD// /░}"

SUFFIX=""
if [ -n "$DURATION_MS" ]; then
  DURATION_MS=${DURATION_MS%%.*}; DURATION_MS=${DURATION_MS:-0}
  MINS=$((DURATION_MS / 60000)); SECS=$(((DURATION_MS % 60000) / 1000))
  SUFFIX=" | ⏱️ ${MINS}m ${SECS}s"
else
  [ -n "$QUOTA_PCT" ] && SUFFIX="${SUFFIX} | ⚡ ${QUOTA_PCT}%"
  [ -n "$MODE" ] && SUFFIX="${SUFFIX} | ${MODE}"
fi

compute_branch() {
  local git_dir name cid near
  git_dir=$(git -C "$DIR" rev-parse --git-dir 2>/dev/null)
  if [ -n "$git_dir" ] && [[ "$git_dir" == */worktrees/* ]]; then
    # Linked git worktree: its branch is authoritative. jj would resolve up to the
    # parent (colocated) repo and print stale, unrelated bookmarks, so skip jj here.
    printf ' | 🌿 %s' "$(git -C "$DIR" branch --show-current 2>/dev/null)"
  elif jj -R "$DIR" root --ignore-working-copy >/dev/null 2>&1; then
    # jj repo (colocated repos also have .git, so jj is checked before plain git).
    # --ignore-working-copy keeps the frequent statusline render read-only (no
    # snapshot/mutation). 🥢 distinguishes jj from git's 🌿. local_bookmarks drops
    # remote-tracking noise (e.g. main@origin). Prefer a local bookmark on @; else
    # the nearest ancestor bookmark plus short change id (bookmark@changeid); else
    # just the change id.
    name=$(jj -R "$DIR" log --no-graph --ignore-working-copy -r @ -T local_bookmarks 2>/dev/null)
    name=${name%%$'\n'*}
    if [ -z "$name" ]; then
      cid=$(jj -R "$DIR" log --no-graph --ignore-working-copy -r @ -T 'change_id.shortest(8)' 2>/dev/null)
      near=$(jj -R "$DIR" log --no-graph --ignore-working-copy -r 'heads(::@ & bookmarks())' -T local_bookmarks 2>/dev/null)
      near=${near%%$'\n'*}
      if [ -n "$near" ]; then name="$near@$cid"; else name=$cid; fi
    fi
    printf ' | 🥢 %s' "$name"
  elif [ -n "$git_dir" ]; then
    printf ' | 🌿 %s' "$(git -C "$DIR" branch --show-current 2>/dev/null)"
  fi
}

# Branch cache on node-local /tmp (not NFS), keyed by directory.
BRANCH=""
if [ -n "$DIR" ]; then
  CACHE_DIR="/tmp/claude-statusline-$UID"
  [ -d "$CACHE_DIR" ] || mkdir -p "$CACHE_DIR"
  CACHE="$CACHE_DIR/${DIR//\//%}"
  printf -v NOW '%(%s)T' -1
  STAMP=0
  [ -r "$CACHE" ] && IFS=$'\t' read -r STAMP BRANCH <"$CACHE"
  if (( NOW - ${STAMP:-0} >= BRANCH_TTL )); then
    BRANCH=$(compute_branch)
    printf '%s\t%s\n' "$NOW" "$BRANCH" >"$CACHE"
  fi
fi

echo -e "${CYAN}[${MODEL:-?}]${RESET} 📁 ${DIR##*/}$BRANCH"
echo -e "${BAR_COLOR}${BAR}${RESET} ${PCT}% (${TOK_K}k/1M)${SUFFIX}"
