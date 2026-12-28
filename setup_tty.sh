#!/usr/bin/env bash

set -euo pipefail

# Idempotently sync a block of lines (read from stdin) into a file. The markers
# let a re-run replace the previous block instead of appending a second copy,
# which is what makes this script safe to re-run to refresh a stale image.
# Optional third arg is a printf format for the marker lines; pass
# '<!-- %s -->' for Markdown so the markers don't render as headings.
sync_block() {
  local file="$1" tag="$2" fmt="${3:-# %s}" begin end
  # shellcheck disable=SC2059  # fmt is a caller-supplied format by design
  begin="$(printf "${fmt}" "BEGIN dlaub-togo:${tag}")"
  # shellcheck disable=SC2059
  end="$(printf "${fmt}" "END dlaub-togo:${tag}")"
  mkdir -p "$(dirname "${file}")"
  touch "${file}"
  awk -v b="${begin}" -v e="${end}" '$0==b{skip=1} !skip; $0==e{skip=0}' "${file}" > "${file}.tmp"
  # `awk 1` rather than `cat`: it terminates a final line that has no newline, which
  # would otherwise glue the END marker onto it and break the next run's strip.
  { printf '%s\n' "${begin}"; awk 1; printf '%s\n' "${end}"; } >> "${file}.tmp"
  mv "${file}.tmp" "${file}"
}

# shell rc lines shared by bash and zsh; $1 is the shell name for the init hooks
shell_rc() {
  # shellcheck disable=SC2016  # ${HOME}/${PATH}/$(...) must expand at shell startup
  printf '%s\n' \
    'export PATH="${HOME}/.opencode/bin:${HOME}/.local/bin:${HOME}/.pixi/bin:${HOME}/.cargo/bin:${PATH}"' \
    'export AGY_CLI_AUTO_COMPACT_OVERRIDE=250000' \
    "eval \"\$(zoxide init $1)\"" \
    "eval \"\$(dvc completion -s $1)\""
}

# install oh-my-bash (its installer returns 1 rather than no-op'ing when ~/.oh-my-bash
# already exists, which would abort the whole script under `set -e` on a re-run)
if [[ -d "${HOME}/.oh-my-bash" ]]; then
  echo "oh-my-bash already installed, skipping"
else
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)" "" --unattended
fi

# zsh (the macOS default shell) gets oh-my-zsh when present; Linux images without
# zsh skip it. RUNZSH/CHSH=no keep the installer from exec'ing zsh or changing the
# login shell mid-script, and KEEP_ZSHRC=yes leaves an existing ~/.zshrc alone.
HAS_ZSH=false
command -v zsh >/dev/null && HAS_ZSH=true
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-${HOME}/.oh-my-zsh/custom}"
if ${HAS_ZSH}; then
  if [[ -d "${HOME}/.oh-my-zsh" ]]; then
    echo "oh-my-zsh already installed, skipping"
  else
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
      "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  fi
fi

export PATH="${HOME}/.local/bin:${PATH}"

# install global tools
curl -fsSL https://pixi.sh/install.sh | sh
export PATH="${HOME}/.pixi/bin:${PATH}"
pixi g i ripgrep bat glow-md sd zoxide rnr fd-find eza prek git gh less \
  zellij dvc rclone awscli uv wandb dust nodejs commitizen ruff actionlint \
  shellcheck jj typst typstyle tmux
pixi g a -e dvc dvc-s3
# bring already-present globals up to date when re-run against an existing install
pixi global update

# rust (-y so it works in non-TTY contexts like docker build)
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
export PATH="${HOME}/.cargo/bin:${PATH}"
curl -L --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/cargo-bins/cargo-binstall/main/install-from-binstall-release.sh | bash
# cargo-update is best-effort: binstall hits GH rate limits on cold CI runs,
# and the source-build fallback needs openssl-sys system deps. Retry on a live shell.
cargo binstall -y cargo-update || echo "WARN: cargo-update install skipped (binstall fetch failed)"

# fresh TUI editor. Installed after rust so the installer's cargo fallback is available
# if the release tarball can't be fetched (GH rate-limits anonymous downloads), and
# -f so an HTTP error page is never piped into sh. No desktop entry/icons on a server.
curl -fsSL https://raw.githubusercontent.com/sinelaw/fresh/refs/heads/master/scripts/install.sh | sh -s -- --no-desktop-integration

