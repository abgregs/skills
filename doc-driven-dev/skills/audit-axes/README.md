# audit-axes

Audits every cross-cutting axis in a project's docs for rules that each hold on their own but conflict once read together, such as a 10-minute cache against a promise to delete every copy of a user's data within 5 minutes. It needs no change set: it reads the docs as they stand.

## Invocation

```
/audit-axes            # audit every axis, put each conflict to you, carry out your answers
/audit-axes --report   # audit every axis and return the report only: no question, no edit
```

`/debrief` runs `--report` in a subagent as its axis audit, then puts each conflict to you itself. Run it on its own to audit the docs between changes, or after a large merge.

## What it produces

- For every axis in `docs/_index.md`: the rules on it, by `file:line`, and a verdict, composes or its conflicts
- For each conflict: the two rules, why they cannot both hold, and the resolutions that apply (amend one rule, amend the other, a carve-out named in both docs, or an open item), the recommended one first
- Run on its own: your answer to each conflict carried out, an amendment as a Replacement with its **Why:**, every axis dated today, and the doc edits committed

## Stances

- **Every axis, every run.** No axis is skipped for looking unrelated: a conflict sits where nobody looked. The scout lists every axis, and the run is done only when each has a verdict.
- **Which rule bends is yours.** The audit recommends a resolution and never picks one silently: a conflict between rules is a business tradeoff, not a doc fix.
- **Rules against rules.** The audit compares the docs with each other. Whether the code keeps a rule is `/debrief`'s check, on the lines a change adds.

## Files

- `SKILL.md` — the workflow, opening with the docs contract it shares with `brief`, `debrief`, and `setup-docs`
- `scripts/axes-scout.sh` — the detector: every axis with its date, where each axis's terms appear by file and line, stems included, and every doc with its size; `--check-dates` exits 2 while an axis is not dated today
- `evidence/` — recorded runs

The repo's `scripts/test-doc-driven-dev.sh` tests the scout.

## Install

```bash
npx skills@latest add abgregs/skills@audit-axes
```
