# Composition

The composition probe's reference. Read it when the inventory's composition section names another skill, in either direction. A **link** is one skill invoking another: the caller, the callee, the promise the caller relies on, and the check at the boundary between them. Links in a row, set off by one request, make a **chain**.

## When to link, and how

A link is worth its cost when the callee stands alone: a user would invoke it by itself, it ends on its own done condition, and the caller's intent contains it. Opening a PR contains bringing the docs in line with the code, so `git-create-pr` running `debrief` first is part of what the user asked for, not a detour. When the work only ever runs from one caller, it is a step in that caller or a reference file beside it, and a separate skill pays context load for a description nothing else reaches.

- **Two ways to reach a callee.** A model-invoked callee is reached through the Skill tool, by its name. A user-invoked one (`disable-model-invocation: true`) is out of the Skill tool's reach, so a caller reaches it by reading its `SKILL.md` from beside its own (`<skill-base-dir>/../<name>/SKILL.md`, which holds for skills of one group, installed together) and running it in the same session, once the user consents. Asking before each handoff keeps every skill that runs one the user chose. A mention that does neither is a recommendation to the user and reads as one: "run `/setup-docs` for a full pass".
- **A subagent is a context boundary.** Dispatch the callee in a subagent when its reading would crowd the caller's context; its report is all that crosses back. `debrief` runs `audit-axes` this way.

## Rules for a link

1. **Thin contract.** The caller relies on the callee's stated promise (what it leaves behind, when it stops) and never on its steps. `git-create-pr`'s Step 1 names what `debrief` leaves (doc fixes as commits on this branch, a stop on its own when nothing changed) and nothing of how.
2. **Idempotent, with a done condition a script can see**: a mark, an exit code. Double triggers and reruns then cost nothing.
3. **Every dependency is checked, never assumed.** The caller looks for the callee before relying on it, and the skill says what happens without it:
   - **Optional**, the default: a named skip. The caller states what it does without the callee and carries on: "When `debrief` is not installed, or the user says to skip it, go straight to the preflight."
   - **Essential**: a named stop. When the caller cannot do its job well without the callee, it stops at the step that needs it and hands the user the choice: install it, or go on through an explicit override that leaves a record. When `audit-axes` is not installed, `debrief` stops at the axis audit and offers installing it or `--mark --accept-unjudged`, which marks the axes as accepted without a judgment. An essential link stays inside one skill group, where installing the group brings both skills. A link across groups is optional, because users install groups separately.
4. **A deterministic gate at every boundary.** What the callee decides reaches the caller as an exit code, a mark, or a file a script checks, so the model's judgment stays inside one link and does not leak into the next.
5. **Trigger at the outermost intent.** The user's request names the outermost intent ("open a PR"). That skill's description carries the trigger, and it calls the inner skills in order. An inner skill whose own description also matches may fire first; rule 2 makes that harmless.
6. **Test the chain, not just the links.** Each link gets an evidence case with both skills installed and one with only the caller, checking the order of calls, that the callee runs once, and where its output lands (which branch the commits are on). Until those cases exist, the link belongs in the evidence's Not covered list. A file the inventory lists as naming both skills is a lead, not a chain test: read it to see whether it runs the chain.

## Telling the user

The README is the source of truth for a dependency: no frontmatter field declares one. The Agent Skills spec defines none, Claude Code accepts `metadata` and `compatibility` without acting on either, and a plugin's `dependencies` names plugins, not skills. Write the dependency where the user meets it:

- **The skill's README**, under Requirements, saying what the skill does with the callee and without it. For an optional link, `git-create-pr`'s README is the pattern: "Optional: the `git-commit` skill. … without it, the skill stops and reports the hook's output." For an essential link, `debrief`'s is: "The `audit-axes` skill, for the axis audit, which installs with the group. Without it, the debrief says so, and accepting the axes unaudited is your call."
- **The group README**: which skills call which, and that installing the group brings the whole chain.
- **The run itself**: a named skip costs one line in the caller's reply ("`debrief` is not installed, so the docs went unchecked; `npx skills add …` adds it"), and a named stop gives the install command and the override at the step that needs the callee.
