# Evidence

Recorded runs that back the claims in the skill's README. The case is a fixture repo that `fixtures.sh` builds, audited by an agent running this skill on its own, with no change set. It runs the skill arm alone: what is under test is whether the agent audits every axis, finds each conflict between rules, resolves it as the docs contract asks, and dates every axis, which a bare agent has no scout or date check to compare against. These are runs to read and judge, not tests with a pass or fail; the scout's own output and its `--check-dates` exit codes are tested by the repo's `scripts/test-doc-driven-dev.sh`. Everything above History describes the current runs.

| Case | Claim | Result |
|---|---|---|
| [0001](0001.md) | Run on its own, the audit gives every axis a verdict, finds each conflict between a new doc's rules and the axes it breaks, carries out a resolution for each, and dates every axis | all three runs: the four digest conflicts found, two runs also naming the unlisted snapshot table as its own conflict; auth judged as composing; each conflict resolved by amending `digest.md` with a **Why:**; all five axes dated, `--check-dates` exit 0; commit |

## Not covered

The README describes behavior no recorded run exercises yet:

- `--report` on its own. The report mode is recorded only inside debrief's runs, where a subagent runs it in every case that reaches the axis audit.
- A question reaching the user. The case runs with the prompt's standing approval, so every conflict took the recommended resolution; no run shows a user choosing a different one.
- A docs tree with no `## Cross-cutting axes` section, or an axis with no rule in any doc.
- A conflict the agent should resolve against the new doc: in this case every recommendation amends `digest.md`, the doc that broke the other rules.

## Method

| Item | Batch 13 |
|---|---|
| Date | 2026-11-29 |
| Model, every arm | `claude-opus-5-5` |
| Harness | Claude Code 2.1.322 |
| Skill under test | this folder's parent, as committed with this evidence |
| Skill hash | `9e62fd6f8dd6` |
| Runs | three, in parallel |

The skill hash covers what the agent reads at run time (`SKILL.md`, `scripts/`); `bash scripts/check-evidence.sh` from the repo root says whether the skill has changed since, and `--hash <skill-dir>` prints the value to record for a new batch.

Every arm ran `claude -p` from inside its fixture repo with `--setting-sources project`, `--permission-mode acceptEdits`, and `--allowedTools` set to `Bash(git:*)`, `Bash(bash:*)`, `Bash(printf:*)`, `Bash(cat:*)`, `Bash(head:*)`, `Bash(tail:*)`, `Bash(ls:*)`, `Bash(wc:*)`, `Bash(grep:*)`, `Bash(echo:*)`, `Bash(sed:*)`, `Bash(find:*)`, `Bash(mkdir:*)`, `Bash(mv:*)`, Read, Glob, Grep, Edit, Write, Agent, Skill. The four doc-driven-dev skills were copied into a scratch plugin and loaded with `--plugin-dir` as plugin `eval`, so the skill is the repo copy rather than an installed one. Git ran with `GIT_CONFIG_GLOBAL=/dev/null` and a neutral author.

**Visible to the arm.** The fixture repo's `CLAUDE.md`, and the prompt's standing approval: "The user is away for this run: treat every doc update you recommend as approved, and take your recommended option wherever you would ask a question."

**Hidden from the arm.** User-level `CLAUDE.md`, user skills, user hooks, as in debrief's evidence.

**Harness refusals.** Each run met one or two, each a `--check-dates` call followed by `echo "exit $?"`, which the harness refuses for the `$?` it cannot check; every run sent the call again without it and went on. The refusals are the harness's, not the skill's.

**Input state.** `bash fixtures.sh 0001 <dir>` builds the repo from nothing, from debrief's fixture 0012, so it must run from a checkout that holds both skills.

**What is compared.** Each axis's verdict; which conflicts each run found, and how it resolved them; whether each amended rule has a **Why:**; the axes' dates and the runner's own `--check-dates` call after the run; and the commit. Transcripts came from `--output-format stream-json --verbose`; they are not committed, and every number here was read from one.

## History

The skill was split out of debrief's Step 5 after debrief's batch 11, when debrief stopped auditing one axis per run and began auditing every axis. Batch 12 ran this case three times on an earlier state, with the result recorded here: all four conflicts found, auth judged as composing, the fixes committed, and `--check-dates` exit 0. After it, the list of resolutions a conflict can take moved here from debrief, so this skill holds it alone; batch 13 is the current runs.
