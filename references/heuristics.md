# Heuristics — wgm's retained juice

The curated, version-controlled ledger of **durable, cross-project** lessons that have graduated out
of ephemeral `.wgm/memories.md` into the shared skill. This is wgm's long-term memory: each entry
changed how wgm behaves *everywhere*, not just in one build. See
[`self-improvement.md`](self-improvement.md) for how lessons get here.

**Adding an entry** (one thought per entry):
- **Heuristic** — the durable rule, stated as an imperative.
- **Why** — the failure it prevents or the value it adds.
- **Provenance** — where it was learned (a dogfood run, a `[learn]` issue, an influence).
- **Landed in** — the skill artifact that now enforces it.

Each entry is its own fragment in [`heuristics/`](heuristics/README.md), which explains how to add
one. The sections below are compiled from those fragments when a release is prepared, so never edit
them by hand; between releases the fragments are the authoritative ledger, and this file can lag.

Prune or merge entries that a protocol change has made redundant — the ledger stays lean, like the
memory it graduates from. Do not pin a volatile entry count in this header; when an audit needs the
current count, run `python3 scripts/compile_heuristics.py --lint`, which reports it, and record the
date and result in the audit report.

## Triage & Grill
- **Heuristic:** keep high-blast-radius changes (auth, security, data migrations, public API or
  schema boundaries) off the Quick track even when the diff is 1–5 files.
  **Why:** file count measures change size, not reversibility or blast radius; a two-line auth or
  migration edit still needs Standard review and scenario assurance. **Provenance:** external
  research, `addyosmani/agent-skills`'s `skills/doubt-driven-development/SKILL.md` +
  `wanshuiyin/Auto-claude-code-research-in-sleep` (ARIS). **Landed in:** `SKILL.md` (Triage track
  table).
- **Heuristic:** if an unknown fork in Grill is an empirical fact observable by running a cheap
  local command or throwaway probe, run the probe and let the observation decide instead of asking
  the human.
  **Why:** asking a human what a 30-second local check can settle wastes an interview turn and swaps
  observable evidence for a guess; human questions belong to product, UX, and policy preferences.
  **Provenance:** external research, `backnotprop/pstack`'s `skills/poteto-mode/SKILL.md` +
  `tzachbon/smart-ralph`. **Landed in:** `references/grilling.md` · `SKILL.md` (Phase 1 — Grill).
- **Heuristic:** run a cross-requirement consistency scan before leaving Grill: contradictions,
  vague thresholds, and undefined referenced concepts must be resolved or made measurable.
  **Why:** requirements that look fine in isolation can still be mutually impossible or vague enough
  to fork the implementation once design starts. **Provenance:** external research, Kiro's
  `kiro.dev/docs/specs/analyze-requirements/`. **Landed in:** `references/grilling.md`
  (Grill-exit gate).
- **Heuristic:** reserve the Quick track for work that fits in one short prompt and one agent turn
  once clarification lands; if it still needs research or unsettled decisions, pay the loop tax.
  **Why:** "small diff" is not the same as "small ambiguity surface" — under-scoping a decisionful
  task as Quick skips exactly the ceremony that keeps it from drifting. **Provenance:** external
  research, `open-gsd/gsd-core`'s `docs/explanation/context-engineering.md` +
  `docs/explanation/the-phase-loop.md`. **Landed in:** `SKILL.md` (Triage track table).
- **Heuristic:** when a Quick-track task is genuinely a single task — one fix, one validation
  command, no multi-step demo path — let that task's own validation command double as the
  demo-validation task, and allow a single short paragraph in place of a formal plan/spec file.
  **Why:** two independent real dogfood runs in the same session, on unrelated codebases (a 3-file
  Java/Quarkus fix and a 2-file .NET fix), converged on the same friction without prompting: a
  formal plan artifact and a *separate* demo-validation task both felt like ceremony when the fix
  task and the demo path were already the same thing. **Provenance:** wgm dogfood, `[learn]` issue
  #56 (`SchwartzKamel/floci-az` Event Hubs `tls-cert` fix + `SchwartzKamel/blogster` `PostsController`
  compile-blocker fix). **Landed in:** `SKILL.md` (Plan-exit gate).
- **Heuristic:** scan ambiguity against a named taxonomy, then ask the highest
  **Impact × Uncertainty** question with a recommendation-first format.
  **Why:** a fixed scan catches the missing dimension an ad-hoc interview forgets, and a
  recommendation-first multiple-choice prompt lets the user advance with a one-word "yes" instead of
  spending a turn restating your own best option. **Provenance:** external research,
  `github/spec-kit`'s `templates/commands/clarify.md`. **Landed in:** `references/grilling.md`.

## Planning & artifact quality
- **Heuristic:** in brownfield repositories, structure spec requirements as explicit `ADDED`,
  `MODIFIED`, and `REMOVED` deltas against the existing baseline, and fold or archive completed
  deltas on ship.
  **Why:** greenfield-style specs blur existing behavior with the current change; explicit delta
  sections show reviewers and implementers the exact behavioral boundary being moved. **Provenance:**
  external research, `Fission-AI/OpenSpec`. **Landed in:** `references/artifacts.md` ·
  `assets/spec.template.md`.
- **Heuristic:** include an explicit kill / reversal criterion in every ADR naming what observation
  or threshold would prove the decision wrong and trigger superseding it.
  **Why:** hard-to-reverse choices suffer from sunk-cost inertia unless the condition that falsifies
  them is stated before implementation begins. **Provenance:** external research,
  `0xNyk/council-of-high-intelligence`. **Landed in:** `references/adr.md` ·
  `assets/adr.template.md`.
- **Heuristic:** let a scenario tighten its governing spec but never weaken it, and map each atomic
  expectation (one step may hold several) to one direct assertion before final scoring.
  **Why:** a looser scenario awards full marks to a build that violates its spec, and a step with
  several expectations can pass on one. **Provenance:** `[learn]` issue #127. **Landed in:**
  `references/scenarios.md` (Scenarios vs specs vs backpressure).
- **Heuristic:** treat a spec-quality checklist as "unit tests for English," and re-run it after
  each accepted Grill answer until the pass count stabilizes.
  **Why:** readiness scoring works better as a confirmation step than as the first place basic
  requirement rot is discovered; a living checklist surfaces clarity/coverage gaps while they are
  still cheap to fix. **Provenance:** external research, `github/spec-kit`'s
  `templates/commands/checklist.md` + `templates/commands/specify.md`. **Landed in:**
  `references/artifacts.md`.

## Loop discipline
- **Heuristic:** launch long gates in their own session with stdin detached and a persistent log; poll
  briefly; treat an interrupted wait as unknown and never restart a live run.
  **Why:** interrupting the tool call killed background jobs in the shell's process group.
  **Provenance:** `[learn]` issue #180. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** separate `grep -c` no-match exit status (`|| true`) from its count output in shell
  progress counters, and regression-test `0`, `1`, and multiple completed tasks explicitly.
  **Why:** with zero matches `grep -c` prints `0` and exits `1`, so `grep -c ... || echo 0` emits
  two lines (`0\n0`) that break numeric comparisons with an arithmetic syntax error even when the
  runner itself exits `0`. **Provenance:** `[learn]` issue #140. **Landed in:** `scripts/loop.sh` ·
  `scripts/test-loop.sh` · `references/ralph-loop.md`.
- **Heuristic:** verify historical intent (`git log -p -S "<symbol>"`) before calling an absence,
  omitted fallback, or isolated boundary a bug, and fix the producing boundary once rather than
  adding downstream consumer repair shims.
  **Why:** an isolation or omission is often a deliberate architectural or security boundary, and
  consumer-side repair shims leave the producer emitting bad state while multiplying representations.
  **Provenance:** external research, `NousResearch/hermes-agent`'s `AGENTS.md` +
  `morluto/rea`'s `AGENTS.md`. **Landed in:** `references/ralph-loop.md` (Standing guardrails) ·
  `companions/rugged/SKILL.md` (Phase 4 — Simplify).
- **Heuristic:** enforce monotonic task completion (`status: done` / `[x]` counts never decrease
  across a build iteration) and quarantine raw external web/search content out of auto-loaded plan
  and memory files.
  **Why:** stale-read or concurrent writes silently clobber completed tasks without invalidating
  Markdown syntax, and untrusted third-party text pasted into `IMPLEMENTATION_PLAN.md` or
  `.wgm/memories.md` is re-injected into context on every subsequent iteration. **Provenance:**
  external research, `OthmanAdi/planning-with-files`. **Landed in:** `scripts/loop.sh`
  (`plan_done_count`) · `scripts/test-loop.sh` · `references/ralph-loop.md` (Standing guardrails).
