#!/usr/bin/env bash
# needs: none
# touches: cli/internal/gc, cli/cmd/atl/commands/gc.go, cli/internal/manifest, cli/cmd/atl/commands/session_start.go
#
# gc — orphaned assets (files no manifest owns) are reported (dry-run), soft-
# deleted (--apply) while owned + core files stay intact, and restored (--undo).
# The whole point is reversibility, so the round-trip is the assertion.
source /e2e/lib.sh

fresh
write_test_index
cd "$PROJ" || exit 2
atl install --project agentteamland/atl-e2e-team >/dev/null || bad "install errored"

OWNED="$PROJ/.claude/agents/e2e-agent/agent.md"
[ -f "$OWNED" ] && ok "install wrote an owned agent file" || bad "no owned file after install"

# Two orphans of different kinds: a GAIN beside an installed unit (learning-loop
# growth — retained by default), and a wholly-unowned ROGUE dir (swept by default).
GAIN="$PROJ/.claude/agents/e2e-agent/children/orphan-gain.md"
ROGUE="$PROJ/.claude/skills/rogue/SKILL.md"
mkdir -p "$(dirname "$GAIN")" "$(dirname "$ROGUE")"
echo gain  > "$GAIN"
echo rogue > "$ROGUE"

# Dry-run: the rogue is a sweepable orphan; the gain is reported as RETAINED
# (a separate section), and nothing is touched.
OUT=$(cd "$PROJ" && atl gc 2>&1)
echo "$OUT" | grep -q "rogue" && ok "dry-run reports the unowned orphan" || bad "dry-run missed the rogue -- [$OUT]"
{ echo "$OUT" | grep -q "orphan-gain.md" && echo "$OUT" | grep -qi "retain"; } \
  && ok "dry-run reports the gain as retained" || bad "dry-run should report the gain as retained -- [$OUT]"
{ [ -f "$GAIN" ] && [ -f "$ROGUE" ]; } && ok "dry-run touched nothing" || bad "dry-run removed a file"

# Other programs' stores and kept hand-made units at the GLOBAL layer. The Claude
# desktop app keeps its synced skills under ~/.claude/skills/synced and its trash
# under ~/.claude/skills/.trash; neither is ATL's, so gc must never list or sweep
# them. A hand-made global skill named in ~/.atl/gc-keep is kept the same way.
APP="$HOME/.claude/skills/synced/ws_bucket/pdf/SKILL.md"
APPMARK="$HOME/.claude/skills/synced/.bucket-ws_bucket"
APPTRASH="$HOME/.claude/skills/.trash/123-abc/ws_bucket/pdf/SKILL.md"
KEPT="$HOME/.claude/skills/hand-made/SKILL.md"
mkdir -p "$(dirname "$APP")" "$(dirname "$APPTRASH")" "$(dirname "$KEPT")" "$HOME/.atl"
echo app > "$APP"; : > "$APPMARK"; echo trashed > "$APPTRASH"; echo mine > "$KEPT"
printf '# hand-made, live\nskills/hand-made\n' > "$HOME/.atl/gc-keep"
OUT=$(cd "$PROJ" && atl gc 2>&1)
echo "$OUT" | grep -qE "skills/(synced|\.trash)/" \
  && bad "dry-run listed the desktop app's own store -- [$OUT]" || ok "dry-run skips app-managed and dot-dirs"
echo "$OUT" | grep -q "skills/hand-made" \
  && bad "dry-run listed a unit on the keep list -- [$OUT]" || ok "dry-run honours ~/.atl/gc-keep"

# Default apply: sweeps the unowned rogue, RETAINS the learning-loop gain, and
# preserves the manifest-owned file.
( cd "$PROJ" && atl gc --apply >/dev/null 2>&1 )
[ ! -f "$ROGUE" ] && ok "apply swept the unowned orphan" || bad "apply left the rogue on disk"
[ -f "$GAIN" ]    && ok "apply retained the learning-loop gain (default)" || bad "apply swept a gain it should retain"
[ -f "$OWNED" ]   && ok "apply preserved the manifest-owned file" || bad "apply removed an owned file"
{ [ -f "$APP" ] && [ -f "$APPMARK" ] && [ -f "$APPTRASH" ]; } \
  && ok "apply left the app's synced store and trash alone" || bad "apply swept another program's files"
[ -f "$KEPT" ] && ok "apply kept the hand-made unit on the keep list" || bad "apply swept a kept unit"

# --include-gains reclaims the gain too.
( cd "$PROJ" && atl gc --apply --include-gains >/dev/null 2>&1 )
[ ! -f "$GAIN" ] && ok "--include-gains swept the gain" || bad "--include-gains left the gain on disk"

# Undo restores the most recent batch (the gain) from the trash — reversibility.
( cd "$PROJ" && atl gc --undo >/dev/null 2>&1 )
[ -f "$GAIN" ] && ok "undo restored the gain from trash" || bad "undo did not restore the gain"

finish
