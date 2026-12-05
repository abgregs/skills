#!/usr/bin/env bash
# skill-inventory.sh — the detector for /improve-skill-architecture.
#
#   skill-inventory.sh <skill-dir>
#
# Reports what about a skill can be counted, so the review's judgment starts
# from facts instead of a skim: its files and sizes, its frontmatter, the
# paths SKILL.md names and the files nothing names, the flags SKILL.md and its
# scripts disagree on, the exit codes the scripts use beside the ones SKILL.md
# documents, sentences SKILL.md and the README both carry, all-caps
# rules, tests elsewhere in the repo that call its scripts, its evidence, a
# map of which file names which and what each script runs, and the other
# skills it names or that name it.
# Every section is a lead to read, not a finding.
#
# Read-only. No `set -e`: a section that finds nothing must not stop the rest.
set -u

SKILL="${1:-}"
[ -n "$SKILL" ] && [ -f "$SKILL/SKILL.md" ] || { echo "usage: skill-inventory.sh <skill-dir>  (a folder holding SKILL.md)"; exit 1; }
SKILL="$(cd "$SKILL" && pwd)"
NAME="${SKILL##*/}"
MD="$SKILL/SKILL.md"
README="$SKILL/README.md"
ROOT="$(git -C "$SKILL" rev-parse --show-toplevel 2>/dev/null)"

# The files a run can reach: everything but the evidence, which a run never reads.
runtime_files() { (cd "$SKILL" && find . -type f -not -path './evidence/*' -not -name '.*' | sed 's#^\./##' | LC_ALL=C sort); }

echo "== SKILL INVENTORY: $NAME =="
echo "path: $SKILL"

echo
echo "-- files (lines) --"
runtime_files | while IFS= read -r f; do printf '    %5s  %s\n' "$(wc -l < "$SKILL/$f" | tr -d ' ')" "$f"; done
if [ -d "$SKILL/evidence" ]; then
  echo "    evidence/: $(find "$SKILL/evidence" -type f -name '*.md' | wc -l | tr -d ' ') markdown files"
fi
DOT="$(cd "$SKILL" && find . -name '.*' -not -name . -not -name .. | sed 's#^\./##' | LC_ALL=C sort)"
[ -n "$DOT" ] && echo "    dotfiles (not listed above; they install with the folder): $(printf '%s\n' "$DOT" | tr '\n' ' ')"

