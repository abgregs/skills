---
name: debrief
description: Reviews a change set against the project docs before it is merged, proposes doc updates for new patterns or changed conventions, checks doc health, and commits the fixes. Use when the user asks to open or update a pull request, merge a branch, or push to the default branch, and run it before that step; also when the user asks to debrief or to check the docs against recent changes.
---

You are reviewing a change set against the project docs, usually before it leaves its branch through a pull request, a merge, or a push to the default branch. Make the docs match the code.

**Context:** $ARGUMENTS

<!-- # --- docs contract (identical block in brief, debrief, and setup-docs SKILL.md; scripts/check-shared-blocks.sh fails on drift) --- -->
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

## The detector

`bash <skill-base-dir>/scripts/doc-sweep.sh`, run from inside the project repo (the skill's base directory is announced when this skill loads). Enumeration is the script's job and judgment is yours: never re-derive by hand what it reports. It keeps its state in the repo's git directory, so nothing lands in the working tree, and every worktree shares the last debrief's mark. Write the script's full path in every call: the harness cannot check a command that runs a path held in a shell variable (`S=<path>; bash $S`), so it asks the user or refuses.

| Call | When | Exit |
|---|---|---|
| `--scope [--base <rev>]` | Step 1: picks the base this debrief compares against, prints it with the commits, change stat, and untracked files since | 0; 1 when not in a git repo or `<rev>` is not a commit; 3 nothing changed since the base; 4 no reliable base |
| no flag | Step 5 and Step 6: the sweep. A digest with the findings first, each under an ID, and the full report at the path it prints | 0; 1 when there is no `docs/`, `CLAUDE.md`, or `AGENTS.md` (set `DOC_SWEEP_DIR` when the docs live elsewhere) |
| `--verdicts -` | Step 5 and Step 6: adds the verdict lines it reads on stdin to this debrief's, then checks every finding of this debrief has one, including those a later sweep no longer shows | 0 all judged; 2 a finding has no verdict or no reason, an axis verdict names no rule, or a Why verdict names no source, each named; 3 no sweep has run in this worktree |
| `--mark` | the end: records HEAD as the next debrief's base | 0; 2 refused while a finding of this debrief has no verdict, or an axis is not dated today, each named |

Read every digest whole, never through `head`, `sed`, or `grep`. When it says it was cut, it names the sections it left out: read those in the full report it names. Every verdict result ends with its exit code in parentheses, so there is no need to echo `$?`.

## Workflow

### Step 1: Understand what changed

1. Run `doc-sweep.sh --scope`. When the task names its own range (a PR, a branch, a commit such as `47ee8a7..HEAD`), pass where it starts: `--scope --base origin/main`. Without `--base` the script takes the last debrief's mark when it is an ancestor of HEAD, else the merge-base with the default branch, else HEAD when only uncommitted changes exist; it prints the base it used and why, and the sweep in Step 5 reuses it. Committed, staged, unstaged, and untracked changes all count.
   - Exit 3, nothing changed since the base: tell the user there is nothing to debrief, and stop.
   - Exit 4, no reliable base: ask the user which range to review, offering the recent commits it prints, then run `--scope --base <rev>`. With no user to ask, stop and say so. A standing approval to take your recommended options does not cover this: which commits are the task is the user's to say, not a recommendation.
2. Read the change with the `git diff <base>` command it prints, and `Read` each untracked file it lists, since `git diff` leaves those out. Summarize the change briefly: what was added, modified, or removed.

### Step 2: Review changes against docs

Review even a small change: one renamed term can leave a doc wrong.

1. Navigate with `docs/_index.md` and the category indexes; with no index, list `docs/**/*.md`.
2. Read the docs that relate to the changed code, and `CLAUDE.md` for any rule the change touches.
3. **Read from disk, in full — never from memory.** Every doc you assess must be freshly `Read` end to end during this debrief. This applies most of all to docs you yourself wrote or edited earlier in the session: those are the ones most likely to be "reviewed" from conversation memory, which is no review at all, since memory predates the newest decisions.

For each relevant doc, assess:
- **Still accurate?** Does the doc still correctly describe how things work after these changes?
- **Still complete?** Are there new patterns, conventions, or rule changes the changes introduced that aren't documented, including the **Why:** a replacement needs (see Step 3)?
- **Still relevant?** Did the changes make any documented convention obsolete?

### Step 3: Propose doc updates

Classify each proposed update as one of:

- **New rule** — adds a convention, architecture, or requirement that didn't exist before
- **Replacement** — overwrites or contradicts an existing rule (the previous way is no longer how we do it)
- **Clarification** — refines or expands an existing rule without changing its substance
- **Removal** — drops a rule that's no longer applicable

The classification and the contract's **Why:** triggers decide the line:

- **Replacement**: a **Why:** is required. An agent meeting old code, a partial migration, or a familiar pattern drifts back to the previous approach unless the doc says why it changed. The Why states that reason in the line itself: what the old rule cost, from a source a reader can check. When a doc already gives the reason, such as the author's **Why:** on the rule this one follows, carry it over word for word, as `/brief` does. A link to the doc that holds the reason is not a reason, and neither is a restatement of what changed: runs that had read `auth.md`, whose **Why:** reads "a leaked session token stayed valid for a month", wrote "replaces the session token in `X-Session`; see [auth](../architecture/auth.md) for the token model" and "retired when auth moved to short-lived bearer access tokens". With no source, write what the rule replaces followed by `reason not recorded`.
- **New rule**: a **Why:** is required when the rule departs from a common default, and belongs whenever a contributor reading the rule cold would ask "why?".
- **Clarification** and **Removal**: a **Why:** only when a specific incident or constraint drove the change.

Then present the proposed changes, grouped by type:

```
**Updates needed:**

Update `docs/<category>/<file>.md`:
- <Replace | Add | Clarify | Remove> "<old wording>" with "<new wording>"
  **Why:** <one line: the reason itself, from its source — required for replacements>

Update `docs/<category>/_index.md`:
- <summary line to change>
```

A filled-in proposal for a convention replacement, with its **Why:** line, is in `<skill-base-dir>/examples/doc-update-proposal.md`.

If no updates are needed, say so explicitly and explain why the existing docs already cover the changes.

Use AskUserQuestion to confirm the proposed changes before making them; a deletion of doc content needs its own approval there. Where AskUserQuestion is not available, ask in your reply and end the turn there, for this question and every later one: make no edit, commit, or mark until the user answers, since a mark ends the debrief with the question unanswered.

### Step 4: Execute doc updates

For each approved change:

1. Edit the existing doc that fits; create a new file only when the topic fits nowhere.
2. Update its `_index.md` entry, and link related docs in other categories.
3. If the edit pushes the file past the contract's limit, split it into focused docs and index them.

### Step 5: Doc health check — detector + judge

1. **Run the sweep**: `doc-sweep.sh`. It diffs the docs from this debrief's base and reports, each finding under an ID:
   - **T** retired terms: phrases, acronyms such as `JWT`, and words on removed doc lines, and the names and literals the code diff dropped, marked `from the code diff`, that no added line uses; with every place the docs, `CLAUDE.md`, and `AGENTS.md` still use them. A change to code alone is found through those names. Phrases and acronyms come first, then names from the code, then the words removed most often; the digest names any the cap of 40 dropped, so grep those yourself when they matter. Text from a **Why:** to the end of its line is history: it neither keeps a term alive nor counts as a use.
   - **R** referrers: unchanged docs, `CLAUDE.md`, and `AGENTS.md` that link a changed doc or repeat one of its headings, or still name a doc the change renamed or deleted.
   - **F** freshness: an `Updated YYYY-MM-DD` stamp older than its file's last commit.
   - **S** structure in the docs this change touched: dead links, orphans, a folder with docs and no `_index.md`, an index entry with no summary, a file over the contract's limit.
   - **N** new claims: each rule line the change added to the docs, this debrief's own edits included, with its file and line. A **Why:**'s text, headings, index entries, and lines of two words or fewer are left out; past 40, the rest are listed without an ID, to check all the same.
   - **W** Why lines: each **Why:** the change added, this debrief's own included, with its file and line. Its verdict names where the reason comes from: the `file:line`, the commit, or the user's words that give it, or `reason not recorded`; `FIX` a Why that gives no reason (see Step 3). `--verdicts` refuses a Why verdict that names no source.
   - **A** axes: one for every cross-cutting axis, with its `last audited:` date and today's; each is judged by the axis audit below.

   Structure faults in docs the change did not touch are listed as standing, with no ID and no verdict; they are where the incremental structural improvements below come from.
2. **Judge every finding — the judge half.** Give each ID one line, `<ID> FIX <what you changed>` or `<ID> JUSTIFY <reason>`, and send them on stdin; there is no file to write:

   ```
   bash <skill-base-dir>/scripts/doc-sweep.sh --verdicts - <<'EOF'
   T-3aa8 FIX reworded api-endpoints.md to the bearer token
   R-ba65 JUSTIFY the index summary still describes auth.md
   EOF
   ```

   A reason to keep a hit: a frozen artifact, or the same word in a different sense (a rule that bans "resets" legitimately contains the word).

   For an **N** finding, check every claim the line makes, each against the code and against what it names. A line can hold several, and a part carried over from the old doc is a claim of the line you wrote. `JUSTIFY` with the `file:line` that bears out each claim, or with why no code can, such as a policy or planned work; "unchanged from the prior doc" and "nothing contradicts it" bear nothing out. `FIX` with what was wrong, when the code says otherwise or the claim names something that does not exist, and cut, or mark unverified, any part no line bears out. A run kept "Each entry row holds `id`, `account`, `posted_on`, and `amount_minor` … built by `entry()` in `src/ledger.js`" on "src/ledger.js:4 entry() builds amount_minor via toCents; id/posted_on columns unchanged from the prior doc", and `entry()` sets only `account` and `amount_minor`.

   Make the fixes, with the user's confirmation for any that change a rule's substance. The **A** findings wait for the axis audit below, so `--verdicts` names them as unjudged until it is done.
3. **Cover the detector's blind spots yourself:**
   (a) **session-decision terms**: vocabulary retired by THIS session's decisions that isn't on disk yet (a diff cannot see chat); grep the corpus for each;
   (b) **semantic staleness and absences**: read the two or three most-edited docs end to end, hunting for dead-model semantics written in fresh words and for missing entries (an incomplete list has no string to grep for);
   (c) **inconsistencies and cross-references**: do any docs contradict each other, and do related docs in different categories link each other?

**Cross-cutting axis audit (every axis, every debrief):**

4. The sweep raises an **A** finding for every axis in `docs/_index.md`. If the section is missing, derive candidate axes from the corpus (recurring nouns and shared resources across `_index.md` summaries), confirm them with the user, create the section in the contract's format, and sweep again.
5. Audit the axes as a task of its own, after this debrief's doc edits, so it reads the docs as they now stand: dispatch a subagent to run the `audit-axes` skill with `--report` in this repo and return its report as its answer. The report gives, for every axis, the rules compared by `file:line`, and each conflict, rules that each hold but cannot both hold together, with its resolutions and a recommendation. With no subagent tool, run `audit-axes --report` yourself. When `audit-axes` is not installed, tell the user: installing it, or accepting the axes unaudited with `--mark --accept-unjudged`, is their call.
6. Put each conflict to the user via AskUserQuestion with the resolutions the report gives, its recommended one first with its reasoning. Never pick a winner silently: which rule bends is a business tradeoff, not a doc fix. Classify the chosen resolution per Step 3 (amendments are Replacements and require a **Why:** recording what lost and why).
7. Give each **A** finding its verdict once its axis is settled: `JUSTIFY` naming the rules compared, by `file:line`, when they compose; `FIX` naming the resolution carried out, or the open item it became. `--verdicts` refuses an axis verdict that names no rule by `file:line`, unless it starts `no rule`.
8. Set every axis's `last audited:` to the date the sweep prints as today; `--mark` refuses while an axis shows another. If the task revealed a new cross-cutting concern, propose adding it to the list.

**Why:** debrief's traversal is diff-scoped, so rules in docs never read together can conflict undetected. Debrief audited one axis per run, chosen by the agent, and nothing checked the choice: in recorded runs an axis the change broke stayed `never` audited. Every axis is now audited on every debrief, in a subagent so its reading stays out of the debrief's own context, and the mark waits for each axis's verdict and date.

**Incremental structural improvements (max 1-2 per debrief):** propose one or two small fixes alongside the content updates, taken from the sweep's standing faults or from structure that doesn't match the contract, such as a missing index, a dead link, or a doc in the wrong category. Do not attempt a full restructure; if the structure needs significant work (missing categories, docs scattered outside `docs/`), recommend `/setup-docs` for a dedicated pass.

### Step 6: Adversarial second pass, then summary

Before writing the summary, assume the user's next message will be: "double-check for stale items and cross-cutting concerns, just to be extra sure." Run that follow-up NOW, inside this debrief: re-run the sweep (the fixes just made may themselves have referrers), re-grep your session-decision terms, and take fresh full reads of the most-edited docs, deliberately trying to prove the first pass missed something. Fold anything found into this debrief's fixes. The quality bar for this skill is that a real "be extra sure" follow-up finds no stale or wrong statement in the docs; an open item it adds, such as work the code has not done yet, is not a miss.

Then judge the **N** findings again, every one, as the follow-up would: read the `file:line` each verdict cites, and check the line's every claim against it, as Step 5 says. A first-pass `JUSTIFY` is the verdict a follow-up overturns: in recorded runs the second pass kept "unchanged from the prior doc" because the line had not changed, and the user's next message caught it. Send a fresh line for each **N** finding, since the latest line for an ID wins, and a line for each ID the re-sweep added, with `doc-sweep.sh --verdicts -`:
- **exit 0**: every finding is judged; write the summary.
- **exit 2**: it names each finding with no verdict or no reason. Send those lines, then rerun. If it stops a second time on a finding you cannot judge, ask the user about that finding.
- **exit 3**: no sweep ran in this worktree; run the sweep, then the check.

Present a final summary:
- Docs updated (with brief description of each change)
- Docs created (with brief description)
- Health check results: each finding's ID and verdict, the `--verdicts` result, and the blind-spot checks with the grep or read behind each. "Checked, no issues" with no named check is not a result; it is the exact failure this skill exists to prevent.
- Second-pass findings: what the re-sweep caught, or "nothing; first pass held"
- Axes audited: every axis, with its verdict, and each conflict with the resolution chosen
- Any open items that need attention later

When the debrief is complete, commit the doc fixes, staging only the doc paths this debrief edited, never `git add -A` or `.`, so other work in the tree stays out; then run `doc-sweep.sh --mark` so the next debrief's diff starts from here. When the code the fixes describe is itself uncommitted, leave the fixes beside it for the user to commit together, and mark anyway: the mark records HEAD, so the uncommitted changes come back in the next debrief. Say so in the summary. It refuses with exit 2 while a finding of this debrief has no verdict: send the missing lines with `--verdicts -` and mark again. `--mark --accept-unjudged` sets the mark with findings unjudged; that is the user's call, so use it only when the user says to.
