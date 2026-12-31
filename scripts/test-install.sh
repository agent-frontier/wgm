#!/usr/bin/env bash
#
# wgm/test-install.sh — deterministic backpressure for the installers (WSL <-> Windows bridge).
#
# Exercises scripts/install.sh end-to-end against throwaway HOME / Windows-home dirs so the build
# loop has a real pass/fail signal (not just "it didn't crash"). Covers:
#   T1  WSL + --windows-home  -> both Linux and Windows targets are planned (dry-run).
#   T2  --no-windows          -> the Windows target is suppressed.
#   T3  non-WSL               -> no Windows target even when --windows-home is given.
#   T4  real install          -> SKILL.md lands in BOTH homes (a real copy, not a symlink).
#   T5  re-run (no --force)    -> a recognized wgm install is refreshed in place ("updating ...").
#   T6  unrecognized target    -> left untouched without --force (no clobber).
#   T7  uninstall              -> removes BOTH homes.
#   T8  best-effort            -> WSL on but no resolvable Windows home: warn, still install Linux, rc 0.
#   T9  live resolver (WSL)    -> on a real WSL host, autodetect resolves a Windows home under /mnt.
#   T10 source-URL resolver    -> latest/tag resolve to the release asset; a branch to codeload (dry-run).
#   T11 release-tarball install-> a flat (release-style) file:// tarball installs end to end.
#   T15 role adapters        -> selecting a host client also installs its role agents (+ receipt).
#   T16 --no-agents          -> the skill installs, the adapters do not.
#   T17 adapter ownership    -> a foreign file sharing a wgm role name is not stamped, claimed, or removed.
#   T18 Otto client          -> detected, $OTTO_HOME honoured, no agent dir, project scope, uninstall.
#
# Testing/advanced override seams honoured by install.sh:
#   WGM_FORCE_WSL=0|1      force the WSL detection result (so we can simulate non-WSL on a WSL host).
#   WGM_WIN_AUTODETECT=0|1 disable/enable Windows-home autodetect (default 1).
#   WGM_WINDOWS_HOME=PATH  same as --windows-home.
#
# Exit 0 = green (all checks pass). Exit 1 = red (one or more failures, listed).

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL="$ROOT/scripts/install.sh"
[[ -f "$INSTALL" ]] || { echo "cannot find install.sh at $INSTALL" >&2; exit 2; }

PASS=0
FAIL=0
ok()  { printf 'ok:   %s\n' "$*"; PASS=$((PASS + 1)); }
bad() { printf 'FAIL: %s\n' "$*" >&2; FAIL=$((FAIL + 1)); }

contains() { printf '%s\n' "$1" | grep -qF -- "$2"; }   # contains HAYSTACK NEEDLE

WORK="$(mktemp -d "${TMPDIR:-/tmp}/wgm-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
# An operator override must not turn a simulated unresolved-Windows case into a real installation.
unset WGM_WINDOWS_HOME
# $OTTO_HOME outranks HOME for Otto, so an operator's own value would escape the throwaway homes below.
unset OTTO_HOME

# The installers intentionally copy their source tree. Prepare a disposable copy of the actual
# tracked working-tree files first, so these tests never read/copy ignored private state, sibling
# worktrees, or holdouts. Preserve uncommitted source fixes rather than testing a stale git archive.
SOURCE="$WORK/source"
mkdir -p "$SOURCE"
git -C "$ROOT" ls-files -z -- . ':(top,exclude)scenarios' ':(top,exclude).wgm' \
  | tar -C "$ROOT" --null -T - -cf - | tar -C "$SOURCE" -xf - || exit 1
ROOT="$SOURCE"
INSTALL="$ROOT/scripts/install.sh"
[[ -f "$INSTALL" ]] || { echo "cannot prepare tracked installer source" >&2; exit 2; }

WGM="wgm"   # installed dir basename
SUB=".agents/skills/$WGM"

# ---- T1: WSL + --windows-home -> both targets planned (dry-run) -------------
lh="$WORK/t1-lin"; wh="$WORK/t1-win"; mkdir -p "$lh" "$wh"
out="$(HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" --dry-run 2>&1)"; rc=$?
if contains "$out" "$lh/$SUB" && contains "$out" "$wh/$SUB"; then
  ok "T1 WSL dry-run plans both Linux ($lh/$SUB) and Windows ($wh/$SUB) targets"
else
  bad "T1 expected both Linux and Windows targets in dry-run output"
