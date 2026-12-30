# Running wgm on Otto

[Otto](https://github.com/agent-frontier/otto) gives the model one tool, bash, and has no subagent primitive by
design. wgm's protocol runs as it is. Its two independent reviews need a separate process each, and
`otto -p` is one: a new session that has seen nothing of the author's conversation.

## Install

```bash
./scripts/install.sh --client otto   # ~/.otto/skills, or $OTTO_HOME/skills
otto skills                          # wgm, teach-me, quiz-me and rugged should be listed
```

`auto` includes Otto when its home directory exists. Start a new session afterwards: Otto lists skills only
when a session begins. Otto does not read `~/.agents/skills` at user scope. In a project it reads
`.agents/skills` and `.otto/skills`, once you trust the folder.

## Independent review

Commit the candidate first, and leave the tree alone until the verdicts are in. Run one process per
role, in this order, and stop at the first CHANGES-REQUESTED:

```bash
WGM="${OTTO_HOME:-$HOME/.otto}/skills/wgm"
SHA="$(git rev-parse HEAD)"
OUT="$(mktemp -d)"                   # outside the tree under review
```

Write `$OUT/brief.md` with the task and acceptance criteria (plan entry and spec path), the exact validation
command with its exit code and last lines of output, and the one recorded ruggedness verdict. Then:

```bash
for role in wgm-spec-reviewer wgm-quality-reviewer; do
  {
    echo "Read $WGM/.github/agents/$role.agent.md and act as that role. You did not write this change."
    echo "Review commit $SHA only (git show $SHA). Do not edit, commit, or reset anything."
    echo "End with PASS or CHANGES-REQUESTED alone on a line, then any reservations."
    cat "$OUT/brief.md"
  } | otto -p - > "$OUT/$role.md" 2> "$OUT/$role.log" || { echo "$role did not finish"; break; }
  cat "$OUT/$role.md"
  grep -qx 'CHANGES-REQUESTED' "$OUT/$role.md" && break
  grep -qx 'PASS' "$OUT/$role.md" || { echo "$role gave no verdict"; break; }
done
```

- A review can outlast one tool call. Give the call a long timeout, or start it detached and read the log.
- Do not name `scenarios/` in the brief; only the validator opens it.
- A nonzero exit, an empty report, or no verdict line is **not** a PASS. The gate stays blocked.
- Record the reviewed commit, both verdicts, and any reservations as [subagents](subagents.md) requires.
- The default is `same-family` independence. `otto --provider … --model … -p -` on another model
  family makes it `cross-family`; record which one it was.
- "Do not edit" is an instruction, not a sandbox. Check `git status` and `git rev-parse HEAD` afterwards.
- Each review is a paid model run. If the operator has not agreed to that, hand the review to a person.

## Loop and docs audit

```bash
WGM="${OTTO_HOME:-$HOME/.otto}/skills/wgm"
"$WGM/scripts/loop.sh" build 5 -- otto -p
"$WGM/scripts/audit.sh" --scope "docs/ and README.md" -- otto -p
```

Otto asks for no approval and has no sandbox, so there is no permission flag to add. For unattended runs,
put the boundary outside it with `loop.sh --devcontainer` or a container of your own.

## What is proven

Installation and discovery are observed on Linux. Headless invocation is Otto's documented interface, and
no end-to-end wgm run on Otto is recorded yet. The entry in
[`compatibility/harnesses.json`](../compatibility/harnesses.json) is `Degraded` for the missing subagent
primitive; see [harness portability](harness-portability.md) for what that means.