# git
git config --global user.email "60826163+d-laub@users.noreply.github.com"
git config --global user.name "David Laub"
git config --global pull.rebase true

# LLM
# Claude Code itself. MUST come before the `claude plugin` calls below; it was
# lost in c9e51f3, which removed the `## rtk` block this line was sitting
# under, leaving the plugin calls with no `claude` on PATH. Installs into
# ~/.local/bin, already on PATH from the export at the top of this script.
curl -fsSL https://claude.ai/install.sh | bash
mkdir -p "${HOME}/.claude"
bash update_claude.sh
claude plugin marketplace add anthropics/claude-plugins-official
claude plugin install superpowers@claude-plugins-official
claude plugin marketplace add ayghri/i-have-adhd
claude plugin install i-have-adhd@i-have-adhd
touch "${HOME}/.claude/.i-have-adhd-always"

## custom statusline + default UI/permission settings (auto mode, fullscreen, 250k autocompact)
cp statusline-command.sh "${HOME}/.claude/statusline-command.sh"
chmod +x "${HOME}/.claude/statusline-command.sh"
python3 - <<'PYEOF'
import json
import pathlib

p = pathlib.Path.home() / ".claude" / "settings.json"
s = json.loads(p.read_text()) if p.exists() else {}
s["statusLine"] = {
    "type": "command",
    "command": "bash " + str(pathlib.Path.home() / ".claude" / "statusline-command.sh"),
}
s["tui"] = "fullscreen"
s["autoCompactWindow"] = 250_000
s.setdefault("permissions", {})["defaultMode"] = "auto"
p.write_text(json.dumps(s, indent=2))
PYEOF

## tilth
cargo binstall -y tilth
tilth install claude-code --edit

## opencode (same skills + plugins as the Claude setup above)
# Installer defaults to ~/.opencode/bin; that path is added to PATH in the
# ~/.bashrc block below instead of letting the installer edit shell config.
curl -fsSL https://opencode.ai/install | bash -s -- --no-modify-path
mkdir -p "${HOME}/.config/opencode/plugins" "${HOME}/.config/opencode/vendor"
# i-have-adhd: opencode plugin vendored from the same repo as the Claude plugin
if [[ -d "${HOME}/.config/opencode/vendor/i-have-adhd/.git" ]]; then
  git -C "${HOME}/.config/opencode/vendor/i-have-adhd" pull --ff-only \
    || echo "WARN: i-have-adhd update skipped (git pull failed)"
else
  git clone --depth 1 https://github.com/ayghri/i-have-adhd "${HOME}/.config/opencode/vendor/i-have-adhd"
fi
touch "${HOME}/.config/opencode/.i-have-adhd-always"
# slash-command autocomplete for every discovered skill, plus caveman rules
cp opencode/plugins/skill-commands.js "${HOME}/.config/opencode/plugins/skill-commands.js"
cp opencode/caveman.md "${HOME}/.config/opencode/caveman.md"
mkdir -p "${HOME}/.config/opencode/skills/caveman"
cp -R opencode/skills/caveman/. "${HOME}/.config/opencode/skills/caveman/"
# merge runtime config, preserving existing keys (model/provider choices)
python3 - <<'PYEOF'
import json
import pathlib

p = pathlib.Path.home() / ".config" / "opencode" / "opencode.jsonc"
s = json.loads(p.read_text()) if p.exists() else {}
for spec in [
    "superpowers@git+https://github.com/obra/superpowers.git",
    str(pathlib.Path.home() / ".config/opencode/vendor/i-have-adhd/.opencode/plugins/i-have-adhd.mjs"),
]:
    if spec not in s.setdefault("plugin", []):
        s["plugin"].append(spec)
caveman_md = str(pathlib.Path.home() / ".config/opencode/caveman.md")
if caveman_md not in s.setdefault("instructions", []):
    s["instructions"].append(caveman_md)
permission = s.setdefault("permission", {})
permission.setdefault("doom_loop", "allow")
permission.setdefault("external_directory", "allow")
# tilth MCP server (set here rather than via `tilth install opencode`, which
# writes opencode.json that opencode.jsonc would shadow)
mcp = s.setdefault("mcp", {})
mcp.setdefault(
    "tilth",
    {
        "type": "local",
        "command": [str(pathlib.Path.home() / ".cargo/bin/tilth"), "--mcp", "--edit"],
        "enabled": True,
    },
)
p.write_text(json.dumps(s, indent=2) + "\n")
PYEOF