fi

# Missing native dispatch must not sell author self-review as a correctness gate. Exercise the
# dry-run note as well as the real install/opt-out summaries below; no live host is needed.
review_handoff() {
  contains "$1" "separate fresh non-author reviewers" \
    && contains "$1" "human handoff" && contains "$1" "blocked if unavailable" \
    && contains "$1" "scripts/audit.sh" && contains "$1" "ruggedness is separate" \
    && ! contains "$1" "inline sequential review"
}
if [[ "$rc" -eq 0 ]] && review_handoff "$out"; then
  ok "T1 review handoff is mandatory; docs audit and inline ruggedness stay separate"
else
  bad "T1 dry-run fallback must require non-author review and block when unavailable"
fi

# ---- T2: --no-windows suppresses the Windows target ------------------------
lh="$WORK/t2-lin"; wh="$WORK/t2-win"; mkdir -p "$lh" "$wh"
out="$(HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" --no-windows --dry-run 2>&1)"
if contains "$out" "$lh/$SUB" && ! contains "$out" "$wh/$SUB"; then
  ok "T2 --no-windows keeps Linux target and drops the Windows target"
else
  bad "T2 --no-windows should suppress the Windows target"
fi

# ---- T3: non-WSL -> no Windows target even with --windows-home -------------
lh="$WORK/t3-lin"; wh="$WORK/t3-win"; mkdir -p "$lh" "$wh"
out="$(HOME="$lh" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents --windows-home "$wh" --dry-run 2>&1)"
if contains "$out" "$lh/$SUB" && ! contains "$out" "$wh/$SUB"; then
  ok "T3 non-WSL never mirrors to Windows (macOS/Linux behaviour preserved)"
else
  bad "T3 non-WSL must not produce a Windows target"
fi

# ---- T4: real install lands SKILL.md in BOTH homes ------------------------
lh="$WORK/t4-lin"; wh="$WORK/t4-win"; mkdir -p "$lh" "$wh"
HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" --method copy >/dev/null 2>&1
if [[ -f "$lh/$SUB/SKILL.md" && ! -L "$lh/$SUB/SKILL.md" && -f "$wh/$SUB/SKILL.md" && ! -L "$wh/$SUB/SKILL.md" ]]; then
  ok "T4 real install copied SKILL.md into both the Linux and Windows homes"
else
  bad "T4 expected SKILL.md as a real file in both $lh/$SUB and $wh/$SUB"
fi

# ---- T5: re-run refreshes a recognized wgm install without --force --------
out="$(HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" 2>&1)"
if contains "$out" "updating existing wgm install"; then
  ok "T5 re-run idempotently updates the recognized wgm install (no --force needed)"
else
  bad "T5 expected an 'updating existing wgm install' line on re-run"
fi

# ---- T6: an unrecognized target is not clobbered without --force ----------
lh="$WORK/t6-lin"; mkdir -p "$lh/$SUB"
printf 'keep me\n' > "$lh/$SUB/sentinel.txt"
printf 'name: not-wgm\n' > "$lh/$SUB/SKILL.md"
out="$(HOME="$lh" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents 2>&1)"
if contains "$out" "skipping" && [[ -f "$lh/$SUB/sentinel.txt" ]] && grep -q 'not-wgm' "$lh/$SUB/SKILL.md"; then
  ok "T6 unrecognized directory left intact (skipped) without --force"
else
  bad "T6 a non-wgm directory must not be overwritten without --force"
fi

# ---- T7: uninstall removes both homes -------------------------------------
lh="$WORK/t7-lin"; wh="$WORK/t7-win"; mkdir -p "$lh" "$wh"
HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" --method copy >/dev/null 2>&1
HOME="$lh" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client agents --windows-home "$wh" --uninstall >/dev/null 2>&1
if [[ ! -e "$lh/$SUB" && ! -e "$wh/$SUB" ]]; then
  ok "T7 uninstall removed both the Linux and Windows copies"
else
  bad "T7 uninstall should remove both $lh/$SUB and $wh/$SUB"
fi

# ---- T8: best-effort when no Windows home resolves ------------------------
lh="$WORK/t8-lin"; mkdir -p "$lh"
out="$(HOME="$lh" WGM_FORCE_WSL=1 WGM_WIN_AUTODETECT=0 bash "$INSTALL" --user --client agents 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] && [[ -f "$lh/$SUB/SKILL.md" ]] && contains "$out" "Windows home"; then
  ok "T8 unresolvable Windows home degrades gracefully (warns, installs Linux, rc 0)"