echo
echo "-- frontmatter --"
FM="$(awk 'NR == 1 && /^---$/ { f = 1; next } f && /^---$/ { exit } f' "$MD")"
FM_NAME="$(printf '%s\n' "$FM" | sed -nE 's/^name:[[:space:]]*//p')"
DESC="$(printf '%s\n' "$FM" | sed -nE 's/^description:[[:space:]]*//p')"
if [ "$FM_NAME" = "$NAME" ]; then echo "    name: $FM_NAME (matches the folder)"
else echo "    name: ${FM_NAME:-missing} — the folder is $NAME"; fi
echo "    description: ${#DESC} characters$([ "${#DESC}" -gt 1024 ] && echo ' — over the 1024 limit')"
printf '%s\n' "$FM" | grep -qE '^disable-model-invocation:[[:space:]]*true' \
  && echo "    invocation: user-invoked (disable-model-invocation)" \
  || echo "    invocation: model-invoked — the description stays in context on every turn"
printf '%s\n' "$FM" | sed -nE 's/^(allowed-tools|argument-hint):[[:space:]]*/    \1: /p'
echo "    SKILL.md: $(wc -l < "$MD" | tr -d ' ') lines, $(wc -w < "$MD" | tr -d ' ') words"

echo
echo "-- paths SKILL.md names --"
NAMED="$(grep -oE '(<skill-base-dir>/)?(scripts|references|examples|assets)/[A-Za-z0-9._/-]*[A-Za-z0-9_-]' "$MD" \
          | sed 's#^<skill-base-dir>/##' | LC_ALL=C sort -u)"
if [ -z "$NAMED" ]; then echo "    none"
else
  printf '%s\n' "$NAMED" | while IFS= read -r p; do
    if [ -e "$SKILL/$p" ]; then echo "    ok       $p"; else echo "    MISSING  $p"; fi
  done
fi

echo
echo "-- files nothing in SKILL.md names (a run reaches them only by chance) --"
ORPHANS="$(runtime_files | grep -vxE 'SKILL\.md|README\.md|LICENSE\.md|NOTICE\.md' \
  | while IFS= read -r f; do grep -qF -- "$f" "$MD" || grep -qF -- "${f##*/}" "$MD" || echo "$f"; done)"
[ -n "$ORPHANS" ] && printf '%s\n' "$ORPHANS" | sed 's/^/    /' || echo "    none"

echo
echo "-- script flags --"
if [ -d "$SKILL/scripts" ]; then
  # A flag a script parses: a case arm at the start of a line ("--x)" or
  # "--x|--y)"), or a test of an argument against "--x".
  DEFINED="$( { cat "$SKILL"/scripts/* 2>/dev/null | grep -oE -- '^[[:space:]]*--[a-z][a-z0-9-]*(\|--[a-z][a-z0-9-]*)*\)'
                cat "$SKILL"/scripts/* 2>/dev/null | grep -oE -- '= "--[a-z][a-z0-9-]*"'; } \
             | grep -oE -- '--[a-z][a-z0-9-]*' | LC_ALL=C sort -u)"
  MENTIONED="$(grep -oE -- '--[a-z][a-z0-9-]*' "$MD" | LC_ALL=C sort -u)"
  list() { if [ -n "$1" ]; then printf '%s\n' "$1" | tr '\n' ' '; else printf 'none'; fi; }
  echo "    parsed by the scripts:  $(list "$DEFINED")"
  echo "    parsed, never named in SKILL.md:  $(list "$(comm -23 <(printf '%s\n' "$DEFINED") <(printf '%s\n' "$MENTIONED") | grep .)")"
  echo "    named in SKILL.md, parsed by no script (often another tool's flag):  $(list "$(comm -13 <(printf '%s\n' "$DEFINED") <(printf '%s\n' "$MENTIONED") | grep .)")"
else
  echo "    no scripts/ folder"
fi

echo
echo "-- exit codes (each stop should tell the agent which rule stopped it) --"
if [ -d "$SKILL/scripts" ]; then
  USED=""
  for s in "$SKILL"/scripts/*; do
    [ -f "$s" ] || continue
    # Numeric exits outside comment lines; "exit 1" anywhere in a statement.
    CODES="$(grep -vE '^[[:space:]]*#' "$s" | grep -oE '(^|[;&|{[:space:]])exit[[:space:]]+[0-9]+' \
             | grep -oE '[0-9]+$' | LC_ALL=C sort -un | tr '\n' ' ')"
    USED="$USED $CODES"
    echo "    ${s#$SKILL/}: exits ${CODES:-none}"
    # An exit with $? hands the caller another command's status, which can
    # collide with the script's own codes; an exit with a variable is a lead to read.
    awk '/^[[:space:]]*#/ { next }
         /(^|[;&|{[:space:]])exit[[:space:]]+"?\$\?/ {
           cur = $0; gsub(/^[[:space:]]+|[[:space:]]+$/, "", cur)
           p = prev; gsub(/^[[:space:]]+|[[:space:]]+$/, "", p)
           if (p ~ /^(fi|done|esac|;;|[}])$/) p = "a block ending on line " prevnr
           printf "      line %d passes on another command'"'"'s status: %s%s\n", NR, (cur ~ /^exit/ && p != "" ? p " → " : ""), cur
         }
         /(^|[;&|{[:space:]])exit[[:space:]]+"?\$[A-Za-z_{0-9]/ {
           cur = $0; gsub(/^[[:space:]]+|[[:space:]]+$/, "", cur)
           printf "      line %d exits with a variable: %s\n", NR, cur
         }
         NF { prev = $0; prevnr = NR }' "$s" | cut -c1-160
  done
  DOC_LINES="$(grep -niE '(^|[^a-z])exit(s|ed)?( code| status)? [0-9]+' "$MD")"
  DOCUMENTED="$(printf '%s\n' "$DOC_LINES" | grep -oiE 'exit(s|ed)?( code| status)? [0-9]+' | grep -oE '[0-9]+$' | LC_ALL=C sort -un)"
  if [ -n "$DOC_LINES" ]; then
    echo "    documented in SKILL.md:"
    printf '%s\n' "$DOC_LINES" | cut -c1-140 | sed 's/^/      /'
  else
    echo "    documented in SKILL.md: none"
  fi
  NONZERO="$(printf '%s\n' $USED | grep -vx 0 | LC_ALL=C sort -un)"
  echo "    used by a script, never documented (0 aside):  $(list "$(comm -23 <(printf '%s\n' "$NONZERO") <(printf '%s\n' "$DOCUMENTED") | grep .)")"
  echo "    documented, used by no script:  $(list "$(comm -13 <(printf '%s\n' "$NONZERO") <(printf '%s\n' "$DOCUMENTED") | grep -vx 0 | grep .)")"
else
  echo "    no scripts/ folder"
fi

echo
echo "-- sentences both SKILL.md and README.md carry --"
sentences() { # one normalized sentence per line, 40+ characters, markdown marks dropped
  # A heading, bullet, or table row ends a sentence; wrapped lines of one
  # paragraph join into it. Then split at sentence punctuation.
  awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { fm = 0; next } fm { next }
       /^[[:space:]]*(#|[-*+] |[0-9]+\. |\|)/ { print ""; print; print ""; next }
       { print }' "$1" \
    | awk 'BEGIN { RS = "" } { gsub(/\n/, " "); print }' \
    | sed -E 's/[`*_|>#]//g; s/\[([^]]*)\]\([^)]*\)/\1/g' \
    | awk '{ gsub(/[.!?:;]+ /, "\n"); print }' | sed -E 's/^[[:space:]-]+//; s/[[:space:]]+/ /g; s/ $//' \
    | tr '[:upper:]' '[:lower:]' | awk 'length($0) >= 40' | LC_ALL=C sort -u
}
if [ -f "$README" ]; then
  SHARED="$(comm -12 <(sentences "$MD") <(sentences "$README"))"
  [ -n "$SHARED" ] && printf '%s\n' "$SHARED" | sed 's/^/    /' || echo "    none"
else
  echo "    no README.md"
fi

echo
echo "-- all-caps rules in SKILL.md (a rule that shouts often lacks its reason or its check) --"
CAPS="$(grep -nE '(^|[^A-Za-z])(MUST|NEVER|ALWAYS|DO NOT|IMPORTANT|CRITICAL)([^A-Za-z]|$)' "$MD")"
[ -n "$CAPS" ] && printf '%s\n' "$CAPS" | cut -c1-140 | sed 's/^/    /' || echo "    none"

echo
echo "-- files outside the skill that name its scripts (tests, guards, docs) --"
if [ -z "$ROOT" ]; then echo "    not in a git repository"
elif [ ! -d "$SKILL/scripts" ]; then echo "    no scripts to test"
else
  FOUND=0
  for s in "$SKILL"/scripts/*; do
    b="${s##*/}"
    HITS="$(cd "$ROOT" && git grep -l -F -- "$b" 2>/dev/null | grep -v "^${SKILL#$ROOT/}/")"
    if [ -n "$HITS" ]; then printf '%s\n' "$HITS" | sed "s/^/    $b ← /"; FOUND=1; fi
  done
  [ "$FOUND" = 1 ] || echo "    none — no tracked file outside the skill names its scripts"
fi

echo
echo "-- copied blocks --"
MARKS="$(grep -HnE '^[[:space:]]*#[[:space:]]*--- .*\(identical block in' "$SKILL"/scripts/* 2>/dev/null)"
if [ -z "$MARKS" ]; then echo "    none marked"
else
  printf '%s\n' "$MARKS" | sed -E "s#^$SKILL/##; s/:[[:space:]]*#[[:space:]]*/: /; s/^/    /" | cut -c1-140
  GUARD="$( [ -n "$ROOT" ] && cd "$ROOT" && git grep -l -E '^BLOCKS=|identical block' -- 'scripts/*' 2>/dev/null | grep -v "^${SKILL#$ROOT/}/")"
  echo "    guard in the repo: ${GUARD:-none found}"
fi

echo
echo "-- evidence --"
EV="$SKILL/evidence/README.md"
if [ ! -f "$EV" ]; then echo "    no evidence/README.md"
else
  echo "    cases: $(find "$SKILL/evidence" -maxdepth 1 -type f -name '[0-9]*.md' | wc -l | tr -d ' ')"
  for h in '## Not covered' '## History' '## Method'; do
    grep -qxF -- "$h" "$EV" && echo "    has $h" || echo "    no $h section"
  done
  grep -qE '^\| Skill hash \|' "$EV" && echo "    has a Skill hash row" || echo "    no Skill hash row — nothing ties the runs to the skill they ran on"
fi

echo
echo "-- map: which file names which, and what each script runs (the report header draws it) --"
MAPFILES="$(runtime_files | grep -vxE 'LICENSE\.md|NOTICE\.md')"
# A file's text with shell comment lines dropped, so a script's comments do
# not count as edges.
text_of() { case "$1" in scripts/*) grep -vE '^[[:space:]]*#' "$SKILL/$1" ;; *) cat "$SKILL/$1" ;; esac; }
printf '%s\n' "$MAPFILES" | while IFS= read -r f; do
  BODY_TEXT="$(text_of "$f")"
  T="$(printf '%s\n' "$MAPFILES" | while IFS= read -r g; do
         [ "$g" = "$f" ] && continue
         { printf '%s\n' "$BODY_TEXT" | grep -qF -- "$g" || printf '%s\n' "$BODY_TEXT" | grep -qF -- "${g##*/}"; } && printf '%s ' "$g"
       done)"
  echo "    $f → ${T:-nothing in the skill}"
  case "$f" in
    scripts/*)
      M="$( { printf '%s\n' "$BODY_TEXT" | grep -oE -- '^[[:space:]]*--[a-z][a-z0-9-]*(\|--[a-z][a-z0-9-]*)*\)'
              printf '%s\n' "$BODY_TEXT" | grep -oE -- '= "--[a-z][a-z0-9-]*"'; } \
            | grep -oE -- '--[a-z][a-z0-9-]*' | LC_ALL=C sort -u | tr '\n' ' ')"
      [ -n "$M" ] && echo "      modes: $M"
      # A mode that reruns the script hands it facts: name the line, so the
      # reviewer can follow what crosses (an env var, a state file).
      grep -nE 'bash[[:space:]]+"?\$\{?(SELF|0)([^A-Za-z0-9_]|$)' "$SKILL/$f" | grep -vE '^[0-9]+:[[:space:]]*#' \
        | sed -E 's/^([0-9]+):[[:space:]]*/      reruns itself at line \1: /' | cut -c1-150
      U=""
      CMDS='git gh jq curl python3 node npx claude'
      for c in $CMDS; do   # a word list such as CMDS is not a run: drop for-lists and single-quoted literals
        printf '%s\n' "$BODY_TEXT" | grep -vE "^[[:space:]]*(for [A-Za-z_]+ in |[A-Za-z_]+='[^\$]*'\$)" \
          | grep -qE "(^|[[:space:];|&(\`])$c([[:space:]]|\$)" && U="$U$c "
      done
      [ -n "$U" ] && echo "      runs: $U"
      ;;
  esac
done
echo "    other skills: see the composition section"
echo "    files outside the skill that name its scripts: listed above"

echo
echo "-- composition: other skills in this repo this one names, and those that name it --"
if [ -z "$ROOT" ]; then echo "    not in a git repository"
else
  # Every other skill in the repo, one "<name> <folder>" per line.
  SKILLS="$(cd "$ROOT" && git ls-files --cached --others --exclude-standard -- '*/SKILL.md' 2>/dev/null \
            | sed -E 's#/SKILL\.md$##' | LC_ALL=C sort -u \
            | while IFS= read -r d; do [ "${d##*/}" = "$NAME" ] || echo "${d##*/} $d"; done)"
  # A skill is named in backticks, as a slash command, or as a path segment.
  names_re() { printf '(`/?|/)%s([`/[:space:].,;:)]|$)' "$1"; }
  frontmatter() { awk 'NR == 1 && /^---$/ { f = 1; next } f && /^---$/ { exit } f' "$1"; }
  MYGROUP="${SKILL#$ROOT/}"; MYGROUP="${MYGROUP%%/*}"
  TESTFILES="$(cd "$ROOT" && git ls-files --cached --others --exclude-standard -- 'scripts/*' 2>/dev/null)"
  FOUND=0
  while read -r n d; do
    [ -n "$n" ] || continue
    RE="$(names_re "$n")"
    G="${d%%/*}"; [ "$G" = "$MYGROUP" ] && WHERE="same group" || WHERE="group $G"
    IN_MD="$(grep -nE "$RE" "$MD" | cut -d: -f1 | tr '\n' ' ')"
    IN_README=no; [ -f "$README" ] && grep -qE "$RE" "$README" && IN_README=yes
    if [ -n "$IN_MD" ] || [ "$IN_README" = yes ]; then
      FOUND=1
      echo "    names $n ($d, $WHERE)"
      echo "      SKILL.md lines: ${IN_MD:-none}"
      echo "      README names it: $IN_README"
      frontmatter "$ROOT/$d/SKILL.md" | grep -qE '^disable-model-invocation:[[:space:]]*true' \
        && echo "      invocation: user-invoked — the Skill tool cannot call it; a caller reads its SKILL.md by path, with consent" \
        || echo "      invocation: model-invoked"
      CHAIN="$(printf '%s\n' "$TESTFILES" | while IFS= read -r t; do
                 [ -n "$t" ] && grep -qE "$(names_re "$NAME")" "$ROOT/$t" && grep -qE "$RE" "$ROOT/$t" && printf '%s ' "$t"
               done)"
      echo "      tests naming both skills: ${CHAIN:-none}"
    fi
    BY="$(grep -nE "$(names_re "$NAME")" "$ROOT/$d/SKILL.md" | cut -d: -f1 | tr '\n' ' ')"
    if [ -n "$BY" ]; then
      FOUND=1
      echo "    named by $n ($d, $WHERE) — its SKILL.md lines: $BY"
    fi
  done <<< "$SKILLS"
  [ "$FOUND" = 1 ] || echo "    none"
fi

echo
echo "== END INVENTORY — read every file listed, then walk the probes =="