## antigravity cli (`agy`; same skills + plugins as the Claude setup above)
# Installs to ~/.local/bin (already on PATH) and appends its own PATH line to
# ~/.bashrc. Guarded because agy self-updates and its installer exits early when
# the binary exists; mid-pipe, that makes curl fail (exit 23) under pipefail.
if [[ -x "${HOME}/.local/bin/agy" ]]; then
  echo "agy already installed, skipping (it self-updates)"
else
  curl -fsSL https://antigravity.google/cli/install.sh | bash
fi
# `agy plugin install` replaces an existing install, so re-running updates.
agy plugin install https://github.com/obra/superpowers
agy plugin install https://github.com/ayghri/i-have-adhd
# i-have-adhd always-on: agy has no flag file; its documented route is a rule
# block in the global ~/.gemini/GEMINI.md
sync_block "${HOME}/.gemini/GEMINI.md" i-have-adhd '<!-- %s -->' <<'EOF'
## Output style

The reader has ADHD. Shape every response so it can be acted on:

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step.
3. End with one next action doable in under two minutes.
4. Finish the current issue before raising a new one.
5. Restate progress each turn ("step 3 of 5 done").
6. Give time estimates in concrete units, never "a bit".
7. After a change, show what now works.
8. Errors: state location, cause, and fix. No drama.
9. Cap lists to 5 items per group, most relevant first. This shapes presentation only: never drop relevant items when completeness matters.
10. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. Confirm before destructive actions. After three failed fixes, stop and name the doubtful assumption. If the request is ambiguous, ask one short question. If a rule would delete the answer itself (e.g. the reader asks for options), the task wins. If the harness's system prompt requires something these rules ban, the harness wins.

If the reader says "stop adhd mode" or "normal mode", return to your default style for the rest of the session.
EOF
# settings: Gemini Neon (Medium) by default, Orchestrator (Neon Medium plans,
# Helium Medium builds) when selected, and privacy. Values are the display
# labels `agy --model bogus -p x` lists; an unrecognised label silently falls
# back to the default model, so keep them exact. Telemetry is NOT a
# settings.json key: it is an account-level toggle (`/config` > `Enable
# Telemetry`), so turn it off once per Google account.
mkdir -p "${HOME}/.gemini/antigravity-cli"
cp statusline-command.sh "${HOME}/.gemini/antigravity-cli/statusline-command.sh"
chmod +x "${HOME}/.gemini/antigravity-cli/statusline-command.sh"
python3 - <<'PYEOF'
import json
import pathlib

p = pathlib.Path.home() / ".gemini" / "antigravity-cli" / "settings.json"
p.parent.mkdir(parents=True, exist_ok=True)
s = json.loads(p.read_text()) if p.exists() else {}
s["model"] = "Gemini Neon (Medium)"
s["orchestrator"] = {
    "planner": "Gemini Neon (Medium)",
    "executor": "Gemini Helium (Medium)",
}
s["showFeedbackSurvey"] = False
s["statusLine"] = {
    "type": "command",
    "command": "bash " + str(pathlib.Path.home() / ".gemini" / "antigravity-cli" / "statusline-command.sh"),
}
p.write_text(json.dumps(s, indent=2) + "\n")
PYEOF
# tilth MCP server -> ~/.gemini/config/mcp_config.json (idempotent)
tilth install antigravity-cli --edit
# antigravity-only skills (mirrors opencode/skills/caveman above)
mkdir -p "${HOME}/.gemini/config/skills/deep-research"
cp -R antigravity/skills/deep-research/. "${HOME}/.gemini/config/skills/deep-research/"
# shared skills: every `npx skills add` below also targets --agent antigravity-cli,
# which installs into ~/.gemini/config/skills/

## agent of empires (`aoe`): tmux dashboard over claude/opencode/agy sessions,
# since agy has no agent view of its own. Needs tmux (pixi global above).
# Installs to ~/.local/bin and overwrites on re-run, so this also updates it.
curl -fsSL https://raw.githubusercontent.com/agent-of-empires/agent-of-empires/main/scripts/install.sh | bash

