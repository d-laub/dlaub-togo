#!/usr/bin/env python3
"""PreToolUse(Bash): block `pgrep -f` / `pkill -f` (and -af, --full, ...).

The pattern also appears in the Bash tool's own `bash -c '<command>'` argv,
so pkill -f kills the calling shell and `while pgrep -f X` loops never exit.
Allowed: the bracket trick (`pgrep -f "[s]cript.py"`), which cannot self-match.
"""
import json, re, sys

cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "")
for m in re.finditer(r"(?:^|[;&|(`{\n]|\$\(|\b(?:do|then|else|while|until|if|sudo|nice|timeout|xargs|exec|watch|env|time|taskset|nohup)\b|-n\s*\d+)\s*(?:\S+=\S+\s+)*(pgrep|pkill)\b([^|;&\n]*)", cmd):
    args = m.group(2)
    if not re.search(r"(^|\s)(-[a-zA-Z]*f[a-zA-Z]*|--full)(\s|$)", args):
        continue
    if "[" in args:  # bracket trick: regex "[s]x" never matches its own literal text
        continue
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": (
            f"Blocked `{m.group(1)} -f`: the pattern matches this Bash call's own "
            "`bash -c` command line, so pkill -f kills the calling shell and "
            "`while pgrep -f ...` loops never exit. Use instead: capture the PID "
            "(`cmd & PID=$!`) and wait with `while kill -0 $PID 2>/dev/null` or `wait $PID`; "
            "a done-file; `pgrep -x <name>`; `kill <pid>` after "
            "`ps -eo pid,args | grep '[s]cript.py'`; or the bracket trick "
            "`pgrep -f '[s]cript.py'`."),
    }}))
    sys.exit(0)