- **Heuristic:** before writing framework- or SDK-specific code, inspect the project's dependency
  manifest or lockfile (`package.json`, `Cargo.toml`, `pyproject.toml`, `go.mod`) to pin the exact
  major/minor version in use.
  **Why:** training-memory defaults frequently mix incompatible major versions (e.g. React 18 vs 19,
  Tailwind 3 vs 4, Pydantic v1 vs v2), causing avoidable iteration churn. **Provenance:** external
  research, `addyosmani/agent-skills`'s `skills/source-driven-development/SKILL.md`. **Landed in:**
  `references/ralph-loop.md` (Standing guardrails).
- **Heuristic:** when pausing mid-iteration or picking up an interrupted session, leave a clean
  `wip:` checkpoint commit plus a cold-start resume note, and on pickup neither re-derive already-
  completed tasks from scratch nor trust an uncommitted self-report without checking the artifact.
  **Why:** mid-iteration stops otherwise leave dirty trees that the next session either discards or
  burns half its context re-auditing from zero. **Provenance:** external research,
  `backnotprop/pstack`'s `playbooks/pause-safely.md` + `playbooks/session-pickup.md`. **Landed in:**
  `references/ralph-loop.md` (Context rotation) · `SKILL.md` (Context hygiene & rotation).
- **Heuristic:** allow implementers targeted, justified edits to existing tests; treat test-only
  branches in production code as a review finding.
  **Why:** a blanket ban on test edits pushed an implementer to add a production shim that existed
  only to keep an obsolete assertion green. **Provenance:** `[learn]` issue #132. **Landed in:**
  `references/subagents.md` (Dispatch points).
- **Heuristic:** write issue, PR, and comment bodies to a file and pass them with `--body-file`;
  never put Markdown backticks in a double-quoted shell argument.
  **Why:** POSIX shells run backticks inside double quotes as command substitution, and a
  Windows-to-WSL hop hides the quoting. **Provenance:** `[learn]` issue #129. **Landed in:**
  `references/ralph-loop.md` (Standing guardrails).
- **Heuristic:** classify tracked history, ignored generated residue, and unrelated user files before
  cleanup; preserve tracked metrics and remove only known task-owned stale output.
  **Why:** a blanket cleanup can erase historical evidence or concurrent work merely because it lives
  beside disposable lane files. **Provenance:** `[learn]` issue #107. **Landed in:**
  `references/artifacts.md` · `references/ralph-loop.md` · `SKILL.md` · `evals/evals.json`.