else
  bad "T8 best-effort: should warn, still install Linux, and exit 0 (rc=$rc)"
fi

# ---- T9: live resolver on a real WSL host (skipped off-WSL) ----------------
if grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null && [[ -d /mnt/c ]]; then
  lh="$WORK/t9-lin"; mkdir -p "$lh"
  out="$(HOME="$lh" bash "$INSTALL" --user --client agents --dry-run 2>&1)"
  if printf '%s\n' "$out" | grep -qE '/mnt/.*\.agents/skills/wgm'; then
    ok "T9 live autodetect resolved a Windows home under /mnt and planned a mirror"
  else
    bad "T9 on real WSL, autodetect should resolve a Windows mirror target under /mnt"
  fi
else
  ok "T9 skipped (not a real WSL host)"
fi

# ---- T10: bootstrap source-URL resolver picks release assets for tags/latest ----
# A copied install.sh (no SKILL.md sibling) forces bootstrap mode; --dry-run echoes the URL it would
# fetch without any network, so we can assert the resolver without a live release.
boot="$WORK/t10"; mkdir -p "$boot"; cp "$INSTALL" "$boot/install.sh"
u_latest="$(HOME="$WORK/t10h" WGM_REPO=acme/wgm WGM_REF=latest  bash "$boot/install.sh" --user --client agents --dry-run 2>&1)"
u_tag="$(   HOME="$WORK/t10h" WGM_REPO=acme/wgm WGM_REF=v1.2.3  bash "$boot/install.sh" --user --client agents --dry-run 2>&1)"
u_main="$(  HOME="$WORK/t10h" WGM_REPO=acme/wgm WGM_REF=main    bash "$boot/install.sh" --user --client agents --dry-run 2>&1)"
if contains "$u_latest" "https://github.com/acme/wgm/releases/latest/download/wgm.tar.gz" \
  && contains "$u_tag" "https://github.com/acme/wgm/releases/download/v1.2.3/wgm-v1.2.3.tar.gz" \
  && contains "$u_main" "https://codeload.github.com/acme/wgm/tar.gz/main"; then
  ok "T10 source-URL resolver: release asset for latest/tag, codeload source for a branch"
else
  bad "T10 resolver picked the wrong URL (latest=[$u_latest] tag=[$u_tag] main=[$u_main])"
fi

# ---- T11: bootstrap install from a flat (release-style) tarball via file:// ------
# The release CI publishes a flat tarball (SKILL.md at the top, no wrapper dir); prove the installer
# fetches+unpacks that layout end to end, not just the codeload <repo>-<ref>/ wrapper.
if command -v curl >/dev/null 2>&1; then
  boot="$WORK/t11"; mkdir -p "$boot"; cp "$INSTALL" "$boot/install.sh"
  flat="$WORK/t11-flat.tar.gz"; tar -czf "$flat" -C "$ROOT" --exclude='./.git' .
  lh="$WORK/t11h"; mkdir -p "$lh"
  HOME="$lh" WGM_FORCE_WSL=0 WGM_TARBALL_URL="file://$flat" bash "$boot/install.sh" --user --client agents >/dev/null 2>&1
  if [[ -f "$lh/$SUB/SKILL.md" && ! -L "$lh/$SUB/SKILL.md" ]]; then
    ok "T11 bootstrap installs a flat release-style tarball end to end"
  else
    bad "T11 expected SKILL.md installed from a flat file:// tarball at $lh/$SUB"
  fi
else
  ok "T11 skipped (no curl for a file:// fetch)"
fi

# ---- T12: companion skills install as siblings and uninstall cleanly ------------
# teach-me/quiz-me/rugged ship beside wgm as their own skill dirs; a skills client discovers one
# skill per directory, so a companion nested inside wgm/ would be invisible.
c_home="$WORK/t12"; mkdir -p "$c_home"
HOME="$c_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents --force >/dev/null 2>&1
c_base="$c_home/.agents/skills"
if [[ -f "$c_base/teach-me/SKILL.md" && -f "$c_base/quiz-me/SKILL.md" && -f "$c_base/rugged/SKILL.md" ]] \
   && grep -qE '^name:[[:space:]]*teach-me[[:space:]]*$' "$c_base/teach-me/SKILL.md" \
   && grep -qE '^name:[[:space:]]*quiz-me[[:space:]]*$' "$c_base/quiz-me/SKILL.md" \
   && grep -qE '^name:[[:space:]]*rugged[[:space:]]*$' "$c_base/rugged/SKILL.md"; then
  ok "T12 companions install as sibling skill dirs next to wgm"
