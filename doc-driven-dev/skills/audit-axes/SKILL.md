---
name: audit-axes
description: Audit every cross-cutting axis in the project docs for rules that each hold alone but conflict together, with no change set needed. Use when the user asks to audit the cross-cutting axes or check the docs for conflicting rules, and when /debrief dispatches its axis audit with --report.
argument-hint: "Optional: --report (return the report only: no question, no edit)"
---

You are auditing a project's cross-cutting axes: the concerns, listed in `docs/_index.md`, whose rules span several docs. Rules can each be accurate and still conflict once read together: "cache API responses for 1 hour" and "account deletion propagates within 15 minutes" conflict without either being wrong. Find every such conflict on every axis.

**Mode:** $ARGUMENTS. With `--report`, `/debrief` called you for its axis audit: run Steps 1 to 3 and return the report as your final answer. Ask nothing and edit nothing; the debrief puts each conflict to the user and carries out the answers. Otherwise run every step.

<!-- # --- docs contract (identical block in brief, debrief, setup-docs, and audit-axes SKILL.md; scripts/check-shared-blocks.sh fails on drift) --- -->
<!-- needs from the caller: nothing -->
## Docs contract

The structure these skills read and write:

```
docs/
├── _index.md              # root TOC: one line per category, then ## Cross-cutting axes
├── conventions/           # how to write code in this project
├── architecture/          # how the system is structured and why
├── requirements/          # feature specs, constraints, acceptance criteria
└── planning/              # active and future work
```

- **Indexes.** Every folder that holds docs has an `_index.md`, with one entry per doc: its link and a summary of a few words, so an agent can triage without opening the file.
- **Files.** Kebab-case and single-topic, at most 150 lines; a doc that grows past the limit splits by subtopic. The bundled scripts check the limit.
- **Cross-references.** A doc links the docs it depends on in other categories: a convention its architecture, a requirement the conventions that govern it.
- **Why: lines.** A rule carries a one-line **Why:** when it replaces an earlier rule or departs from a common default, both required, and when a reader meeting it cold would ask why. The Why is what stops a later agent drifting back to the old rule or the default. Its reason comes from a source a reader can check: the diff, a commit message, a code comment, a doc, or the user in this session. Never supply a cause none of them states: when the reason is unknown, ask the user, and with no answer, write what the rule replaces followed by `reason not recorded`.
- **Cross-cutting axes.** `docs/_index.md` ends with `## Cross-cutting axes`: one line per concern whose rules span several docs, written `- <axis>: <what it covers> · last audited: <YYYY-MM-DD or never>`.
<!-- # --- end docs contract --- -->

## Workflow

### 1. Scout — run the detector

Run `bash <skill-base-dir>/scripts/axes-scout.sh` from inside the project repo (the skill's base directory is announced when this skill loads). Write the script's full path in the call: the harness cannot check a command that runs a path held in a shell variable. The digest gives today's date, every axis with its description and last audit date, where each axis's terms appear across `docs/`, `CLAUDE.md`, and `AGENTS.md`, by file and line, and every doc with its size. Read it whole, never through `head`, `sed`, or `grep`; when it says it was cut, read the rest in the full report it names.

With no axes section: under `--report`, report that there are no axes and stop. Otherwise derive candidate axes from the corpus, the recurring nouns and shared resources across the `_index.md` summaries, confirm them with the user, write the section in the contract's format with `never` as each date, and run the scout again.

### 2. Audit every axis

Take the axes in the scout's order, one at a time, and finish each before starting the next:

1. **Find its rules.** The term hits are recall, not relevance: keep or drop each file by the axis's description, read every file that bears on the axis in full, and follow its links to docs no term reached. A rule can sit in any category, and in `CLAUDE.md` or `AGENTS.md`.
2. **List them** by `file:line`.
3. **Compare them.** For each pair, ask whether both can hold at once in every case the axis covers: a duration against a deadline, a copy against a promise to delete every copy, a format one doc stores against the format another expects. A tension both docs already settle, by a carve-out each names, is not a conflict.
4. **Write up each conflict:** both rules by `file:line`, and in one sentence why they cannot both hold. Give the resolutions that apply: amend rule A to respect rule B, amend rule B, keep both with a precedence carve-out cross-referenced from both docs, or defer as an open item when the tension needs a code or product decision. Recommend one, first, with its reason.

This step is done when every axis the scout lists has its rules listed and a verdict: it composes, or its conflicts. An axis with no rule says so.

### 3. Report

One block per axis, in the scout's order, each conflict under its axis:

```
AXIS data lifecycle
  rules: docs/architecture/data-lifecycle.md:3, docs/conventions/caching.md:3
  verdict: 1 conflict
  conflict: docs/conventions/caching.md:3 keeps each user's lists for 10 minutes; docs/architecture/data-lifecycle.md:3 removes every copy within 5 minutes, caches included
    recommended: amend caching.md so account deletion evicts the user's entries, keeping the latency win and the policy's promise
    also: shorten the cache below 5 minutes; a carve-out for caches; defer the eviction code as an open item
```

An axis that composes ends at `verdict: composes`; one with no rule at `verdict: no rule`. Under `--report`, return the report and stop here.

### 4. Decide and carry out

Put each conflict to the user with AskUserQuestion: its resolutions, the recommended one first with its reasoning. Never pick a winner silently: which rule bends is a business tradeoff, not a doc fix. Where AskUserQuestion is not available, ask in your reply and end the turn there, making no edit until the user answers.

Carry out each answer. An amendment is a Replacement, and carries a **Why:** recording what lost and why. A carve-out is written in both docs, each linking the other. A deferral is an open item in `docs/planning/`, linked from both rules. Then set every axis's `last audited:` to the scout's today date, and run `bash <skill-base-dir>/scripts/axes-scout.sh --check-dates`: exit 2 names each axis still to date. Commit the doc edits, staging only the doc paths you edited.

Summarize: each axis with its verdict, each conflict with the resolution chosen, the open items, and the commit.
