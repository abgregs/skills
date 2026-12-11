---
name: improve-skill-architecture
description: Review how an agent skill is built — its instructions, scripts, gates, and evidence — for shallow rules, leaking seams, and claims nothing checks; present the findings as a visual HTML report, then take on the one you pick.
disable-model-invocation: true
argument-hint: "<skill-dir> — the folder of the skill to review"
---

You are reviewing a skill the way an architecture review reads a codebase. The skill is the house; the agent that runs it is the client. Find where the skill is **shallow**, a rule the agent must hold in mind but follows only some of the time, and where its parts **leak** across their seams. Then propose the changes that make it **deep**: a small interface for the agent, and behaviour that holds on every run, through a check where one fits and through the wording where judgment stays.

## Vocabulary

Use these terms exactly, in findings and in the report, so the review and the skill it reviews share one language. Name each part by what the skill itself calls it: its preflight, its lint, its body rules.

| Term | In a skill |
|---|---|
| **Module** | Anything with an interface and an implementation: a script mode, a rule block in `SKILL.md`, a reference file, the evidence set. |
| **Interface** | Everything the agent must hold to use a module correctly: the rule text, the flags, the output labels it parses, exit codes, the order of calls, error modes, and any skill or tool it depends on. |
| **Implementation** | What does the work: script code, or, for a prose rule, the agent's judgment plus whatever check stands behind it. |
| **Depth** | Reliable behaviour per line the agent reads. A rule the agent follows on every run is deep, whether a check or its wording holds it. A paragraph it follows only some of the time is shallow. |
| **Wall** | A check outside the agent that refuses a wrong action before it takes effect: the skill's script, a repo hook, CI, a harness hook or permission. Its opposite is a request, which holds only through its wording. |
| **Jidoka** | A wall plus its hand-back. The check stops the action, its output tells the agent which rule and which line stopped it, and the skill says what the agent does with each stop: fix and rerun, override a check that misreads, or ask the user after a set number of tries. The agent is the first responder; the user is the next call up. |
| **Seam** | Where behaviour can change without editing that place. **Detector to judge**: a script's facts to the agent, the agent's text back to a check. **Environment**: repo templates, conventions, hooks. **Distribution**: a skill folder that installs alone. |
| **Link** | One skill invoking another: the caller, the callee, the promise the caller relies on, and the check at the boundary between them. Links in a row, set off by one request, make a **chain**. |
| **Adapter** | What fills a seam: a repo template or the built-in one; a real CLI or a stub in a test. One adapter is a hypothetical seam; two make it real. |
| **Leverage** | What the agent gets from depth: one line that pays off on every run. |
| **Locality** | What the maintainer gets: one rule in one place, with one check, so a change, a bug, and its verification land together. |

## Probes

Walk every probe against the skill. Each one names a symptom; explore from it rather than ticking it.

1. **Scattered decision.** Which decision does the agent assemble from rules in several places?
2. **Shallow rule.** Which rule costs more lines than the behaviour it reliably buys: one the agent follows only sometimes, one that restates its default, or one that repeats what a script already decides? Test each candidate, whether a paragraph, a flag, or a file, by deleting it: if no run would change, it was dead weight; if complexity would reappear across runs, it was earning its place. And which material sits on the wrong rung: something every run needs, tucked in a reference file behind a weakly worded pointer, or something only one case needs, filling `SKILL.md` on every run?
3. **Sequence leak.** Where does the failure hide in the order of things rather than in any one of them? In the agent's calls: one file linted and another shipped, a path or number copied from one call to the next. In the skill's steps: a step whose done condition the agent cannot check, a step that uses what a later step produces, or later steps in view that pull the agent to rush the one in front of it.
4. **Seam leak.** Where does one part lean on another's internals: prose quoting what a script covers, evidence tied to a version by a sentence, a block copied across skills with no guard?
5. **Untested claim.** Which README claim or rule does no script test or evidence case cross? A check that holds a claim is not evidence that the check works: the claim is crossed only when a test or a recorded run makes that check fire, so find the test case for each claim a lint or script holds. A gap the evidence lists under Not covered still counts here, unless a test crosses it.
6. **Altitude.** Is judgment in prose, and every rule a script could count in a script?
7. **Jidoka.** For each rule a check can decide that guards an action: which rung of the remedy ladder holds it, and does the skill use that rung? A missing wall is a finding only when wording and construction cannot hold the rule. Where a wall stands: when it stops, can the agent tell why from the output alone, each cause with its own exit code or label? Does the skill say what to do with each stop, and when to hand the run to the user? Does a stop that recurs across recorded runs reach the maintainer, so the rule or the check changes? Read what the agent changed to clear it. A fix it makes after every such stop belongs in the skill's instructions, so the first draft passes; a check that misreads the line is fixed in the check; a limit the agent cannot measure while writing, such as a character count, stays with the wall. This probe covers rules a check can decide; wording holds the rest.
8. **Composition.** For each link the inventory's composition section lists, in either direction: does it earn its place, and does it hold the six rules for a link? Read [`references/COMPOSITION.md`](references/COMPOSITION.md) whenever the section names a skill; with none named, the probe's reason is "no links".

## What deep looks like

The fixes these probes lead to, each tested on a real skill.