- **Heuristic:** default to Ralph-full (genuinely fresh context per iteration via `scripts/loop.sh`)
  whenever a non-interactive agent invocation is available, not only for large/ambiguous builds;
  reserve Ralph-lite (in-session) for interactive-only hosts or Quick-track work.
  **Why:** the original technique's own definition is "Ralph is a technique. In its purest form,
  Ralph is a Bash loop" — a single monolithic process with progress living on disk, not model
  context, between passes. Treating in-session execution as the default rather than the fallback
  quietly settles for the weaker, compromise form of the technique even when the purer form is one
  subprocess call away. **Provenance:** external research, `ghuntley/how-to-ralph-wiggum` +
  ghuntley.com/loop (Geoffrey Huntley's original Ralph definition). **Landed in:** `SKILL.md`
  (Phase 0 — Decide loop mode) · `references/ralph-loop.md` (Ralph-lite vs Ralph-full) ·
  `docs/operator/running-the-loop.md`.
- **Heuristic:** verify the project's working tree is clean before the first loop iteration.
  **Why:** prompt-only skills lack shadow-checkpoint infrastructure; a clean git baseline keeps the
  repo's own history as a reliable rollback path when an iteration destabilizes the tree.
  **Provenance:** external research, `RooCodeInc/Roo-Code`'s
  `src/services/checkpoints/ShadowCheckpointService.ts`. **Landed in:** `SKILL.md` (Phase 2.5 —
  Preflight).
- **Heuristic:** before treating a local clone as a live dogfood target, `git fetch` it and
  check for archival/retirement signals (`ARCHIVED.md`, a retirement/archive commit message, or
  GitHub's archived-repository flag). **Why:** a stale local clone can silently hide that upstream
  has already been retired, so wgm can do technically correct work and even open a real PR against a
  project whose owner has already declared no further work is expected. **Provenance:** wgm
  dogfood, `[learn]` issue #59 (`SchwartzKamel/blogster`, stale local clone masking upstream
  retirement). **Landed in:** `references/self-improvement.md` (Health check target-freshness
  guardrail).
- **Heuristic:** probe the selected headless agent's write capability before the first paid
  iteration, and fail a build after repeated successful no-progress iterations.
  **Why:** a read-only sandbox can return exit 0 while producing no artifact, burning the full loop
  budget; `plan_changed=0` is already measured and must be a stall signal, not passive telemetry.
  **Provenance:** `[learn]` issue #94. **Landed in:** `scripts/loop.sh`, `scripts/test-loop.sh`,
  `docs/reference/cli-loop.md`.
- **Heuristic:** treat `loop.sh --commit` as exclusive worktree ownership: require a clean baseline,
  declare iteration-owned paths, and refuse undeclared staging.
  **Why:** `git add -A` cannot distinguish a concurrent human edit from the loop's work, so a
  successful commit can silently claim unrelated changes. **Provenance:** `[learn]` issue #95.
  **Landed in:** `scripts/loop.sh`, `scripts/test-loop.sh`, `references/ralph-loop.md`.
- **Heuristic:** treat an A→B→A→B alternation across four iterations as a named oscillation, and
  break it with a no-revert, different-architecture steer.
  **Why:** generic diff churn notices motion but misses the stronger signal that the loop is
  literally bouncing between two states; naming it justifies a harder intervention than another
  small tweak. **Provenance:** external research, `foundatron/octopusgarden`'s
  `internal/attractor/oscillation.go`. **Landed in:** `references/stall-recovery.md`.
- **Heuristic:** when the genes artifact reveals a component DAG, converge the components in
  topological mini-loops before running the full integration pass.
  **Why:** foundational layers stabilize cheaper in isolation, and later layers get higher-signal
  context from already-converged dependencies instead of fighting the whole stack at once.
  **Provenance:** external research, `foundatron/octopusgarden`'s `docs/gene-transfusion.md` +
  `internal/attractor/toposort.go`. **Landed in:** `references/gene-transfusion.md`.
- **Heuristic:** after a task's validation command exits 0, commit that iteration with a
  Conventional Commits message. **Why:** one green task per commit keeps history aligned with the
  plan's one-task loop without leaving broken commits behind. **Provenance:** external research,
  `Aider-AI/aider`'s Conventional-Commits-style auto-commit workflow. **Landed in:** `SKILL.md`
  Loop · Record · `references/ralph-loop.md` (The per-iteration algorithm).
- **Heuristic:** search exact task-named identifiers first, then follow their callers/importers
  before deciding where to edit. **Why:** conceptual keyword search misses the real change surface,
  and stopping at the defining file misses the files that actually need changing. **Provenance:**
  external research, `Aider-AI/aider`'s `aider/repomap.py`. **Landed in:**
  `references/ralph-loop.md` (Standing guardrails).
- **Heuristic:** before running a task's full validation command, diff actually-touched files
  against its declared files/areas from `IMPLEMENTATION_PLAN.md` as a cheap pre-check.
  **Why:** a mismatch (e.g. a task scoped to `schema/` touching UI files) is an early signal of
  scope/spec drift — catching it before the validation budget is spent beats discovering it only
  after a full, possibly expensive run finishes. **Provenance:** external research,
  `saitarrun/devforge-ai`'s `ralph-loop` skill (its "Sentinel" health check). **Landed in:**
  `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** never run a project- or crate-wide auto-formatter mid-iteration; format only the
  exact files this task touched. **Why:** a blanket formatter rewrites untouched files, leaving
  stray churn that blocks a branch switch and buries the one-task diff in reformatting noise.
  **Provenance:** wgm dogfood, `[learn]` issue #37 (Rust `cargo fmt -p` rewrote 14 files, 2 were the
  task). **Landed in:** `references/ralph-loop.md` (Standing guardrails) · `SKILL.md` Loop · Implement.
- **Heuristic:** extend "search before you build" past the local repo to declared dependencies and
  mandated companion tools; if one already ships the capability, drop the task and wire it in.
  **Why:** a repo-only grep can't see a capability that lives in a sibling tool the project composes
  with, so it stays invisible to the standard guardrail. **Provenance:** wgm dogfood, `[learn]` issue
  #31. **Landed in:** `references/ralph-loop.md` (Standing guardrails) · `SKILL.md` Loop · Analyze.
- **Heuristic:** in an autonomous, manual-merge loop, cap concurrent open PRs (~3-5); past the cap,
  the next iteration consolidates existing PRs instead of opening another one. **Why:** an
  open-ended stream of net-new PRs floods the maintainer and deepens the shared-file conflict
  surface while nothing actually lands — merged value beats more net-new work. **Provenance:** wgm
  dogfood, `[learn]` issue #36 (18 PRs open, 0 merged). **Landed in:** `references/ralph-loop.md`
  (Stop/regenerate conditions) · `SKILL.md` Stop conditions.
- **Heuristic:** search the codebase for an existing implementation before building anything.
  **Why:** assuming a feature is missing and rebuilding it is a top loop-failure mode.
  **Provenance:** ghuntley/Ralph standing guardrail. **Landed in:** `SKILL.md` Loop · Analyze.
- **Heuristic:** advance exactly one task per iteration and write handoff-quality state before
  stopping. **Why:** a fresh context must be able to resume from the plan alone.
  **Provenance:** Ralph loop. **Landed in:** `SKILL.md` Iteration-exit gate.

## Backpressure
- **Heuristic:** on one unenforced documented promise, enumerate the whole list and add one
  representative fixture per promise on raw data; keep prose and rule one-to-one.
  **Why:** single-case fixes earned one review round per mismatch.
  **Provenance:** `[learn]` issue #179. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** validate a release/installer helper against the artifact format of the tool
  version it installs, not only the configured version string: inspect canonical asset names and
  the signature verification path, pin a compatible helper revision, never bypass signature
  checks, preserve the failed release, and require a real workflow rerun; source-only approval is
  not release proof.
  **Why:** an older installer can request a detached-signature asset a modern tool no longer
  publishes while source tests and ordinary CI stay green.
  **Provenance:** `[learn]` issue #177. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** build valid retained input so the next operation exceeds the documented capacity
  bound by exactly one byte; a record-multiple (aligned) fill is not enough. Assert output size and
  retained-generation bytes, kill a raised-limit mutant, and count compilation failures separately
  from assertion kills.
  **Why:** an aligned fill passes while a small limit increase survives.
  **Provenance:** `[learn]` issue #173. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** propagate overflow and end-of-stream state from the capture boundary to the completion gate and reject when evidence was lost.
  **Why:** a retained tail can look like success while the failure prefix was discarded.
  **Provenance:** `[learn]` issue #172. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** launch the process under test with SIGINT reset to default and assert the disposition; use SIGTERM otherwise.
  **Why:** background jobs start with SIGINT ignored and bash cannot trap it.
  **Provenance:** `[learn]` issue #167. **Landed in:** `references/hard-to-test-domains.md`.
- **Heuristic:** match the CI runner's observed ShellCheck version locally (from the CI log or the
  runner image's package list), reproduce with that exact release, and annotate indirect
  invocations. Call it a pin only where a pin exists.
  **Why:** newer local ShellCheck can be silent where CI fails with SC2317.
  **Provenance:** `[learn]` issue #166; corrected by docs-audit A7. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** test latency longer than the poll interval; use monotonic last-applied ordering and a bounded in-flight window.
  **Why:** discarding all responses once a newer request starts starves progress.
  **Provenance:** `[learn]` issue #162. **Landed in:** `references/hard-to-test-domains.md`.
- **Heuristic:** probe the actual target before adopting an installed validation script, and preserve the original failure as origin evidence.
  **Why:** installed scripts can bind to their own distribution root.
  **Provenance:** `[learn]` issue #161. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** verify helper binaries and dynamic data in the shipped non-root runtime and assert the packaged check executed; keep execution separate from detection yield.
  **Why:** a zero-result scan can mean zero checks ran.
  **Provenance:** `[learn]` issue #160. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** grep the real `--help` for every flag a publish script passes, with a bogus-flag counterfactual.
  **Why:** fake executables on PATH cannot see flag drift.
  **Provenance:** `[learn]` issue #158. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** make process and state inspection tri-state (exit 1 absent, 0 alive, other uninspectable) and use a bracket pattern against self-match.
  **Why:** `! pgrep` and empty-output checks read a failed probe as clean.
  **Provenance:** `[learn]` issue #157. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** keep a whole-repo gate from rewriting tracked dependency manifests (prefer stdlib
  over a direct use of an indirect-only dependency) and run it with an isolated `HOME` whose
  prerequisite paths point only at verified read-only copies (never an operator checkout or the
  real HOME), so tool tests cannot read credentials or leave untracked artifacts.
  **Why:** `go fmt`/`go vet` can rewrite `go.mod`, and real-HOME tests leak or read operator state.
  **Provenance:** `[learn]` issue #150. **Landed in:** `references/validation-env.md`.
- **Heuristic:** require a nonempty fixture request through the actual entry point, observe the
  underlying transport or action, and include an omitted-dispatch counterfactual; never label a
  stub or empty-input test end-to-end.
  **Why:** empty inputs and manually incremented counters go green without crossing the production
  boundary.
  **Provenance:** `[learn]` issue #146. **Landed in:** `references/ralph-loop.md`,
  `.github/agents/wgm-quality-reviewer.agent.md`.
- **Heuristic:** when isolating `HOME`, inventory HOME-relative companion repositories during
  preflight and restore verified read-only copies inside the isolation; never copy credentials or
  runtime state, never weaken the sandbox or assertions, re-run affected cases then the full gate.
  **Why:** isolation can remove legitimate prerequisites, failing sandbox cases before their logic.
  **Provenance:** `[learn]` issue #145. **Landed in:** `references/validation-env.md`.
- **Heuristic:** make a validation container own its own lifetime (`--rm` plus an inner or engine
  timeout, self-written log/exit status in a mounted results dir, dual `--cidfile` + stdout ID
  capture, signal-shielded `EXIT` job join, and post-exit absence proof) instead of relying on
  shell-trap cleanup alone.
  **Why:** shell traps cannot survive `SIGKILL`, pre-registration signals, or `--rm` racing `--cidfile`
  reads, and treating a container-runtime probe error as "container absent" hides leaked containers;
  field-testing with mid-run `SIGKILL` proves self-cleanup. **Provenance:** `[learn]` issue #142.
  **Landed in:** `references/validation-env.md` (Safety & footguns).
- **Heuristic:** when validating native apps, CLIs, or desktop launchers, isolate `HOME`,
  `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, and app-specific data/update directories into a disposable
  `mktemp -d` scratch home, and use differential oracle harnesses (reference vs. candidate on
  identical inputs) for ports and rewrites.
  **Why:** unisolated app launches corrupt the operator's real `~/.local/share` or `~/.config`, and
  differential oracles catch subtle behavioral drift across hundreds of cases that hand-written
  assertions miss. **Provenance:** external research, `horizon-rust/horizon`'s `AGENTS.md`.
  **Landed in:** `references/hard-to-test-domains.md` (Build the harness first).
- **Heuristic:** guard against test tampering in the diff (deleted tests, new skip/xfail/ignore
  markers, weakened assertions) unless an acceptance criterion authorizes it, and for bug fixes
  prove the regression test fails on the merge-base and passes on `HEAD`.
  **Why:** an agent can turn a red suite green by deleting or skipping a test, and a bug-fix test
  that already passes on the unpatched base proves nothing about the fix. **Provenance:** external
  research, `no-human-ai/no_human`'s tamper guard and reproduction gate. **Landed in:**
  `references/ralph-loop.md` (Backpressure in depth) · `SKILL.md` (Loop Validate step).
- **Heuristic:** give every behavior-change test at least one input where the old and new code
  disagree, and make scoping tests assert that out-of-scope data is absent.
  **Why:** tests built on inputs both versions handle the same way pass before and after the fix,
  and a presence-only scope test misses leaks. **Provenance:** `[learn]` issue #131. **Landed in:**
  `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** when a hosted CI run fails within seconds and no job starts, read its annotations
  for a billing or spending-limit block before editing workflow files.
  **Why:** that signature is an account block, neither a pass nor a source failure; disclose it
  and keep the exact local gates authoritative. **Provenance:** `[learn]` issue #130. **Landed
  in:** `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** back every named-support claim (engine, profile, platform, format) with a positive
  test that drives the shipped artifact for that target through its real path and asserts its
  support level, matched rule, and evidence source. **Why:** generic matcher tests stay green while
  the bundled path is broken. **Provenance:** `[learn]` issue #128. **Landed in:**
  `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** prove each claimed guard, branch, and ordering with a mutant (a deliberate small
  break) that a test fails on; a compile error is not a kill, and every survivor is proven
  equivalent or recorded as a gap.
  **Why:** green tests passed code whose retry branch never fired, and a harness bug silently
  turned mutants into deletions. **Provenance:** `[learn]` issue #126. **Landed in:**
  `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** where a spec is exact, assert exactly (event count and variant, bytes or digest,
  sequence range, the specific terminal error) and check that each test measures what its name
  claims. **Why:** a generic rejection or an error string passes while a required typed outcome is
  missing. **Provenance:** `[learn]` issue #125. **Landed in:** `references/ralph-loop.md`
  (Backpressure in depth).
- **Heuristic:** before calling a suspected race, ordering bug, leak, or unbounded growth confirmed
  (or ruled out), measure it with a minimal instrumented probe: a counter, a byte tally, a stress
  loop. **Why:** code-tracing missed an unbounded eviction loop, a stress-only race, and a double
  send that only a count of bytes on the wire exposed. **Provenance:** `[learn]` issue #124.
  **Landed in:** `references/stall-recovery.md` (Wonder).
- **Heuristic:** compare installed-package floating or statistical outputs with documented
  absolute/relative tolerances and special-value expectations, not exact decimal strings.
  **Why:** platform math and reduction order can legitimately move low-order digits; exact-string
  goldens either flap or get "fixed" by unjustified tolerance inflation. **Provenance:** `[learn]`
  issue #110. **Landed in:** `references/ralph-loop.md` (Backpressure in depth) ·
  `references/scoring.md` · `evals/evals.json` · `scripts/test-check-evals.sh`.
- **Heuristic:** before documenting a public mathematical API, make undefined or out-of-domain
  inputs explicit in the contract and pin them with deterministic boundary tests.
  **Why:** happy-path examples and current implementation behavior do not tell callers whether edge
  inputs error, clamp, return NaN, or carry another status. **Provenance:** `[learn]` issue #109.
  **Landed in:** `references/grilling.md` · `references/ralph-loop.md` (Backpressure in depth) ·
  `evals/evals.json` · `scripts/test-check-evals.sh`.
- **Heuristic:** when a consumer runs on the other side of a virtualization boundary (a Windows
  process calling a service inside WSL, a host tool calling a VM guest), prove reachability with a
  probe that *runs on the consumer's OS* and declares the platform it ran on — and keep `localhost`
  as the default only for same-side probes.
  **Why:** a guest-side `curl` never crosses the boundary, so it reports green while the real
  consumer cannot connect; a loopback-only publish is invisible from the other side, and only an
  origin-declaring probe stops a same-side run from being relabeled as cross-boundary evidence.
  **Provenance:** `[learn]` issue #101 (a service on WSL loopback unreachable through the Windows
  interop path, reachable at the WSL IPv4 address once published on all interfaces). **Landed in:**
  `scripts/test-wsl-windows-boundary.sh` · `scripts/test-wsl-reachability.ps1` ·
  `references/hard-to-test-domains.md` (Cross-OS boundary reachability) ·
  `references/validation-env.md` · `docs/operator/containers.md` · `evals/evals.json` ·
  `scripts/test-check-evals.sh`.