else
  bad "T12 expected teach-me/, quiz-me/, and rugged/ beside wgm in $c_base"
fi
HOME="$c_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents --uninstall >/dev/null 2>&1
if [[ ! -e "$c_base/teach-me" && ! -e "$c_base/quiz-me" && ! -e "$c_base/rugged" && ! -e "$c_base/$WGM" ]]; then
  ok "T13 uninstall removes the companions along with wgm"
else
  bad "T13 uninstall left companion skills behind in $c_base"
fi

# ---- T14: --no-companions installs wgm alone -------------------------------------
n_home="$WORK/t14"; mkdir -p "$n_home"
HOME="$n_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents --force --no-companions >/dev/null 2>&1
n_base="$n_home/.agents/skills"
if [[ -f "$n_base/$WGM/SKILL.md" && ! -e "$n_base/teach-me" && ! -e "$n_base/quiz-me" && ! -e "$n_base/rugged" ]]; then
  ok "T14 --no-companions installs wgm without the companion skills"
else
  bad "T14 --no-companions still installed companions into $n_base"
fi

# ---- T15/T16: role-agent adapters ride along with a host client ------------------
# Depth lives in scripts/test-agent-adapters.sh; these two keep the installer's own harness honest
# about the fact that selecting a host now installs role files outside the skills tree.
a_home="$WORK/t15"; mkdir -p "$a_home"
HOME="$a_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client all --force >/dev/null 2>&1
if [[ -f "$a_home/.copilot/agents/wgm-implementer.agent.md" \
   && -f "$a_home/.claude/agents/wgm-implementer.md" \
   && -f "$a_home/.copilot/agents/.wgm-adapters" \
   && ! -e "$a_home/.agents/agents" ]]; then
  ok "T15 host clients also get their role adapters, and the generic .agents client gets none"
else
  bad "T15 expected copilot/claude role adapters (with receipts) and no .agents adapter dir"
fi

b_home="$WORK/t16"; mkdir -p "$b_home"
out="$(HOME="$b_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client all --force --no-agents 2>&1)"; rc=$?
if [[ -f "$b_home/.agents/skills/$WGM/SKILL.md" && ! -e "$b_home/.copilot/agents" && ! -e "$b_home/.claude/agents" ]]; then
  ok "T16 --no-agents installs the portable skill with no role adapters"
else
  bad "T16 --no-agents still produced adapter directories under $b_home"
fi
if [[ "$rc" -eq 0 ]] && review_handoff "$out"; then
  ok "T16 opting out of adapters does not waive independent review"
else
  bad "T16 --no-agents summary lost the blocked independent-review handoff"
fi

# The generic client's non-dry summary is a separate public branch from the opt-out message.
out="$(HOME="$b_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] && review_handoff "$out" && contains "$out" "Role agents: none installed"; then
  ok "T16 generic-client install keeps correctness review mandatory"
else
  bad "T16 generic-client summary lost the blocked independent-review handoff"
fi

# ---- T17: adapter ownership is proven by a marker, never by a matching name ------
# The install-time hazard is adoption: a file that merely shares a wgm role name must survive an
# install, stay out of the receipt, and survive the uninstall that follows.
c_home="$WORK/t17"; c_dir="$c_home/.copilot/agents"; mkdir -p "$c_dir"
printf -- '---\nname: Someone Elses Validator\ndescription: not wgm\n---\nkeep me\n' > "$c_dir/wgm-validator.agent.md"
HOME="$c_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client copilot >/dev/null 2>&1
t17_claimed=0
grep -qxF 'wgm-validator.agent.md' "$c_dir/.wgm-adapters" && t17_claimed=1
HOME="$c_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client copilot --uninstall >/dev/null 2>&1
if [[ "$t17_claimed" -eq 0 ]] \
   && grep -q 'keep me' "$c_dir/wgm-validator.agent.md" \
   && [[ ! -e "$c_dir/wgm-implementer.agent.md" && -d "$c_dir" ]]; then
  ok "T17 a foreign file sharing a wgm role name is never stamped, claimed, or removed"
else
  bad "T17 the installer adopted a foreign agent file in $c_dir"
fi

