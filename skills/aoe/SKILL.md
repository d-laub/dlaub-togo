---
name: aoe
description: Use when launching, monitoring, inspecting, or controlling AI coding agents (Claude Code, OpenCode, Codex, Antigravity, Pi, etc.) via Agent of Empires (`aoe`), managing parallel git-worktree or sandboxed agent sessions, reading pane output or ACP structured transcripts, or coordinating independent agent sessions. Prefer `aoe` over raw `tmux` for coding-agent management.
---

# Agent of Empires (`aoe`)

`aoe` creates, monitors, and controls AI coding agent sessions across two substrates: **tmux terminal panes** and **ACP structured-view workers** (`aoe acp`). Prefer `aoe` over raw `tmux` whenever managing coding agents so status tracking, worktrees, groups, profiles, and output capture stay in sync.

Run `aoe --help` or `aoe <subcommand> -h` when checking flags — `aoe` evolves quickly.

## When to Use

- Launching one or more AI coding agents on repositories (including parallel git worktrees or container sandboxes).
- Monitoring agent progress (`running` / `waiting` / `idle` / `error`) and capturing output or structured transcripts.
- Sending prompts to running sessions, organizing sessions into groups/profiles, or queuing suggested sessions for a human.

**Don't use for:** general `tmux` window/pane management unrelated to coding agents.

## Core Concepts

- **Session:** An agent instance with an `id`, `title`, `tool`, `path`, `group`, `profile`, and substrate (tmux or ACP).
- **State vs. Status:**
  - `state` (persisted): `live`, `archived`, or `trashed`.
  - `status` (live runtime): `running`, `waiting`, `idle`, `stopped`, `error`, `starting`, or `unknown`.
  - An archived session can still be `running`; a trashed session stays in `aoe list` until purged. Always check `state` before treating a row as active.
- **Group:** Named folder for sessions; supports nesting with `/` (e.g., `backend/api`).
- **Profile:** Isolated workspace with its own sessions and config. Select with `-p <name>` or `AGENT_OF_EMPIRES_PROFILE` (`-p` wins). Unknown profile names are **refused**, never auto-created — run `aoe profile create <name>` first.

## Adding & Launching Sessions

```bash
# Add and launch immediately (-l is required to start; omit to create Stopped)
aoe add /path/to/repo -t "API work" -g backend -l

# Specify the agent explicitly (--tool for named built-in/custom agent, -c for raw command)
aoe add . -t "claude session" --tool claude -l

# Parallel git worktree on a new branch (-b), YOLO mode (-y), launched (-l)
# Omit -b to check out an existing branch
aoe add /path/to/repo -t "fix-123" -w fix/issue-123 -b -y -l

# Stack a new worktree branch onto a feature branch instead of the repo default
aoe add /path/to/repo -t "fix-124" -w fix/issue-124 -b --base-branch fix/issue-123 -l

# Fork an existing session's conversation into a new independent session
aoe add . -t "alt approach" --fork-from "fix-123" -l

# Ephemeral scratch directory (<app_dir>/scratch/<id>/); mutually exclusive with -w
aoe add --scratch -t "quick experiment" --tool claude -l

# Container sandbox (-s) or force host execution (--no-sandbox)
aoe add . -t "sandboxed" -s -l
aoe add . -t "host-only" --no-sandbox -l

# Sub-session (inherits group, not worktree or path)
aoe add . -t "sub task" -P <parent-id> -l
```

### Non-obvious `aoe add` rules

- **Registered project `default_tool` outranks profile `default_tool`.** Adding a session in a registered project without `--tool` launches that project's default agent. Pass `--tool` explicitly whenever the task needs a specific agent.
- **`path` is canonicalized, never resolved back to the main repo.** Passing a worktree path as `<path>` silently creates a bogus project rooted in that worktree. Pass the main/registered repo path (`aoe project list`) plus `-w <branch>`.
- **`--repo` / `--project` add *extra* repos** to a multi-repo workspace (with `--repo-base <repo>=<branch>` for per-repo base branches); they do not select the primary target.
- **`-w <branch> -b` starts from the repo's default branch** (`worktree.default_base_branch`, or remote `HEAD` / `main` / `master`, fetched first) — **not** the currently checked-out branch. Pass `--base-branch` to branch off a feature branch.
- **Sandboxed sessions (`-s`) only see mounted paths:** the project, agent store/credentials, `~/.gitconfig`, and configured `extra_volumes`. Work needing host-only resources (keychain, sockets, paths outside the project) must run without `-s` (or with `--no-sandbox`).

## Listing, Status & Inspection