- **Heuristic:** keep offline proxy, live-service, and release evidence in separate tiers.
  **Why:** a local stub or proxy can validate the path it exercised while the real managed service or
  deploy path is still broken, absent, or unobserved. **Provenance:** `[learn]` issue #104.
  **Landed in:** `references/ralph-loop.md` (Backpressure in depth) ·
  `references/validation-env.md` · `evals/evals.json`.
- **Heuristic:** verify omission-style tool arguments at the real model→adapter→CLI boundary, and
  normalize only the contract-documented sentinel for that exact field.
  **Why:** real models can serialize "missing" as a sentinel string that a fake harness never emits; global normalization erases
  legitimate values and hides invalid input instead of rejecting it. **Provenance:** `[learn]`
  issue #106. **Landed in:** `references/ralph-loop.md` (Backpressure in depth) ·
  `references/subagents.md` · `evals/evals.json`.
- **Heuristic:** for embedded-host integrations, make the first validation task a minimal real-host
  bootstrap against the shipped runtime.
  **Why:** desktop compilation and offline tests can pass while the real host cannot load, listen, or
  discover the integration at all. **Provenance:** `[learn]` issue #111. **Landed in:**
  `references/hard-to-test-domains.md` · `references/ralph-loop.md` (Backpressure in depth) ·
  `evals/evals.json`.