## third party skills
npx -y skills add marimo-team/marimo-pair --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add marimo-team/skills --skill marimo-notebook --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add github/gh-stack --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add netresearch/jujutsu-workflow-skill --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add apcamargo/typst-skills --skill typst-author --agent claude-code --agent opencode --agent antigravity-cli --global -y

### runpod
npx -y skills add runpod/runpod-plugins-official --agent claude-code --agent opencode --agent antigravity-cli --global -y
# runpodctl is pinned: cli.runpod.net always installs the latest release, and
# v3.1.2 was published with no binaries, so every build 404'd. Bump by hand.
install_runpodctl() {
  # macOS: /usr/local/bin is root-owned (and absent on fresh Apple Silicon), so
  # default to ~/.local/bin, which is already on PATH
  local default_dest=/usr/local/bin
  [[ "$(uname -s)" == Darwin ]] && default_dest="${HOME}/.local/bin"
  local ver=v3.1.1 dest="${RUNPODCTL_INSTALL_DIR:-${default_dest}}" tmp archive
  mkdir -p "${dest}"
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) archive=runpodctl-linux-amd64.tar.gz ;;
    Linux-aarch64 | Linux-arm64) archive=runpodctl-linux-arm64.tar.gz ;;
    Darwin-*) archive=runpodctl-darwin-all.tar.gz ;;
    *) echo "runpodctl: unsupported platform $(uname -sm)" >&2; return 1 ;;
  esac
  tmp=$(mktemp -d)
  local url="https://github.com/runpod/runpodctl/releases/download/${ver}"
  curl -fsSL -o "${tmp}/${archive}" "${url}/${archive}"
  curl -fsSL -o "${tmp}/sums" "${url}/checksums_${ver#v}_sha256.txt"
  # older macOS has no sha256sum; shasum (perl, always present) is equivalent
  local sha256=(sha256sum)
  command -v sha256sum >/dev/null || sha256=(shasum -a 256)
  (cd "${tmp}" && grep " ${archive}\$" sums | "${sha256[@]}" -c - >/dev/null)
  tar -xzf "${tmp}/${archive}" -C "${tmp}" runpodctl
  install -m 0755 "${tmp}/runpodctl" "${dest}/runpodctl"
  rm -rf "${tmp}"
}
install_runpodctl

## dlaub skills
npx -y skills add ML4GLand/SeqPro --skill seqpro --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add d-laub/genoray --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add mcvickerlab/GenVarLoader --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add d-laub/xolars --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add standardmodelbio/lmx --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add standardmodelbio/calla --agent claude-code --agent opencode --agent antigravity-cli --global -y
npx -y skills add d-laub/dlaub-togo --agent claude-code --agent opencode --agent antigravity-cli --global -y -s '*'

# download and add aliases
sync_block "${HOME}/.bash_aliases" aliases < aliases.sh

# set theme (copy the contents, not the directory: `cp -r dir dest/` nests a second
# copy inside the existing theme dir when re-run)
mkdir -p "${HOME}/.oh-my-bash/themes/agnoster-multiline"
cp agnoster-multiline/* "${HOME}/.oh-my-bash/themes/agnoster-multiline/"
sd '^OSH_THEME=.*$' 'OSH_THEME="agnoster-multiline"' "${HOME}/.bashrc"

# update ~/.bashrc
# shellcheck disable=SC2218  # false positive: shellcheck 0.11 flags any function run in a subshell
shell_rc bash | sync_block "${HOME}/.bashrc" bashrc

# zsh: oh-my-zsh sources every $ZSH_CUSTOM/*.zsh after compinit, so one file we
# own outright carries aliases + rc and ~/.zshrc (and its theme) stays untouched.
if ${HAS_ZSH}; then
  mkdir -p "${ZSH_CUSTOM_DIR}"
  {
    echo "# Managed by dlaub-togo setup_tty.sh; overwritten on every run."
    awk 1 aliases.sh
    shell_rc zsh
  } > "${ZSH_CUSTOM_DIR}/dlaub-togo.zsh"
fi

# config zellij
mkdir -p "${HOME}/.config/zellij"
cp zellij_config.kdl "${HOME}/.config/zellij/config.kdl"

echo 'Finished setting up shell environment from dlaub-togo. Reload with "source ~/.bashrc" (bash) or "exec zsh" (zsh).'
