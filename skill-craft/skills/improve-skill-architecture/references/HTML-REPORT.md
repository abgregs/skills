# HTML report format

The review is one self-contained HTML file in the OS temp directory: `$TMPDIR`, else `/tmp` (`%TEMP%` on Windows), named `skill-review-<skill-name>-<timestamp>.html` so each run gets a fresh file and nothing lands in the repo. Open it (`open` on macOS, `xdg-open` on Linux, `start` on Windows) and tell the user the absolute path.

Tailwind and Mermaid come from CDNs; everything else is inline. Mermaid draws what is graph-shaped (call orders, flows, which file feeds which). Hand-built boxes and bands draw what is editorial (an interface as tall as its implementation, rules scattered down a file). Mix the two, so the cards do not all look alike.

## Scaffold

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Skill review — {{skill name}}</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script type="module">
      import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@11.4.1/dist/mermaid.esm.min.mjs";
      mermaid.initialize({ startOnLoad: true, theme: "neutral", securityLevel: "loose" });
    </script>
    <style>
      .seam { stroke-dasharray: 4 4; }
      .leak { stroke: #dc2626; }
      .deep { background: linear-gradient(135deg, #0f172a, #1e293b); color: #f8fafc; }
      .lbl { font-size: 0.7rem; text-transform: uppercase; letter-spacing: 0.08em; }
      pre.mermaid { display: flex; justify-content: center; }
    </style>
  </head>
  <body class="bg-stone-50 text-slate-900 font-sans">
    <main class="max-w-5xl mx-auto px-4 sm:px-6 py-12 space-y-12">
      <header>...</header>
      <section id="candidates" class="space-y-10">...</section>
      <section id="no-candidate">...</section>
      <section id="top-recommendation">...</section>
    </main>
  </body>
</html>
```

## Header

The skill's name and path, the date, and a compact legend: solid box = module, dashed line = seam, red = leak, dark box = deep module. Under it, every probe as a numbered list, each by its report label and its plain question from the table below, so each card's probe badge reads against them, and one line naming the recorded decisions the review honoured.

Readers meet the report before the vocabulary, so it names each probe by its report label: plain words first, the term from `SKILL.md` in brackets where the two differ.

| Probe in `SKILL.md` | Report label | Plain question |
|---|---|---|
| Scattered decision | Scattered decision | Is one decision pieced together from rules in several places? |
| Shallow rule | Shallow rule | Does a rule cost more lines than the behaviour it reliably buys? |
| Sequence leak | Order of steps (sequence leak) | Does something fail because of the order things happen in? |
| Seam leak | Parts leaning on each other (seam leak) | Does one part depend on another part's internals? |
| Untested claim | Untested claim | Does a claim or rule go unchecked by any test or recorded run? |
| Altitude | Prose or script (altitude) | Is judgment left to the prose, and counting given to scripts? |
| Jidoka | Stop and hand back (jidoka) | Does each check that stops the agent earn its place, say why it stopped, and say what to do next? |
| Composition | Composition | Does each call to another skill earn its place, and does the skill run without it? |

Then the skill's map: a Mermaid `flowchart` drawn from the inventory's map and composition sections and its list of files outside the skill that name its scripts. One node per file, plus the agent as the client and a node for each other skill, CLI, or outside test the inventory names. Solid edges mean "names"; dashed edges cross a seam: a script rerunning itself with a hand-off, a script running `git` or `gh`, a test calling a script. Draw in red the edges a candidate is about, labelled with its card number, so a reader sees where the findings sit before reading them. Then straight into the candidates.

```html
<pre class="mermaid">
flowchart LR
  AG(["Agent"]) --> S["SKILL.md"]
  S --> P["scripts/preflight.sh"]
  S --> R["references/FORMAT.md"]
  P -.->|"--ship reruns preflight, state file"| P
  P -.-> GH[("gh")]
  T["tests/test-preflight.sh"] -.-> P
  S -.->|"c2"| X["examples/old.md"]
  linkStyle 6 stroke:#dc2626,stroke-width:2px;
</pre>
```

## Candidate card

The diagram carries the weight; the prose is sparse and uses the vocabulary without ceremony. Each candidate is one `<article id="cN">`:

- **Title**: names the deepening, such as "Fuse the lint and the ship into one gate".
- **Badges**: strength (`Strong` emerald, `Worth exploring` amber, `Speculative` slate), the probe that found it by its report label, and the evidence kind (`run`, `test`, `contradiction`, `read only`). A `contradiction` card quotes both lines, each with its file and line number.
- **Files**: monospaced, `font-mono text-sm`, with line numbers where they help.
- **Before / After**: the centrepiece, two columns side by side, about 260px tall. Patterns below.
- **Problem**: one or two sentences. What hurts, with the evidence named.
- **Solution**: one or two sentences. What changes.
- **Wins**: bullets of six words or fewer, in glossary terms: "wall: lint before every ship", "locality: one rule, one place".
- **Decision callout**, when the candidate reopens a recorded decision: one line in an amber box naming it and why it is worth reopening.

If a diagram needs a paragraph to be understood, redraw the diagram.

## Diagram patterns

Pick the pattern that fits the probe.

### Mass diagram, for a shallow rule

Two bars per module: the interface the agent must hold (the rule's prose, its sub-rules counted) and what holds it (the checks behind it, or the recorded runs that show it followed). Before: a tall interface bar beside a stub labelled "0 checks". After: a short bar of judgment beside a tall dark bar of checks.

```html
<div class="flex items-end justify-center gap-6 h-56">
  <div class="flex flex-col items-center gap-1">
    <div class="w-24 h-52 border-2 border-slate-500 bg-slate-100 flex items-center justify-center text-center lbl px-1">prose · 10 rules</div>
    <span class="lbl text-slate-500">interface</span>
  </div>
  <div class="flex flex-col items-center gap-1">
    <div class="w-24 h-6 border-2 border-red-500 flex items-center justify-center lbl text-red-700">0 checks</div>
    <span class="lbl text-slate-500">enforced</span>
  </div>
</div>
```

### Call flow, for a sequence leak

A Mermaid `flowchart` of the agent's calls, with the values it carries between them on red dashed edges. After: one edge into a dark gate whose steps sit faded inside it.

```html
<pre class="mermaid">
flowchart LR
  A["Agent"] -.->|"body path, title"| L["lint"]
  A -.->|"title again, PR number"| G["gh"]
  classDef leak stroke:#dc2626,stroke-width:2px;
  class L,G leak
</pre>
```

### Cross-section, for a scattered decision

`SKILL.md` as a stack of thin bands, one per section, with the bands that rule one decision tinted red and labelled by line. After: one thick dark band holding that decision, the others plain.

### Paired files, for a seam leak

Two module boxes side by side, the shared part drawn in each, a dashed seam between them, and a red label on whatever crosses it unguarded: a copied block, a sentence quoting the other file's internals, a version claim. After: the same pair with the guard drawn on the seam.

### Coverage strip, for untested claims

A small table, one row per claim or rule, three columns: the check that holds it, a test that makes that check fire, a recorded run. Filled cells are emerald, empty ones dashed red; a row with a check but no test and no run is amber, since the check exists and nothing shows it works. Before shows the gaps; after shows the cells the change fills.

### Ghost, for a shallow rule

The module drawn faded with a dashed border, and arrows from whatever depends on it. Before: arrows show real dependants, or none. After: the module gone, and the complexity it held either gone too or moved, labelled.

### Stop and hand back, for jidoka

A Mermaid `flowchart` of one wall's loop: the agent's action into the check, a pass edge to the side effect, and one dashed edge per stop back to the agent, labelled with the signal it carries (exit code and label), then a last edge to the user after the set number of tries. Before: two causes sharing one signal, or a stop the skill gives no instruction for, in red. After: one labelled edge per cause, each with its instruction.

```html
<pre class="mermaid">
flowchart LR
  A["Agent"] -->|"message file"| G{"lint"}
  G -->|"clean"| C["commit"]
  G -.->|"exit 1: LINT FAIL, line named"| A
  C -.->|"exit 1: hook rejected"| A
  A -->|"after one retry"| U["User"]
  classDef leak stroke:#dc2626,stroke-width:2px;
  class C leak
</pre>
```

## Probes with no candidate

A short list after the cards, one line per probe that produced no candidate: the probe's report label and the reason step 3 found nothing, such as "Shallow rule: deleting any paragraph or file would change a run, and the inventory found no file nothing names". With the cards' probe badges, this list accounts for every probe, so a reader can tell a probe that came up empty from one that was never walked. When every probe produced a candidate, say so in one line.

## Top recommendation

One larger dark card: the candidate's name as an anchor link to its card, and one or two sentences on why it goes first. Prefer the candidate that closes a wall on a side effect, or that the others' tests depend on.

## Tone

Plain and concise, with the architectural nouns and verbs taken straight from the vocabulary in `SKILL.md`: module, interface, implementation, depth, wall, seam, adapter, leverage, locality. Name each part of the skill by its own name. State findings flatly; if a sentence could be a bullet, make it a bullet, and if a bullet could go, cut it.