- **Heuristic:** when a validation adapter rewrites an intermediary's published command, model its
  actual escape semantics and execute the transformed command under the real shell with
  hostile-but-valid inputs.
  **Why:** idealized string replacement can report green while the real intermediary or shell changes
  meaning on `%`, `\`, or path characters the adapter ignored. **Provenance:** `[learn]` issue #112.
  **Landed in:** `references/ralph-loop.md` (Backpressure in depth) · `references/subagents.md` ·
  `evals/evals.json`.
- **Heuristic:** inspect the pinned SDK contract and inject delayed or rejected async through the real
  SDK before trusting mocks.
  **Why:** synchronous or method-level mocks hide missing awaits, detached initialization failures,
  and credential-cleanup bugs that appear only at the real async boundary. **Provenance:** `[learn]`
  issue #113. **Landed in:** `references/ralph-loop.md` (Backpressure in depth) ·
  `references/subagents.md` · `evals/evals.json`.
- **Heuristic:** when a project has a deploy pipeline distinct from its per-PR CI, treat PR-level
  green as proof a change is safe to merge, never as proof it shipped — explicitly check the
  separate deploy workflow's own latest run whenever a task's acceptance criteria implies reaching
  a live deployment, and treat a red one as a standing blocker surfaced immediately, not deferred to
  Ship/Handoff. **Why:** a real session merged 8 CI-green PRs while a separate post-merge deploy
  workflow's migration step had been silently failing since the first merge — 7 consecutive failed
  deploys, invisible for hours until the human asked why "complete" work wasn't live. **Provenance:**
  wgm dogfood, `[learn]` issue #60. **Landed in:** `references/ralph-loop.md` (Backpressure in
  depth) · `SKILL.md` (Loop Validate step · Ship/Handoff).
- **Heuristic:** when an outcome crosses a CDN, managed proxy, gateway, mesh, or ingress, read that
  intermediary's documented eligibility and transformation rules before optimizing the surrounding
  config.
  **Why:** request-side cache ineligibility can make a correct origin policy inert, while a downstream
  encoder may make an added compression tier a regression; the named artifacts can be internally
  correct and still not decide the outcome. **Provenance:** `[learn]` issue #87. **Landed in:**
  `references/ralph-loop.md` (Analyze) · `references/docs-audit.md`.
- **Heuristic:** execute the getting-started path in a clean environment, and treat capability-style
  prerequisites as incomplete until a command or exact link satisfies them.
  **Why:** accuracy audits can confirm "provide a database" is true while a newcomer still has no way
  to start one; only doing the journey exposes missing commands, options, and circular prerequisites.
  **Provenance:** `[learn]` issue #91. **Landed in:** `references/docs-audit.md` ·
  `docs/get-started/README.md`.
- **Heuristic:** after correcting a documented fact, search the whole corpus for both old and new
  values and record how any cited measurement can be regenerated.
  **Why:** stale copies survive in unrelated runbooks and agent guides, and an un-reproducible number
  cannot be independently checked. **Provenance:** `[learn]` issue #88. **Landed in:**
  `references/ralph-loop.md` · `references/docs-audit.md`.
- **Heuristic:** give structural documentation fleets a measured size band with a floor and ceiling,
  plus explicit keep/cut rules, and compare aggregate counts before and after.
  **Why:** a structure mandate without a budget inflates every lane, while trimming without a floor
  deletes security statements and runnable commands. **Provenance:** `[learn]` issue #89. **Landed in:**
  `references/docs-audit.md` · `docs/style-guide.md`.
- **Heuristic:** mark complete reference tables and reject blank or placeholder cells; derive
  constraints from validation logic rather than nearby constants.
  **Why:** a blank constraint cell looks valid to structural and style checks while the code hard-fails
  on the omitted bound. **Provenance:** `[learn]` issue #90. **Landed in:** `scripts/check-docs.sh`,
  `scripts/test-check-docs.sh`, `references/docs-audit.md`.
- **Heuristic:** when a skill already has an eval fixture, standardize the *graded* output on a
  per-run `grading.json` plus a cross-run `benchmark.json` before inventing bespoke summaries.
  **Why:** fixed schemas make manual judging automatable later, preserve assertion-level evidence,
  and make with-skill vs. baseline deltas comparable across runs. **Provenance:** external
  research, `anthropics/skills` `skill-creator` (`agents/grader.md`,
  `scripts/aggregate_benchmark.py`, `references/schemas.md`). **Landed in:**
  `references/evals.md` (Automated grading protocol).
- **Heuristic:** a trigger-eval table can be made executable by converting it to
  `{query, should_trigger}` JSON and detecting tool-use events early in the host stream, rather
  than waiting for full completion. **Why:** repeated trigger checks are stochastic and expensive;
  early event detection makes parallel trigger-rate measurement tractable. **Provenance:** external
  research, `anthropics/skills` `skill-creator/scripts/run_eval.py`. **Landed in:**
  `references/trigger-eval.md` (How to use this).
- **Heuristic:** adopt a formal `evals/evals.json` fixture (prompt + expected_output + assertions,
  graded with/without the skill) as a skill's own output-quality self-test, distinct from a
  trigger-classification fixture (`scripts/check-evals.sh` checks the fixture's shape only; grading
  stays manual/LLM-judged). **Why:** a skill's prompt-engineering (its `SKILL.md`/references
  text) has no natural unit test; a structured eval schema gives it one, closing exactly the
  self-test gap a trigger-only fixture leaves open. **Provenance:** external research,
  `agentskills/agentskills`'s `evaluating-skills.mdx` (the specification wgm already conforms to for
  `SKILL.md` structure). **Landed in:** `references/evals.md` · `evals/evals.json` ·
  `scripts/check-evals.sh`.
- **Heuristic:** when the build runtime is newer/odder than a key tool's tested baseline, make T1
  prove the whole toolchain end-to-end (a hello-world that really builds/runs) and pre-commit a
  runtime-pin fallback before feature work. **Why:** mid-build tooling stalls invalidate work that
  assumed a green build; a five-minute hello-world surfaces the incompatibility while it's still
  trivial to route around. **Provenance:** wgm dogfood, `[learn]` issue #34 (elm-pages/lamdera on a
  newer-than-LTS Node). **Landed in:** `references/ralph-loop.md` (Backpressure in depth) ·
  `SKILL.md` Plan-exit gate.
- **Heuristic:** before checking whether a runtime/toolchain is *newer* than a tool's tested
  baseline, first do a trivial presence check (`which <tool>` / a version probe) that it is
  installed **at all** — a distinct, cheaper, more basic failure mode than a version mismatch.
  **Why:** a real dogfood run's very first validation attempt failed immediately because the
  sandbox had no `java`/`JAVA_HOME` installed, forcing a mid-task detour to fetch a repo-local JDK
  before any real work could start — a one-line presence check at T1 is strictly cheaper than
  proving full end-to-end runtime compatibility and catches this more basic failure mode first.
  **Provenance:** wgm dogfood, `[learn]` issue #57 (`SchwartzKamel/floci-az`,
  Java/Quarkus). **Landed in:** `references/ralph-loop.md` (Backpressure in depth).
- **Heuristic:** for native apps, games, GUIs, or engines, the *first* task is building the headless
  harness (output capture, state probes, crash soaks). **Why:** there is no natural unit test to
  lean on, so a deterministic signal must be manufactured before any feature work.
  **Provenance:** hard-to-test-domains work. **Landed in:** `references/hard-to-test-domains.md`.
- **Heuristic:** a high satisfaction score never overrides a failing deterministic check.
  **Why:** an LLM judge can be charmed; a failing test cannot. **Provenance:** holdout-scoring +
  octopusgarden. **Landed in:** `SKILL.md` Backpressure · `wgm-validator`.

## Token economy
- **Heuristic:** never read back a file you just wrote or edited in the same turn, and flush
  visual/multimodal/browser inspections to disk after at most 2 view actions.
  **Why:** a just-written file is already in active context, and unrecorded multimodal observations
  evaporate as soon as the session rotates or compacts. **Provenance:** external research,
  `OthmanAdi/planning-with-files`. **Landed in:** `references/ralph-loop.md` (Tool-output budget).
- **Heuristic:** budget every tool output, not just the window — if a result may exceed ~2k tokens,
  write it to a file and print one summary line; view with ranges and search count-first.
  **Why:** one oversized output (a 300-hit grep, a full disassembly) overflows the window in a
  single step, so the ~50% rotation never fires. **Provenance:** `[learn]` issue #117. **Landed
  in:** `references/ralph-loop.md` (Tool-output budget) · `SKILL.md` (Context hygiene & rotation).
- **Heuristic:** single-token compaction is model-specific — verify keys against the target
  tokenizer; short ASCII keys are the portable default. **Why:** a CJK glyph is 1 token in OpenAI
  o200k but 2–3 in cl100k, so "kanji == 1 token" is false in general.
  **Provenance:** tiktoken measurement during the token-economy pass. **Landed in:**
  `references/artifacts.md` (Token economy) · `assets/state.template.toon`.
- **Heuristic:** declare keys once (tabular/TOON) for any state reloaded every iteration.
  **Why:** repeating verbose keys per row taxes every loop's context budget.
  **Provenance:** token-economy pass. **Landed in:** `references/artifacts.md` (Token economy).

## Review
- **Heuristic:** execute a documented procedure's published block verbatim against hostile fixtures, with injection markers, a success control and an error-swallowing canary.
  **Why:** rewriting a usage line hid a destructive defect in the published text.
  **Provenance:** `[learn]` issue #169. **Landed in:** `references/docs-audit.md`.
- **Heuristic:** encode fail-fast dependencies in published shell examples and test the exact fence with a forced prerequisite failure.
  **Why:** STOP comments and final exit checks let downstream commands run.
  **Provenance:** `[learn]` issue #164. **Landed in:** `references/docs-audit.md`.
- **Heuristic:** dispatch `/rugged review` before reviewers declare PASS, or add a same-SHA confirmation pass.
  **Why:** reviewers must not PASS without the ruggedness verdict in hand.
  **Provenance:** `[learn]` issue #159. **Landed in:** `references/subagents.md`.
- **Heuristic:** exclude holdouts from review artifacts, not just reviewer prompts; build role
  inputs from explicit path allow-lists before materializing diffs, test that excluded paths never
  appear, and on exposure preserve the incident and withhold blind satisfaction claims.
  **Why:** a broad baseline diff can embed hidden scenarios in an otherwise read-only review.
  **Provenance:** `[learn]` issue #149. **Landed in:** `references/scenarios.md`,
  `references/subagents.md`.
- **Heuristic:** keep any disposable `GIT_INDEX_FILE` used to snapshot an immutable review commit
  command-scoped (or `unset GIT_INDEX_FILE` before dispatching child agents), and have reviewers
  inspect the pinned commit SHA rather than repairing or resetting an unexpectedly dirty tree.
  **Why:** exporting `GIT_INDEX_FILE` and deleting the temporary index leaks a missing/empty index
  path into read-only reviewers, making `git status` and one-sided diffs report a fake dirty tree
  and wasting review context. **Provenance:** `[learn]` issue #141. **Landed in:**
  `references/subagents.md` (Dispatch points) · `.github/agents/wgm-spec-reviewer.agent.md` ·
  `.github/agents/wgm-quality-reviewer.agent.md` · `adapters/claude/agents/`.
- **Heuristic:** when reviewing a change that alters a signature, return value, event payload, or
  shared contract, grep and inspect connected callers outside the diff, require every finding to
  name a concrete trigger case ("no case, no finding"), and honor explicit `shortcut: <limit>,
  <when to upgrade>` comments unless expected load already crosses that limit.
  **Why:** benchmarks show 22% of regressions break untouched callers outside the diff, while
  speculative "consider..." findings add noise and punish documented scale trade-offs.
  **Provenance:** external research, `DietrichGebert/ponytail`'s `skills/ponytail-review/SKILL.md` +
  `skills/ponytail/SKILL.md`. **Landed in:** `references/subagents.md` (Why two stages) ·
  `.github/agents/wgm-quality-reviewer.agent.md` · `references/ralph-loop.md` (Standing guardrails).
- **Heuristic:** record whether non-author review independence was `same-family` (fresh session,
  same model family) or `cross-family` (a different model family).
  **Why:** a fresh session on the same model eliminates author-context rationalization, while a
  different model family additionally catches shared model blind spots; naming which ran keeps the
  review provenance honest. **Provenance:** external research,
  `wanshuiyin/Auto-claude-code-research-in-sleep` (ARIS) `skills/shared-references/reviewer-backends.md`.
  **Landed in:** `references/subagents.md` (The ruggedness gate).
- **Heuristic:** in rugged and risk reviews, state which rung of the five-step certainty ladder each
  load-bearing claim reached (prose assertion → cited `file:line` → walked failure trace → executed
  script/test against real code → reproduced in running system), and keep empirical claims below
  rung 4 as `UNKNOWN`.
  **Why:** a plausible prose explanation of why a change is safe reads as convincing whether or not
  it is true; naming the rung separates code-reading confidence from executed proof. **Provenance:**
  external research, `backnotprop/pstack`'s `skills/blast-radius/SKILL.md`. **Landed in:**
  `companions/rugged/SKILL.md` (Phase 5 — Field test).
- **Heuristic:** give a task's first candidate both full review passes; a later fix round that
  changes only the lines its findings named may take a scoped re-review, in which a non-author
  reviewer checks every changed line against those findings while the relevant checks rerun green.
  **Why:** a full re-review of a two-line fix costs a whole review cycle, while closing it unchecked
  throws the review away; a wider change, or a fix the checker wrote, still earns both full passes.
  **Provenance:** `[learn]` issue #121. **Landed in:** `references/subagents.md` (Dispatch points).
- **Heuristic:** give every reviewer one immutable commit and pause the writer until the verdict is
  in; if the commit moves, discard the stale review and restart against the new commit.
  **Why:** a review of a live worktree, or one reused after a revision, cannot be tied to the code
  that ships. **Provenance:** `[learn]` issue #119. **Landed in:** `references/subagents.md`
  (Dispatch points).
- **Heuristic:** treat a zero-findings PASS as a claim that must be justified in one sentence, not a
  silent default. **Why:** "PASS, nothing to say" hides whether the reviewer actually examined the
  artifact; requiring a clean-pass rationale keeps review high-signal without importing a
  false-positive culture. **Provenance:** external research, `BMAD-METHOD`
  `docs/explanation/adversarial-review.md` (adapted, not its "must find issues" rule). **Landed
  in:** `references/subagents.md` · `wgm-spec-reviewer` + `wgm-quality-reviewer`.
- **Heuristic:** route credible issues that clearly pre-date the current diff into a durable
  deferred-work ledger instead of blocking the present task. **Why:** pre-existing defects are real,
  but making every current change pay their cost confuses review signal and stalls unrelated
  progress; a dated ledger preserves them without misattributing them to the diff. **Provenance:**
  external research, `BMAD-METHOD` code-review triage/presentation steps (`step-03-triage.md`,
  `step-04-present.md`). **Landed in:** `references/subagents.md` (`.wgm/deferred-work.md` lane).
- **Heuristic:** run two independent review passes — spec-compliance, then code-quality.
  **Why:** a single reviewer conflates "right thing" with "built correctly" and blesses its own
  assumptions. **Provenance:** Superpowers two-stage review. **Landed in:** `references/subagents.md`
  · `wgm-spec-reviewer` + `wgm-quality-reviewer`.
- **Heuristic:** do not let a self-critique satisfy an adversarial-review requirement; scope self-review
  to process, cost, scope, and missing measurements, and point an independent reviewer at load-bearing
  claims.
  **Why:** an author can reliably question their own doubts but remains blind to facts they still
  believe, which is where shipped documentation and arithmetic errors hide. **Provenance:** `[learn]`
  issue #96. **Landed in:** `SKILL.md`, `references/subagents.md`, and both code-review agent briefs.
- **Heuristic:** treat persona findings and severity as hypotheses; verify them against the real
  artifact before promoting an Agent action, and preserve rejected findings with their evidence.
  **Why:** a plausible high-severity false positive can cause a correct document to be "fixed" into a
  wrong one; adjudication is not transcription. **Provenance:** `[learn]` issue #93. **Landed in:**
  `references/docs-audit.md`, `references/subagents.md`, the docs-writer brief, and the report template.

## Comparative & hard-to-test scoring
- **Heuristic:** require each validator blocker to cite an authored unconditional gate, a failing
  deterministic check, or an independently substantiated correctness defect; classify weighted or
  capped partial scores separately, and correct conflicting labels transparently without raising
  scores, rewriting history, weakening assertions, or inventing evidence.
  **Why:** an evidence-limited partial score was promoted to an unconditional stop although the
  authored scoring set only an overall threshold and no per-scenario minimum.
  **Provenance:** `[learn]` issue #151. **Landed in:** `references/scoring.md`,
  `.github/agents/wgm-validator.agent.md`, `evals/evals.json`.
- **Heuristic:** attribute harness-induced failures before reading a benchmark score: count harness
  notices and refused tool attempts per run, keep the scored result strict, report checker-accepted
  voided answers only as a labeled diagnostic, fix oversized tool output at its source, and point
  the CLI temp dir at the private run directory.
  **Why:** a harness substituted large tool results with a notice naming hidden tools, so the strict
  foreign-tool rule voided most runs of the stronger model, and spill files leaked to the host.
  **Provenance:** `[learn]` issue #147. **Landed in:** `references/evals.md`, `scripts/grade-evals.sh`.
- **Heuristic:** set `GIT_CEILING_DIRECTORIES` to the throwaway sandbox in `grade-evals.sh` so a
  candidate agent cannot walk up into a parent repository's `git log` when `TMPDIR` sits inside a
  checkout, and interleave candidate/baseline trials across tasks.
  **Why:** tool-using agents can read recent commit messages from an enclosing git repo to infer what
  an eval is testing, and non-interleaved runs confound skill changes with time-of-day provider
  drift. **Provenance:** external research, `DietrichGebert/ponytail`'s
  `benchmarks/results/2026-10-07-agentic.md`. **Landed in:** `scripts/grade-evals.sh` ·
  `scripts/test-grade-evals.sh` · `references/evals.md`.
- **Heuristic:** blind candidate eval sandboxes against evaluation-cue keywords (`eval`, `grade`,
  `judge`, `benchmark`, `rubric`) and avoid chain-eliciting prompts that ask the candidate to
  self-report which rules it followed.
  **Why:** tool-using agents inspect their working directory and alter behavior when they detect an
  evaluation harness, and self-reported rule-following is not evidence of artifact behavior.
  **Provenance:** external research, `backnotprop/pstack`'s `skills/poteto-mode/playbooks/eval.md`.
  **Landed in:** `scripts/grade-evals.sh` · `scripts/test-grade-evals.sh` · `references/evals.md`.
- **Heuristic:** before freezing a comparative benchmark or reporting a speedup, confirm the harness
  separates a known-bad case from a good case, name the physical/code limiter ("why not double?")
  from profiler/counter evidence, rule out skipped/cached/errored work, and record `(run_count,
  median, spread, named_limiter)`.
  **Why:** a comparative win can come from an insensitive harness or skipped/cached work unless the
  bounding resource and spread are named alongside the number. **Provenance:** external research,
  `backnotprop/pstack`'s `skills/principle-explain-the-number/SKILL.md` + `playbooks/hillclimb.md`.
  **Landed in:** `references/scoring.md` (Relative-to-incumbent scoring).
- **Heuristic:** measure bounded engines at their configured time, memory, and size caps, not only
  on small fixtures, and treat growth beyond the design's expected complexity as a defect.
  **Why:** a quadratic scan and a per-byte map near 157 MiB passed every small-fixture test.
  **Provenance:** `[learn]` issue #135. **Landed in:** `references/hard-to-test-domains.md` (Build
  the harness first).
- **Heuristic:** walk each holdout journey against real artifacts as soon as they exist (existing
  builds, corpora, or template output at Plan-exit; otherwise right after the first build task) and
  add a task, or fix the scenario, for any expectation they cannot reach.
  **Why:** a scenario expected a marker in an exported function, but the code template printed it
  elsewhere, so no feature task could earn those points. **Provenance:** `[learn]` issue #133.
  **Landed in:** `references/scenarios.md` (Authoring).
- **Heuristic:** let a holdout scenario's own scoring and tier text set the severity of a partial
  score on it; keep a validator's conflicting label as a tracked follow-up.
  **Why:** a validator can call a gap blocking that the scenario explicitly downgrades. The rule
  never overrides a failing deterministic gate or a blocking correctness finding.
  **Provenance:** `[learn]` issue #122. **Landed in:** `references/scoring.md` (Running the judge).
- **Heuristic:** before timing a performance comparison, prove equivalent semantics and measure with
  warmups, repeated pinned runs, and disclosed caveats.
  **Why:** a faster number is meaningless if the candidate changed the result, compiler mode, input
  distribution, or just won one noisy cold run. **Provenance:** `[learn]` issue #108. **Landed
  in:** `references/grilling.md` · `references/ralph-loop.md` (Backpressure in depth) ·
  `references/scoring.md` · `references/evals.md` · `evals/evals.json` ·
  `scripts/test-check-evals.sh`.
- **Heuristic:** before accepting an automated edit to a skill/protocol document, gate it on a
  held-out or baseline comparison — never accept on the generator's own say-so.
  **Why:** a skill document that edits itself without a comparison against a prior-known-good
  revision can drift or regress silently; a simple non-regression check (candidate pass_rate ≥
  baseline pass_rate on the same held-out cases — a distinct, boolean-per-assertion mechanism from
  this file's own 0-100 continuous satisfaction score, `references/scoring.md`) catches that before
  the edit ships, without needing a full training loop. **Provenance:** external research,
  `microsoft/SkillOpt`'s validation-gate design (rollout → reflect → bounded edit → accept only if
  it beats a held-out score). **Landed in:** `references/evals.md`, `scripts/grade-evals.sh`
  (`docs/plans/2026-07-08_SKILLOPT_ADOPTION.md`).
- **Heuristic:** record a threshold-clearing scenario that later drops below threshold as a named
  regression, not just a lower score.
  **Why:** overall satisfaction can stay flat or even rise while one once-working scenario breaks;
  explicit regression tracking catches the slip early and demands diagnosis instead of averaging it
  away. **Provenance:** external research, `foundatron/octopusgarden`'s
  `internal/attractor/regression.go`. **Landed in:** `references/scoring.md`.
- **Heuristic:** ask the judge for structured diagnostic categories alongside the numeric score.
  **Why:** recurring low scores are easier to fix when the failure class (`auth`, `http-status`,
  etc.) is tracked across iterations instead of buried in free-form prose. **Provenance:** external
  research, `foundatron/octopusgarden`'s `internal/llm/prompt.go`. **Landed in:**
  `references/scoring.md`.
- **Heuristic:** when "better X" is the goal but X is unobservable in CI (live SEO/Google rank,
  "beats the incumbent"), pin it to a deterministic proxy and score it head-to-head against a served
  incumbent, not just an absolute threshold. **Why:** an absolute pass is blind to "worse than the
  thing you're replacing"; a live baseline also blocks gaming and surfaces the incumbent's own
  failures as the proof. **Provenance:** wgm dogfood, `[learn]` issues #32, #33.
  **Landed in:** `references/hard-to-test-domains.md` (Web SEO / ranking) ·
  `references/scoring.md` (Relative-to-incumbent scoring).
- **Heuristic:** treat ad/analytics/third-party scripts as a Core Web Vitals constraint gated in the
  same audit as the content, never bolted on. **Why:** monetization/telemetry is the classic way a
  content site destroys the performance it depends on (layout shift, main-thread blocking, LCP
  regressions) — reserved-space wrappers + deferred scripts + a shared CLS/LCP gate turn "the ad
  shows up" into "the ad shows up *and* CWV stays in budget." **Provenance:** wgm dogfood, `[learn]`
  issue #35. **Landed in:** `references/hard-to-test-domains.md` (Web SEO / ranking).

## Swarm & parallelism
- **Heuristic:** order acceptance gates by measured rejections per minute; overlap the slowest hard gate
  in its own process group, cancel the group on any rejection, still require it green, and serialize
  full suites across parallel acceptances.
  **Why:** a late-running cheap review made every rejection first pay for a full suite.
  **Provenance:** `[learn]` issue #178. **Landed in:** `references/ralph-loop.md`.
- **Heuristic:** write audit dispatcher logs outside the guarded tree and rerun the complete audit; never waive or weaken the guard.
  **Why:** a log inside the tree trips the repository-state guard.
  **Provenance:** `[learn]` issue #171. **Landed in:** `references/subagents.md`.
- **Heuristic:** fix stacked lanes one at a time and resolve divergence by the copy matching the lane report.
  **Why:** concurrent amend and edit yields divergent copies and stale snapshots.
  **Provenance:** `[learn]` issue #168. **Landed in:** `references/subagents.md`.
- **Heuristic:** treat a denied delegated validation as blocked evidence, and rerun the exact check in an authorized context before changing product code.
  **Why:** a source-only worker unable to execute a check says nothing about the product.
  **Provenance:** `[learn]` issue #165. **Landed in:** `references/subagents.md`.
- **Heuristic:** require `jj root` to equal the directory, else report uninspectable.
  **Why:** jj resolves the parent repository, so a plain nested directory looks like a clean workspace.
  **Provenance:** `[learn]` issue #156. **Landed in:** `references/subagents.md`.
- **Heuristic:** rebase only when the parent differs; integrate twice and compare tip ids.
  **Why:** a no-op rebase rewrites the commit id that reviews are bound to.
  **Provenance:** `[learn]` issue #155. **Landed in:** `references/subagents.md`.
- **Heuristic:** run `jj status` inside every lane workspace before integrating parallel lanes.
  **Why:** an edit is recorded only when jj runs inside its workspace, so integration reads a stale tree.
  **Provenance:** `[learn]` issue #154. **Landed in:** `references/subagents.md`.
- **Heuristic:** keep a long wave's working directory (logs, prompts, review outputs) on a
  persistent path from the start, never `/tmp`; copy evidence into the repository as produced and
  re-execute rather than reconstruct lost evidence.
  **Why:** a host temp cleaner deleted mid-wave review files, so earlier rounds could be cited only
  from summaries and a judge withheld credit for the lost raw logs.
  **Provenance:** `[learn]` issue #148. **Landed in:** `references/subagents.md`.
- **Heuristic:** when partitioning parallel worktree streams, check symbol- and API-level intent
  (`replace`/`delete`/`rename` vs. `extend`/`call`) in addition to file ownership before coding.
  **Why:** two streams can touch completely disjoint files and still silently break each other at
  integration time if one replaces or deletes an interface another stream extends or calls.
  **Provenance:** external research, `naw103/foremerge`. **Landed in:** `references/subagents.md`
  (Worktree swarm dispatch) · `docs/operator/running-the-loop.md` (Planning a swarm well).
- **Heuristic:** before dispatching lanes, find every file a shared-type change breaks (exhaustive
  matches, struct literals, trait impls) and put it in the file set of the lane that owns the
  change, or sequence the lanes. **Why:** a file set drawn around the feature alone leaves the
  owning lane unable to finish without editing another lane's files. **Provenance:** `[learn]`
  issue #134. **Landed in:** `references/subagents.md` (Worktree swarm dispatch).
- **Heuristic:** let lanes commit only on their own branch; only the orchestrator pushes, opens or
  merges PRs, deletes or recreates refs, and removes worktrees, unless it delegates one named
  action and records that delegation. **Why:** integration actions scattered across lane agents
  change shared state under the agent that owns convergence and cannot be audited in one place.
  **Provenance:** `[learn]` issue #123. **Landed in:** `references/subagents.md` (Worktree swarm
  dispatch).
- **Heuristic:** document each subagent's tool budget as a proposed machine-readable `groups:`
  schema, not prose alone — even before any host actually enforces it.
  **Why:** prompt text says what a role *should* do; structured `read` / `edit` / `command` /
  `mcp` groups make the contract portable to hosts that can actually enforce it and clarify which
  roles are read-only. **Provenance:** external research, `RooCodeInc/Roo-Code`'s
  `packages/types/src/tool.ts`. **Landed in:** `references/subagents.md` (illustrative example
  mappings only, cross-checked against each archetype's real tool list — no `.github/agents/*.agent.md`
  file has a `groups:` frontmatter field yet, and no host enforces one; this entry describes a
  documented proposal, not yet an applied rule).
- **Heuristic:** partition a worktree swarm's file ownership, not just its features; route shared
  additions into each stream's own module and treat any unavoidable shared declaration file as a
  known, append-only merge point. **Why:** worktree isolation only prevents *live* contention — two
  peer streams touching the same shared module still surfaces as a merge conflict at the most
  expensive moment, integration time. **Provenance:** wgm dogfood, `[learn]` issue #29 (Rust FFI
  crate, two streams sharing one declaration file). **Landed in:**
  `docs/operator/running-the-loop.md` (Swarm — Planning a swarm well).
- **Heuristic:** bless a feasibility-spike as a first-class parallel swarm stream whose deliverable
  is a go/no-go verdict, and treat a well-supported NO-GO as a PASS, not a stall. **Why:** a spike
  that reshapes the backlog (drops a now-duplicate task, promotes a patchable sub-win, records a
  settled question) is one of the highest-value outcomes a run can produce — misreading it as a
  failure would suppress exactly the signal that saves the most wasted work. **Provenance:** wgm
  dogfood, `[learn]` issue #30. **Landed in:** `docs/operator/running-the-loop.md` (Swarm — Planning
  a swarm well) · `references/stall-recovery.md` (Detecting a stall).
- **Heuristic:** verify every swarm lane's artifact after it exits; `status=ok, commits=0` is a hard
  failure, not a successful lane.
  **Why:** a constrained or misconfigured agent can reason for minutes, exit zero, and produce no
  commit; duration and status are not evidence of work. **Provenance:** `[learn]` issue #92. **Landed
  in:** `scripts/swarm.sh`, `scripts/test-swarm.sh`, and `docs/reference/cli-swarm.md`.

## Local sandboxing (devcontainers)
- **Heuristic:** when sandboxing the loop itself in a local devcontainer, reference ONE shared,
  prebuilt image (`"image"`, never a per-project `"build"`), bind-mount the project instead of
  copying it in, make the build idempotent (skip an unnecessary rebuild), and label every created
  resource so cleanup can be scoped to exactly what the tool created.
  **Why:** a per-project `"build"` devcontainer.json costs a new multi-GB image per project — the
  literal disk-bloat failure mode a "manageable" local sandbox exists to avoid; an unlabeled prune
  either does nothing useful or risks touching a container/image it didn't create. **Provenance:**
  external research, `containers.dev`'s prebuilt-image reuse
  guidance + standard Docker/Podman disk-hygiene practice (`system df`, scoped `prune`).
  **Landed in:** `scripts/devcontainer.sh` · `references/devcontainers.md` ·
  `docs/operator/devcontainers.md`.
- **Heuristic:** when a sandboxed container bind-mounts a host directory, run it as the calling
  host user's UID:GID, and add Podman's `--userns=keep-id` specifically for Podman (Docker needs no
  such flag). **Why:** the image's own baked UID (even a numerically identical `1000`) is not the
  same UID as the host caller once rootless Podman's default user namespace remaps it — a
  bind-mounted directory that isn't world-readable (a `mktemp -d`-style `0700` dir is the common
  case) is silently unreadable/unwritable inside the sandbox even though the mount itself
  "succeeds," and this is easy to miss if the smoke test happens to use a world-readable directory.
  **Provenance:** wgm dogfood — discovered live while building and testing this session's
  `--devcontainer` sandbox (`scripts/test-devcontainer.sh`'s real, non-dry-run cases caught it: a
  bind-mounted file was readable in an ad hoc `/tmp` test dir but not through the harness's
  `mktemp -d` temp dir, isolating the permission mismatch). **Landed in:** `scripts/devcontainer.sh`
  (`cmd_run`'s `--user`/`--userns=keep-id`) · `references/devcontainers.md`.
- **Heuristic:** a deterministic gate is not proven by writing it — prove it goes **RED** on the
  class it claims to catch, or it is indistinguishable from no gate. **Why:** the mojibake sweep
  added for `[learn]` #67 shipped matching nothing at all: PCRE reads `\xNN` as a *character* in a
  UTF-8 locale and as a *byte* only under `LC_ALL=C`, so it reported GREEN forever over corrupt
  input. A one-line probe caught it before merge. The same class covers allow-lists that never
  reject and doc checks that never fire. **Provenance:** wgm dogfood — found while implementing
  `[learn]` issues #67 and #86 in the same pass. **Landed in:** `scripts/test-check-docs.sh` ·
  `scripts/test-check-evals.sh` · `scripts/check-docs.sh` (check 9's `LC_ALL=C` pin).
- **Heuristic:** allow-list a JSON schema by reading its **key set structurally** (`jq keys`), never
  by scanning for identifier-shaped names. **Why:** an identifier regex silently skips exactly the
  keys drift produces — `expected_output2`, `x-note` — so a renamed or typo'd field passes the gate
  it was written to stop. Required-field checks alone are also insufficient: they prove what is
  present, never that nothing unexpected is. **Provenance:** `[learn]` issue #86.
  **Landed in:** `scripts/check-evals.sh` · `scripts/test-check-evals.sh`.
- **Heuristic:** the hive courier must **fail closed** — forward exactly one lesson, then re-scan
  the scrubbed candidate and refuse publication when any host identifier or a size ceiling breach
  survives. **Why:** consent authorizes a sanitized *report*, never the source ledger; anonymizing
  and filing the whole memories file leaks host facts even when every individual scrub rule fires
  correctly, and `consent: true` must not be a bypass. **Provenance:** `[learn]` issue #79.
  **Landed in:** `scripts/harvest-hive.sh` (`select_one_lesson`, `residual_scan`, `--max-bytes`) ·
  `scripts/test-harvest-hive.sh` · `references/self-improvement.md`.
- **Heuristic:** keep three build clocks distinct — **wall**, **allocated lane time** (capacity
  upper bound), and **active agent time** (measured lower bound, summed per *turn*) — and never call
  parked-lane lifetime "agent-hours." **Why:** a lane alive between turns still burns lifetime, so
  summing lifetimes and dividing by wall time reports a flattering number that is not work done;
  static per-lane utilization also understates elastically-expanded swarms badly. Report missing
  telemetry as counts and a stated lower bound rather than estimating it, and label every ratio an
  operational heuristic — not billing data, not a causal speedup claim. **Provenance:** `[learn]`
  issues #70, #72, #74, #84, #85. **Landed in:** `references/telemetry.md` · `scripts/swarm.sh`
  (the `== swarm telemetry ==` block) · `scripts/loop.sh` (per-turn ledger) · `SKILL.md` Phase 4.
- **Heuristic:** report the retry / loop-tax ratio (failed or no-progress turns ÷ total turns)
  alongside wall and active agent time so fix-and-retry churn is visible separately from first-pass
  progress.
  **Why:** an unattended run can finish green after burning most of its budget on retry loops;
  surfacing the loop-tax ratio exposes thrashing that total duration alone hides. **Provenance:**
  external research, `Keesan12/martin-loop`'s loop-tax audit. **Landed in:**
  `references/telemetry.md` (Ratios are heuristics, not claims).
- **Heuristic:** re-pin a swarm lane's absolute worktree and branch in **every** state-mutating
  instruction, and guard before mutating. **Why:** retained context is not a guarantee — in a
  32-lane run four lanes executed git from the parent checkout on a later turn and one advanced
  local `main`. Recovery must preserve reachability first, never discard commits.
  **Provenance:** `[learn]` issue #73. **Landed in:** `scripts/swarm.sh` (lane pin + guard) ·
  `scripts/test-swarm.sh` · `references/subagents.md`.
- **Heuristic:** treat a lane's `done` as an **unverified assertion** and check the named file,
  symbol, and command before integrating. **Why:** in one Full-track run four of five tasks marked
  done carried a false claim — a test file that existed nowhere, a layout claim contradicted by the
  source it named. Every claim read plausibly; only a symbol-level grep exposed them.
  **Provenance:** `[learn]` issue #75. **Landed in:** `SKILL.md` (Loop step 4) ·
  `references/subagents.md` · `.github/agents/wgm-spec-reviewer.agent.md`.
- **Heuristic:** commit-message governance needs its own gate, and **merge commits are governed
  commits**. **Why:** product gates cannot see trailers, so a run reaches a green exact-tree gate
  while a generated merge commit carries none of the mandated trailers every head commit has.
  Preserve published history: record the offending SHA and a forward-only correction/attestation;
  block handoff pending an explicit maintainer decision, never an automatic waiver. A sibling merge
  does not erase the original violation, and the checker stays RED for any range containing it.
  **Provenance:** `[learn]` issue #82.
  **Landed in:** `scripts/check-trailers.sh` · `scripts/test-check-trailers.sh` · `SKILL.md` Phase 4.
- **Heuristic:** check same-iteration whether a diff's **new public surface** was documented, rather
  than leaving it to the batched Ship/Handoff audit. **Why:** the Record step commits on a green
  validation command, so doc drift accumulates across several merged PRs before an audit finds it,
  and the fix cost scales with how many piled up. Keep it advisory so it does not fire on ordinary
  diffs — a gate that fires on everything gets ignored. **Provenance:** `[learn]` issue #78.
  **Landed in:** `scripts/check-doc-sync.sh` · `scripts/test-check-doc-sync.sh` · `SKILL.md` (Record).
- **Heuristic:** an eval/grading harness that invokes a **tool-enabled** agent must run it in a
  sandbox directory outside the repo under test — capturing stdout is not isolation. **Why:** the
  working directory, not the output stream, decides what an agent can touch. `grade-evals.sh`
  carried a comment claiming it "CAPTURES the response instead of letting it run for effect" while
  `cd`-ing to the repo root, so a greenfield-build grading prompt was carried out for real: a whole
  project created, a CI job matrix added, a consent file written, and nine commits landed on `main`.
  Grading prompts describe builds, and a capable agent will build them. **Provenance:** wgm dogfood
  — hit live while measuring whether a session had improved `SKILL.md`. **Landed in:**
  `scripts/grade-evals.sh` (`run_agent`'s sandbox) · `scripts/test-grade-evals.sh` (canary probe).
- **Heuristic:** a probe that is supposed to make a gate fail must be **verified to have applied**
  before its result is believed. **Why:** three probes in one session were silently inert — a `sed`
  whose `||` broke the `s|…|…|` delimiter and edited nothing, and a canary test naming an eval id
  absent from the harness fixture, so the run aborted on "unknown eval id" and the assertion passed
  without ever exercising the code. Each looked like proof the gate worked. Assert the edit changed
  the file, or the probe tests nothing but your own optimism. **Provenance:** wgm dogfood.
  **Landed in:** `scripts/test-grade-evals.sh` · this ledger.