- **The remedy ladder.** A rule a check can decide takes the cheapest rung that holds it:
  1. **Wording**, when the agent can follow the rule while writing. A first failure is evidence about the instruction: sharpen it.
  2. **Construction** (*poka-yoke*): code produces the value or narrows the input, so the wrong thing cannot be written and nothing is left to check.
  3. **A wall with its hand-back** (*jidoka*), for what the lower rungs leave: an action that is hard to undo or reaches other people (a push, a PR, a publish), a limit the agent cannot measure while writing, or a slip that persists once the wording is clear.

  Each wall adds exit codes, a rule per stop, and a retry loop to the agent's interface, so a card that proposes one says why the lower rungs do not hold. A rule that needs judgment is deepened by its wording and checked by recorded runs.
- **Every stop hands back.** A wall's output names the rule and the line that stopped the action, each cause has its own exit code or label, and the skill says what the agent does with each, up to when it stops retrying and asks the user.
- **Recurring stops move upstream.** The fix an agent makes after the same stop on run after run is written into the skill's instructions, so the first draft passes and the wall catches only the slip.
- **Facts cross the seam as data.** One script hands the next its facts in a file; the agent never carries a path, a number, or a flag from one call to another.
- **Every step ends on a done condition.** The agent can tell done from not done, the condition asks for the whole job ("every file read or skipped with its reason"), and each step uses only what earlier steps produced.
- **The ladder fits the branches.** What every run needs sits in `SKILL.md`; what one case needs sits in a reference file, behind a pointer that names the case.
- **Instructions at the point of use.** A report line that asks something of the agent says what, where the agent reads it.
- **One block per decision.** A decision's rule, its exceptions, and the check behind it sit under one heading.
- **Judgment in prose, counts in scripts.** The prose keeps what needs a reading of the change; the script takes anything it can count, match, or compare.
- **A judgment rule carries its real failure.** The example is the run that went wrong, not an invented case.
- **The source of truth, read live.** A script reads the remote, the history, or the config when it needs them, not a copy it saved earlier.
- **Links are thin, checked, and tested as a chain.** A caller relies only on the callee's stated promise, looks for it before relying on it, skips or stops by name without it, and the evidence runs the chain with and without the callee.
- **The interface is written down.** Stances, optional dependencies, and invariants live in the README, where a user meets them before the first run.
- **Every guard can fail.** Break the code on purpose; the test that covers it goes red.
- **Evidence is pinned.** Each batch of recorded runs carries the skill's content hash; lessons from older runs move to a History, gaps to a Not covered list, and the arms are fair: user-level config hidden, harness blocks lifted for both.

## Workflow

### 1. Inventory — run the detector

The user names the skill to review, as its folder; when they name none, ask which one. Run `bash <skill-base-dir>/scripts/skill-inventory.sh <skill-dir>` (the skill's base directory is announced when this skill loads; `<skill-dir>` is the folder of the skill under review). It reports what can be counted: the files and their sizes, the frontmatter, the paths `SKILL.md` names and the files nothing names, script flags `SKILL.md` and the scripts disagree on, the exit codes the scripts use beside the ones `SKILL.md` documents, sentences repeated between `SKILL.md` and the README, all-caps rules, tests outside the skill that call its scripts, the state of its evidence, a map of which file names which and what each script runs, and the other skills it names or that name it. Treat each line as a lead to read, not a finding: a flag `SKILL.md` names may belong to another tool, and a repeated sentence may be deliberate.

### 2. Read the skill

Read `SKILL.md` in full, then every file the inventory lists: the scripts, the references and examples, the README, the evidence README with at least one case, and, for each link the composition section lists, the other skill's lines it gives. Read the recorded decisions first among them: the repo's agent instructions (`CLAUDE.md`, `AGENTS.md`), the skill's README stances, the evidence History, and any decision notes the user keeps. This step is done when every file in the inventory has been read, or named as skipped with its reason; `LICENSE.md` and `NOTICE.md` are boilerplate and need neither.

### 3. Probe

Walk every probe against what you read, and give each candidate:

- the files and lines involved;
- the probe that found it;
- the problem and the solution, one sentence each, in the vocabulary above;
- the wins, in glossary terms (locality, leverage, depth, a wall), never "cleaner" or "easier to maintain";
- its evidence, the strongest that applies: a recorded run that went wrong (`run`), a test that fails (`test`), two lines that cannot both hold, each quoted from its file (`contradiction`), or `read only`;
- a strength. **Strong** needs a `run`, a `test`, or a `contradiction` in which neither line is a recorded decision: evidence the user can check without taking the reviewer's reading on trust. A contradiction with a recorded decision on one side is a question for the user, and it tops out at **Worth exploring**, as a `read only` finding does. **Speculative** marks a candidate whose premise is unverified, named in the card.

A candidate that contradicts a recorded decision appears only when the friction is real, with the decision named in its card and the reason to reopen it. This step is done when every probe has a candidate or a one-line reason it found none.

### 4. Report

Write the report as a single HTML file in the OS temp directory, following [`references/HTML-REPORT.md`](references/HTML-REPORT.md), open it, and give the user its absolute path. Every probe appears in it, on a card's badge or in the list of probes with no candidate, each with its one-line reason. Then ask: "Which of these would you like to take on?" and stop. The skill under review stays unedited until the user picks.

### 5. Take on the pick

Change the skill at the rung the remedy ladder picks: wording, construction, or a wall, with a short rule in the right block where it must stay judgment. Then:

- add a case to the skill's tests that fails without the change, and break the code once to see it fail;
- when the change alters what the agent does, rerun the evidence cases it touches and record the batch with the skill's new hash;
- update the README and the evidence README so they describe the skill as it now runs.

Commit through the repo's own commit flow, and take the next candidate only when the user names it.
