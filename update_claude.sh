#!/usr/bin/env bash

set -euo pipefail

# LLM global instructions: idempotently sync global_claude.md into ~/.claude/CLAUDE.md
# Resolve global_claude.md relative to this script so it works from any cwd.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_MD="${HOME}/.claude/CLAUDE.md"
mkdir -p "${HOME}/.claude"
touch "${CLAUDE_MD}"
# strip any previously-synced block (inclusive of markers), then append the current one
awk '/<!-- BEGIN dlaub-togo:global_claude.md -->/{skip=1} !skip; /<!-- END dlaub-togo:global_claude.md -->/{skip=0}' "${CLAUDE_MD}" > "${CLAUDE_MD}.tmp"
cat "${SCRIPT_DIR}/global_claude.md" >> "${CLAUDE_MD}.tmp"
mv "${CLAUDE_MD}.tmp" "${CLAUDE_MD}"

# Hooks: install claude-hooks/*.py into ~/.claude/hooks and merge a
# PreToolUse(Bash) entry for each into settings.json (idempotent: skips an
# entry whose command is already present).
if ! command -v jq >/dev/null; then echo "update_claude.sh: jq not found; skipping hook install" >&2; exit 0; fi
HOOK_DIR="${HOME}/.claude/hooks"
SETTINGS="${HOME}/.claude/settings.json"
mkdir -p "${HOOK_DIR}"
[ -s "${SETTINGS}" ] || echo '{}' > "${SETTINGS}"
for src in "${SCRIPT_DIR}"/claude-hooks/*.py; do
    dst="${HOOK_DIR}/$(basename "${src}")"
    install -m 0755 "${src}" "${dst}"
    cmd="python3 ${dst}"
    jq --arg c "${cmd}" '
        if [.hooks.PreToolUse[]?.hooks[]?.command] | index($c) then .
        else .hooks.PreToolUse += [{"matcher":"Bash","hooks":[{"type":"command","command":$c,"timeout":10}]}]
        end' "${SETTINGS}" > "${SETTINGS}.tmp"
    mv "${SETTINGS}.tmp" "${SETTINGS}"
done
