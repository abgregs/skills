# improve-skill-architecture

Reviews how an agent skill is built, the way an architecture review reads a codebase: the skill is the house, and the agent running it is the client. It looks for rules the agent must hold but follows only some of the time, parts that lean on each other's internals, decisions spread across a file, and claims no test or recorded run checks. It presents what it finds as a visual HTML report, then takes on whichever finding you pick.

## Invocation

```
/improve-skill-architecture git/skills/git-create-pr
```

User-invoked only: the agent never starts it on its own, so it costs nothing in context until you call it. Name the skill folder to review; with none, it asks.

## What it produces

- An inventory of everything about the skill a script can count, run first, so the review's judgment starts from facts rather than a skim
- A self-contained HTML report in your temp directory, opened for you: one card per candidate with a before-and-after diagram, the probe that found it, its evidence, and a strength (Strong only when something beyond reading backs it), ending on a top recommendation
- Then, for the candidate you pick, the change itself: clearer wording, code that produces the value, or a check that stops the agent, whichever is the cheapest that holds the rule, a test that fails without the change, and a rerun of any recorded evidence it touches

It edits nothing until you pick.

## The lens

The probes, in the vocabulary of deep modules translated to skills: a scattered decision, a shallow rule (tested by deleting it), a sequence leak, a seam leak, an untested claim, judgment and counting at the wrong altitude, jidoka: whether each check that stops the agent earns its place over clearer wording or code that produces the value, and tells the agent why it stopped and what to do next, and composition: whether each call to another skill earns its place, relies only on that skill's stated promise, and runs without it. Jidoka covers only the rules a check can decide; wording holds the rest. The fixes they lead to (checks that stop the agent only where wording and code cannot hold the rule, stops that hand back to the agent, steps that end on a checkable done condition, facts handed between scripts as data, one block per decision, guards that can fail, evidence pinned to the skill it ran on) came from reviewing `git-create-pr` in this repo.

## Files

- `SKILL.md` — the vocabulary, probes, principles, and workflow the agent follows
- `scripts/skill-inventory.sh` — the detector: `skill-inventory.sh <skill-dir>` prints the inventory, read-only
- `references/HTML-REPORT.md` — the report's scaffold, card layout, and diagram patterns
- `references/COMPOSITION.md` — when one skill should call another, the six rules for a link, and where to tell the user what a skill depends on; read only when the skill under review names another skill or is named by one
- `NOTICE.md` — the ideas this skill adapts and where they come from

## Requirements

`bash` and `git`. The report loads Tailwind and Mermaid from public CDNs when you open it.

## Install

```bash
npx skills@latest add abgregs/skills@improve-skill-architecture
```
