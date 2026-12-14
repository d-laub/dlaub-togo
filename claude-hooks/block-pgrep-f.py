#!/usr/bin/env python3
"""PreToolUse(Bash / run_command): block `pgrep -f` / `pkill -f` (and -af, --full, ...).

Serves both Claude Code (`tool_input.command`) and the Antigravity CLI
(`toolCall.args.CommandLine`), answering in whichever format it was called with.
The pattern also appears in the shell tool's own `bash -c '<command>'` argv,
so pkill -f kills the calling shell and `while pgrep -f X` loops never exit.
Allowed: the bracket trick (`pgrep -f "[s]cript.py"`), which cannot self-match.
"""
import json, re, sys

payload = json.load(sys.stdin)
agy = "toolCall" in payload
if agy:
    cmd = payload["toolCall"].get("args", {}).get("CommandLine", "")
else:
    cmd = payload.get("tool_input", {}).get("command", "")
for m in re.finditer(r"(?:^|[;&|(`{\n]|\$\(|\b(?:do|then|else|while|until|if|sudo|nice|timeout|xargs|exec|watch|env|time|taskset|nohup)\b|-n\s*\d+)\s*(?:\S+=\S+\s+)*(pgrep|pkill)\b([^|;&\n]*)", cmd):
    args = m.group(2)
    if not re.search(r"(^|\s)(-[a-zA-Z]*f[a-zA-Z]*|--full)(\s|$)", args):
        continue
    if "[" in args:  # bracket trick: regex "[s]x" never matches its own literal text
        continue
    reason = (
        f"Blocked `{m.group(1)} -f`: the pattern matches this shell call's own "
        "`bash -c` command line, so pkill -f kills the calling shell and "
        "`while pgrep -f ...` loops never exit. Use instead: capture the PID "
        "(`cmd & PID=$!`) and wait with `while kill -0 $PID 2>/dev/null` or `wait $PID`; "
        "a done-file; `pgrep -x <name>`; `kill <pid>` after "
        "`ps -eo pid,args | grep '[s]cript.py'`; or the bracket trick "
        "`pgrep -f '[s]cript.py'`.")
    print(json.dumps({"decision": "deny", "reason": reason} if agy else {"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    }}))
    sys.exit(0)
if agy:
    print("{}")  # agy parses stdout as JSON; empty output is logged as an error