```bash
# Persisted session metadata (NO live status field)
aoe list
aoe list --json
aoe list --json --state=live     # skip archived and trashed rows
aoe list --all                   # across all profiles

# Substrate-agnostic live runtime view (tmux panes + ACP workers)
aoe ps
aoe ps --json                    # add --tmux or --acp to filter, --dead for orphans, --watch to stream

# Aggregate status counts
aoe status --json                # {waiting, running, idle, stopped, error, total}
aoe status -q                    # waiting count only (for scripts)

# Single-session metadata (includes live status + state)
aoe session show <id-or-title> --json

# Capture tmux pane output (auto-detects current session when run inside aoe tmux)
aoe session capture <id-or-title> --json
aoe session capture <id-or-title> -n 100 --strip-ansi
aoe session current --json       # inside an aoe tmux pane
```

### JSON shapes & timestamp semantics

`aoe list --json` returns static metadata (`id`, `title`, `path`, `group`, `tool`, `command`, `profile`, `state`, `created_at`, `workspace_repos`; `worktree` only for worktree-backed sessions; `command` omitted when empty). It does **not** include live `status` — use `aoe ps --json`, `aoe status --json`, `aoe session show --json`, or `aoe session capture --json`.

`aoe session capture --json` returns `id`, `title`, `status`, `tool`, `content`, `lines`.
`aoe session show --json` adds `default_name`, `path`, `group`, `command`, `state`, `profile`, and (for sub-sessions) `parent_session_id`.

State timestamps (`archived_at`, `trashed_at`, `pinned_at`, `snoozed_until`) are independent:
- Trashing leaves `archived_at` intact, so an archived-then-trashed session carries both keys and reports `state: "trashed"`.
- `archived_at` clears on `aoe session unarchive` or `pin` (not `restart`); `trashed_at` clears only on `aoe session restore`.
- `snoozed_until` is omitted once expired or cleared (by `aoe send`, `archive`, `unsnooze`, or `pin`).
- Always key off `state` rather than caching timestamps.

**Scrollback limit:** `aoe session capture -n` is bounded by tmux `history-limit` (2000 lines by default), and TUI redraws leave little of long turns in scrollback. For long reports, ask the agent to write a file in its worktree and read it from the host using `path` from `aoe session show --json`.

## Sending Prompts & Waiting

```bash
aoe send <id-or-title> "message"
aoe send <id-or-title> "message" --no-revive   # fail instead of reviving a stopped session

# Native blocking wait (tmux sessions only; exits 0=match, 124=timeout, 1=stopped)
aoe session wait <id-or-title> --until idle --until waiting --until error --timeout 300000
```

### Safe delivery checklist

1. **Check before dispatching:** run `aoe list --json --state=live` / `aoe ps --json` first. Verify ID, profile, and state; one task per session. Do not hijack or revive an unrelated session to deliver a message.
2. **Wait for the agent's prompt before `aoe send`:** `aoe send` auto-revives stopped sessions (unless `--no-revive`), waits at most 5s, and sends anyway — early messages are dropped or left unsubmitted. Because `status` also reports `idle` on a blank/unrecognized pane before an agent draws, poll capture until ready (for Claude Code, also require its `❯` input line):

```bash
ready=
for _ in $(seq 60); do
  out=$(aoe session capture "fix-123" --json --strip-ansi) || { echo "capture failed" >&2; exit 1; }
  st=$(printf '%s\n' "$out" | jq -er .status) || { echo "unreadable capture" >&2; exit 1; }
  if [ "$st" = idle ] && printf '%s\n' "$out" | jq -r .content | grep -q '^[[:space:]]*❯'; then
    ready=1; break
  fi
  sleep 2
done
[ -n "$ready" ] || { echo "fix-123 not ready after 120s" >&2; exit 1; }
aoe send "fix-123" "Fix issue #123 and open a PR"
```

3. **Verify pickup after sending:** confirm `status` transitions to `running` or the message appears in the transcript above the input box. Messages ≥16 bytes or containing newlines are bracketed-pasted (Claude Code may show `[Pasted text #1 ...]`). Ignore dimmed autocomplete text in Claude Code's input box — it was not submitted.
4. **Do not type into dialogs or impersonate the user:** inspect `capture` first; if a session is `waiting` on a permission/approval prompt, treat it as a human decision unless explicitly authorized. Keep peer agent messages distinct from user approval or scope authority.
5. **Archived sessions reject `aoe send`** until `aoe session unarchive <id>`.

## ACP Structured-View Workers (`aoe acp`)

For structured-view sessions managed by the daemon (no tmux pane scraping):

```bash
aoe acp doctor                         # verify Node, configured agents, provider auth
aoe acp prompt <id> "message"          # send a prompt
aoe acp history <id>                   # print persisted transcript
aoe acp status <id>                    # live seq & retention status
aoe acp tail <id>                      # stream JSON-line events
aoe acp logs <id>                      # tail runner log
aoe acp approve <id> [--always|--deny|--option <opt>]
aoe acp cancel <id>                    # cancel in-flight prompt
aoe acp stop <id>                      # stop worker (use this or `aoe rm`, NOT `aoe session stop`)
aoe acp restart <id>
aoe acp switch-agent <id> <agent>      # hand off to another ACP agent (keeps transcript)
aoe acp switch-account <id> <account>  # resume same Claude conversation on another account
aoe acp switch-provider <id> <prov>    # re-route idle Claude session to another provider
```

