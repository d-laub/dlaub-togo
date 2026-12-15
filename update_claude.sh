#!/usr/bin/env bash

set -euo pipefail

# LLM global instructions: idempotently sync global_claude.md into Claude Code's
# ~/.claude/CLAUDE.md and the Antigravity CLI's ~/.gemini/GEMINI.md (agy reads
# GEMINI.md as always-on global rules; it never reads ~/.claude/).
# Resolve global_claude.md relative to this script so it works from any cwd.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for md in "${HOME}/.claude/CLAUDE.md" "${HOME}/.gemini/GEMINI.md"; do
    mkdir -p "$(dirname "${md}")"
    touch "${md}"
    # strip any previously-synced block (inclusive of markers), then append the current one
    awk '/<!-- BEGIN dlaub-togo:global_claude.md -->/{skip=1} !skip; /<!-- END dlaub-togo:global_claude.md -->/{skip=0}' "${md}" > "${md}.tmp"
    cat "${SCRIPT_DIR}/global_claude.md" >> "${md}.tmp"
    mv "${md}.tmp" "${md}"
done

# Sync Antigravity-specific global rules into ~/.gemini/GEMINI.md
GEMINI_MD="${HOME}/.gemini/GEMINI.md"
awk '/<!-- BEGIN dlaub-togo:global_gemini.md -->/{skip=1} !skip; /<!-- END dlaub-togo:global_gemini.md -->/{skip=0}' "${GEMINI_MD}" > "${GEMINI_MD}.tmp"
cat "${SCRIPT_DIR}/global_gemini.md" >> "${GEMINI_MD}.tmp"
mv "${GEMINI_MD}.tmp" "${GEMINI_MD}"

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

# Same hooks for the Antigravity CLI: user-level hooks live in
# ~/.gemini/config/hooks.json, one top-level key per named hook (a Claude-style
# top-level "hooks" wrapper would load as a single hook named "hooks"). agy's
# shell tool is run_command; the scripts read both payload formats.
AGY_HOOK_DIR="${HOME}/.gemini/config/hooks"
AGY_HOOKS="${HOME}/.gemini/config/hooks.json"
mkdir -p "${AGY_HOOK_DIR}"
[ -s "${AGY_HOOKS}" ] || echo '{}' > "${AGY_HOOKS}"
for src in "${SCRIPT_DIR}"/claude-hooks/*.py; do
    dst="${AGY_HOOK_DIR}/$(basename "${src}")"
    install -m 0755 "${src}" "${dst}"
    jq --arg n "$(basename "${src}" .py)" --arg c "python3 ${dst}" '
        .[$n] = {"PreToolUse":[{"matcher":"run_command","hooks":[{"type":"command","command":$c,"timeout":10}]}]}
        ' "${AGY_HOOKS}" > "${AGY_HOOKS}.tmp"
    mv "${AGY_HOOKS}.tmp" "${AGY_HOOKS}"
done