# ---- T18: Otto reads user skills from its own home only ---------------------------
# ~/.agents/skills is invisible to Otto at user scope, so a missed detection means no wgm at all there.
o_home="$WORK/t18"; mkdir -p "$o_home/.otto"
HOME="$o_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user >/dev/null 2>&1
if [[ -f "$o_home/.otto/skills/$WGM/SKILL.md" && -f "$o_home/.otto/skills/rugged/SKILL.md" \
   && -f "$o_home/$SUB/SKILL.md" && ! -e "$o_home/.otto/agents" ]]; then
  ok "T18 auto detects ~/.otto, installs wgm and companions there, and invents no agent directory"
else
  bad "T18 auto did not install wgm into an existing ~/.otto (or created an agent directory)"
fi

n_home="$WORK/t18-none"; mkdir -p "$n_home"
HOME="$n_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user >/dev/null 2>&1
if [[ -f "$n_home/$SUB/SKILL.md" && ! -e "$n_home/.otto" ]]; then
  ok "T18 auto leaves a home without Otto alone"
else
  bad "T18 auto created ~/.otto for somebody who does not use Otto"
fi

HOME="$n_home" OTTO_HOME="$WORK/t18-moved/" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client otto >/dev/null 2>&1
if [[ -f "$WORK/t18-moved/skills/$WGM/SKILL.md" && ! -e "$n_home/.otto" ]]; then
  ok "T18 OTTO_HOME moves the Otto target"
else
  bad "T18 --client otto ignored OTTO_HOME"
fi

# A link somebody made by hand is replaced by a copy; what it pointed at must survive.
l_home="$WORK/t18-link"; mkdir -p "$l_home/.otto/skills" "$l_home/.agents/skills"
HOME="$l_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client agents >/dev/null 2>&1
ln -s "../../.agents/skills/$WGM" "$l_home/.otto/skills/$WGM"
HOME="$l_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client otto >/dev/null 2>&1
if [[ ! -L "$l_home/.otto/skills/$WGM" && -f "$l_home/.otto/skills/$WGM/SKILL.md" && -f "$l_home/$SUB/SKILL.md" ]]; then
  ok "T18 a hand-made link is refreshed without touching the install it pointed at"
else
  bad "T18 refreshing a linked Otto install damaged the link target or left the link"
fi

w_home="$WORK/t18-win"; mkdir -p "$w_home/.otto"
out="$(HOME="$n_home" WGM_FORCE_WSL=1 bash "$INSTALL" --user --client otto --windows-home "$w_home" --dry-run 2>&1)"; rc=$?
if [[ "$rc" -eq 0 ]] && contains "$out" "$n_home/.otto/skills/$WGM" && ! contains "$out" "$w_home/.otto"; then
  ok "T18 WSL does not mirror Otto into the Windows home, where Otto does not run"
else
  bad "T18 WSL mirrored Otto into the Windows home (rc=$rc)"
fi

p_dir="$WORK/t18-proj"; q_dir="$WORK/t18-proj-otto"; mkdir -p "$p_dir" "$q_dir"
(cd "$p_dir" && HOME="$o_home" WGM_FORCE_WSL=0 bash "$INSTALL" --project >/dev/null 2>&1)
(cd "$q_dir" && HOME="$o_home" WGM_FORCE_WSL=0 bash "$INSTALL" --project --client otto >/dev/null 2>&1)
if [[ -f "$p_dir/$SUB/SKILL.md" && ! -e "$p_dir/.otto" && -f "$q_dir/.otto/skills/$WGM/SKILL.md" ]]; then
  ok "T18 project scope shares .agents/skills with Otto unless Otto alone is asked for"
else
  bad "T18 project-scope Otto target is wrong"
fi

HOME="$o_home" WGM_FORCE_WSL=0 bash "$INSTALL" --user --client otto --uninstall >/dev/null 2>&1
if [[ ! -e "$o_home/.otto/skills/$WGM" && ! -e "$o_home/.otto/skills/rugged" && -d "$o_home/.otto" \
   && -f "$o_home/$SUB/SKILL.md" ]]; then
  ok "T18 uninstall removes the Otto copy only"
else
  bad "T18 uninstall left the Otto copy, or removed more than it"
fi

echo ""
echo "install tests: ${PASS} passed, ${FAIL} failed"
if [[ "$FAIL" -eq 0 ]]; then echo "install: GREEN"; exit 0; else echo "install: RED" >&2; exit 1; fi