## Lifecycle, Organizing, Daemon & Cleanup

```bash
# Session lifecycle (tmux)
aoe session start|stop|restart|attach <id-or-title>
aoe session rename <id> -t "new title"
aoe session rename <id> -g "new/group"
aoe session archive <id>               # tears down tmux (--no-kill to keep); preserves worktree/container
aoe session unarchive|restore|pin|unpin|hide|unhide|snooze|unsnooze <id>
aoe session import [path]              # import existing Claude Code sessions (--structured for ACP)
aoe session set-base <id> <ref>        # set per-session diff base branch (stacked PRs)

# Groups, profiles, projects, worktrees
aoe group create|list|delete <group>   # `aoe group move <id> <group>`
aoe profile list|create|delete|default [name]
aoe project list|add|edit|remove [path]
aoe worktree list | info <id> | cleanup -f

# Daemon & web dashboard
aoe daemon start|stop|status|restart   # aliases for `aoe serve --no-open/--stop/--status/--restart`
aoe url                                # print running daemon URL

# Queue a suggested session for the human in TUI/dashboard
aoe suggest "Audit flaky tests" --prompt "Investigate CI flakes in tests/auth" --project myrepo

# Removing sessions
aoe remove <id-or-title>               # alias: `aoe rm`; moves to trash (worktree -> .aoe-trash/<id>)
aoe session restore <id-or-title>      # undo trash
aoe remove <id-or-title> --purge --delete-worktree --force   # irreversible teardown
# Also: --delete-branch, --keep-container, --keep-scratch (all apply with --purge except --keep-scratch)
```

With `session.delete_to_trash` enabled (default), `aoe rm` stops the agent, sets `state: "trashed"`, and moves managed worktrees into `.aoe-trash/<id>`. `--delete-worktree`, `--delete-branch`, and `--keep-container` only apply with `--purge`. Sandboxed worktree moves can fail with `Permission denied`; `aoe` logs `left worktree in place` and still trashes the session.

## Parallel Worktree Workflow

```bash
# 1. Fan out isolated worktree sessions
aoe add /path/to/repo -t "issue-100" -w fix/issue-100 -b --tool claude -l
aoe add /path/to/repo -t "issue-101" -w fix/issue-101 -b --tool claude -l

# 2. Wait on one session natively (tmux)
aoe session wait "issue-100" --until idle --until waiting --until error --timeout 600000

# 3. Or poll all sessions until none are running/waiting
while true; do
  status=$(aoe status --json)
  running=$(echo "$status" | jq '.running')
  waiting=$(echo "$status" | jq '.waiting')
  error=$(echo "$status" | jq '.error')
  [ "$error" -gt 0 ] && { echo "$error session(s) in error" >&2; exit 1; }
  [ "$running" -eq 0 ] && [ "$waiting" -eq 0 ] && break
  sleep 30
done

# 4. Always confirm actual results via capture (idle also counts starting/unknown)
for id in $(aoe list --json --state=live | jq -r '.[].id'); do
  echo "=== $id ==="
  aoe session capture "$id" -n 100 --strip-ansi
done
```

## Common Pitfalls

| Pitfall | Fix |
|---|---|
| Expecting `aoe list --json` to include live `status` | `list` is static metadata only. Use `aoe ps --json`, `aoe status --json`, `aoe session show --json`, or `aoe session capture --json`. |
| Using raw `tmux` to start/stop/kill agents | Bypasses `aoe` tracking and leaves metadata stale. Use `aoe session start/stop/restart` or `aoe rm`. |
| Forgetting `-l` / `--launch` on `aoe add` | `aoe add` creates a `stopped` session unless `-l` is passed (or followed by `aoe session start`). |
| Omitting `--tool` in a registered project | Registered project's `default_tool` overrides the profile default. Pass `--tool` explicitly. |
| Passing a worktree path to `aoe add <path>` | `path` is canonicalized, creating a bogus project rooted in the worktree. Pass the main repo path + `-w <branch>`. |
| Assuming `-w <branch> -b` branches from current HEAD | It branches from the repo's default branch. Pass `--base-branch <ref>` to stack on a feature branch. |
| Calling `aoe send` right after launch | Messages sent before the prompt draws are lost. Poll `capture` for `idle` (+ `❯` for Claude Code) and verify pickup after sending. |
| Running `aoe session stop` on an ACP worker | `session stop` is tmux-only. Use `aoe acp stop <id>` or `aoe rm <id>`. |
| Passing an unknown `-p <profile>` | Refused, not auto-created. Run `aoe profile create <name>` first, or `aoe list --all` to inspect all profiles. |
| Treating `running == 0 && waiting == 0` as "done" | `idle` counts `starting`/`unknown` too. Verify completion with `aoe session capture` or `aoe acp history`. |
