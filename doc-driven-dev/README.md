# doc-driven-dev

AI coding skills for documentation-driven development. Keep your project docs aligned with your codebase through structured pre-task briefings, post-task debriefs, and documentation bootstrapping.

## Skills

| Skill | Description |
|-------|-------------|
| `/brief` | Pre-task briefing — discovers relevant project docs, extracts applicable rules, and proposes an aligned implementation plan before any code is written |
| `/debrief` | Post-task debrief — reviews code changes against project docs, proposes updates for new patterns or convention changes, and runs a doc health check |
| `/setup-docs` | Bootstraps or audits the `docs/` folder structure — explores the codebase, interviews you about conventions, and builds documentation incrementally |
| `/audit-axes` | Audits every cross-cutting axis for rules that each hold but conflict together, with no change set needed — puts each conflict to you with its resolutions; `/debrief` runs it as its axis audit |

## Install

### Via skills CLI (any supported agent)

```bash
npx skills@latest add abgregs/skills/doc-driven-dev
```

Or install individual skills:

```bash
npx skills@latest add abgregs/skills@brief
```

### Manual (Claude Code only)

Clone the skills repo and symlink this group:

```bash
git clone https://github.com/abgregs/skills.git
cd skills
./scripts/link-skills.sh doc-driven-dev
```

Or link all skill groups at once with `./scripts/link-skills.sh`.

For a single project, copy the `skills/` folders into your project's `.claude/skills/` directory.

## How it works

These skills assume a `docs/` directory structure:

```
docs/
├── _index.md              # Root TOC
├── conventions/           # How to write code
├── architecture/          # How the system works
├── requirements/          # Feature specs
└── planning/              # Active and future work
```

Each folder has an `_index.md` with entries and summaries. Files are kebab-case, single-topic, max 150 lines. The full rules (index entries, the line limit, when a rule needs a **Why:**, and the axes line format) are the docs contract that opens each skill's `SKILL.md`; the repo's `scripts/check-shared-blocks.sh` keeps the three copies identical, and `scripts/test-doc-driven-dev.sh` tests the skills' detectors.

**Everything under `docs/` is read and checked.** The skills read every Markdown file there, in folders they did not create too, and check it against each change. New rules go to the docs the skills maintain, as a rule with its **Why:**. A folder you maintain yourself, such as ADRs in `docs/decisions/`, follows the docs contract's structure, and debrief keeps a frozen record as it is, with a one-line verdict, when the code has moved past it.

The root `_index.md` also holds a **cross-cutting axes** list — concerns whose rules span multiple docs (data lifecycle, caching, auth, time handling, etc.), bootstrapped by `/setup-docs` and confirmed by you. Each `/debrief` audits every axis across the whole corpus, through `/audit-axes` in a subagent, to catch rules that are individually correct but coexist badly (e.g. a caching TTL that violates a data-deletion SLA); the sweep raises each axis as a finding, so none is skipped. Run `/audit-axes` on its own to audit the docs with no change at all. Single-topic docs keep per-task reading cheap, but that same fragmentation hides conflicts between files; the axis audit is the counterweight.

**Start with `/setup-docs`** to bootstrap this structure for a new project, then use `/brief` before tasks and `/debrief` after.

### Recommended CLAUDE.md integration

Add this to your project's `CLAUDE.md` to make the workflow automatic:

```markdown
## Documentation-Driven Workflow

**Before any non-trivial code task:** Run `/brief` to discover relevant docs and plan.
**After any non-trivial code task:** Run `/debrief` to review changes against docs.
```

## License

MIT
