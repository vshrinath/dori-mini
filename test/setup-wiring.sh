#!/usr/bin/env bash
# Rerun safety for setup.sh's wire_global: runs it against a throwaway HOME.
# shellcheck disable=SC2016,SC2034  # check() evals its single-quoted condition later
# Run: bash test/setup-wiring.sh
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
ROUTER_AGENTS_MD="$REPO/AGENTS.md"
. "$REPO/scripts/wire-global.sh"
HOME="$(mktemp -d)"; trap 'rm -rf "$HOME"' EXIT
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }
blocks() { grep -cE '<!-- (dori|capture-router):start -->' "$1"; }
run() { wire_global "$@" >/dev/null; }

# missing target -> link to the router
run "$HOME/a/CLAUDE.md" t
check "missing target is linked" '[ "$(readlink "$HOME/a/CLAUDE.md")" = "$ROUTER_AGENTS_MD" ]'
run "$HOME/a/CLAUDE.md" t
check "rerun keeps our link" '[ "$(readlink "$HOME/a/CLAUDE.md")" = "$ROUTER_AGENTS_MD" ]'

# symlink to someone else's shared rules -> untouched, both link and file
mkdir -p "$HOME/home/agent" "$HOME/.claude"
echo "shared rules" > "$HOME/home/agent/AGENTS.md"
ln -s "$HOME/home/agent/AGENTS.md" "$HOME/.claude/CLAUDE.md"
out="$(wire_global "$HOME/.claude/CLAUDE.md" t)"; run "$HOME/.claude/CLAUDE.md" t
check "foreign symlink left pointing at shared file" '[ "$(readlink "$HOME/.claude/CLAUDE.md")" = "$HOME/home/agent/AGENTS.md" ]'
check "shared file content unchanged" '[ "$(cat "$HOME/home/agent/AGENTS.md")" = "shared rules" ]'
check "foreign symlink prints what to do" 'echo "$out" | grep -q "left alone"'

# file holding the old capture-router block -> no second block
mkdir -p "$HOME/.codex"
printf 'codex rules\n<!-- capture-router:start -->\nrouter\n<!-- capture-router:end -->\n' > "$HOME/.codex/AGENTS.md"
before="$(cat "$HOME/.codex/AGENTS.md")"
run "$HOME/.codex/AGENTS.md" t; run "$HOME/.codex/AGENTS.md" t
check "capture-router file unchanged" '[ "$(cat "$HOME/.codex/AGENTS.md")" = "$before" ]'

# file with dori:start -> unchanged
printf 'x\n<!-- dori:start -->\ny\n<!-- dori:end -->\n' > "$HOME/d.md"
before="$(cat "$HOME/d.md")"; run "$HOME/d.md" t
check "dori:start file unchanged" '[ "$(cat "$HOME/d.md")" = "$before" ]'

# plain file -> exactly one block, even after reruns
echo "plain" > "$HOME/p.md"
run "$HOME/p.md" t; run "$HOME/p.md" t; run "$HOME/p.md" t
check "plain file gets exactly one block" '[ "$(blocks "$HOME/p.md")" = 1 ]'

if [ "$fails" = 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
