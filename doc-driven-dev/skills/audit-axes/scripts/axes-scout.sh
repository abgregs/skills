#!/usr/bin/env bash
# axes-scout.sh — the detector for the /audit-axes skill.
# Detector half of detector+judge: lists every cross-cutting axis and, for each,
# where its terms appear across the docs, so the agent audits every axis and
# reads what bears on each; the agent judges which rules are on an axis and
# whether they compose.
#
# Usage (from anywhere inside the project repo):
#   axes-scout.sh                 the digest on stdout, the full report in a file
#   axes-scout.sh --check-dates   exit 0 when every axis is dated today, else name
#                                 each one that is not and exit 2
#   AXES_SCOUT_DIR=docs           docs root (default: docs)
#   AXES_SCOUT_BUDGET=20000       digest size cap in bytes
#
# Exit: 0 digest printed, or every axis dated today; 1 setup (no docs root,
# bad usage); 2 --check-dates found an axis not dated today.
# NOTE: deliberately not `set -e`/pipefail — this is a report generator, and a
# zero-match grep must never abort the remaining sections.
set -u

DOCS_DIR="${AXES_SCOUT_DIR:-docs}"
BUDGET="${AXES_SCOUT_BUDGET:-20000}"
FILES_SHOWN=12   # files listed per axis in the digest; the report lists all
LINES_SHOWN=3    # hit lines quoted per listed file in the digest

die() { echo "axes-scout: $1"; exit 1; }

# --- axes lines (identical block in debrief/scripts/doc-sweep.sh and audit-axes/scripts/axes-scout.sh; scripts/check-shared-blocks.sh fails on drift) ---
# needs from the caller: DOCS_DIR. axes_lines prints each axis of $DOCS_DIR/_index.md as
# '<name><tab><last audited>'; stale_axes names each axis not dated today, exiting 2 if any.
axes_lines() {
  [ -f "$DOCS_DIR/_index.md" ] || return 0
  awk '/last audited:/ {
    l = $0; sub(/^[ \t]*[-*][ \t]*/, "", l); n = l; sub(/:.*/, "", n)
    d = l; sub(/.*last audited:[ \t]*/, "", d); sub(/[ \t].*/, "", d)
    print n "\t" d }' "$DOCS_DIR/_index.md"
}
stale_axes() {
  axes_lines | awk -F'\t' -v t="$(date +%F)" '
    $2 != t { printf "STALE AXIS  %s  last audited %s, not today (%s)\n", $1, $2, t; n++ }
    END { exit (n ? 2 : 0) }'
}
# --- end axes lines ---

MODE=scout
case "${1:-}" in
  "") ;;
  --check-dates) MODE=dates ;;
  *) die "unknown argument '$1'; see the usage at the top of this script" ;;
esac

if ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  cd "$ROOT" || die "cannot enter $ROOT"
  REPORT="$(git rev-parse --absolute-git-dir)/axes-scout-report.txt"
else
  REPORT="${TMPDIR:-/tmp}/axes-scout-report.txt"
fi
[ -d "$DOCS_DIR" ] || die "no '$DOCS_DIR' directory here; set AXES_SCOUT_DIR to the docs root"

if [ "$MODE" = dates ]; then
  if [ -z "$(axes_lines)" ]; then echo "axes-scout: no axes in $DOCS_DIR/_index.md (exit 0)"; exit 0; fi
  if stale_axes; then echo "axes-scout: every axis is dated $(date +%F) (exit 0)"; exit 0; fi
  echo "axes-scout: set each axis above to last audited: $(date +%F) in $DOCS_DIR/_index.md (exit 2)"; exit 2
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
D="$TMP/digest"; : > "$D"; : > "$REPORT"
both() { printf '%s\n' "$@" >> "$D"; printf '%s\n' "$@" >> "$REPORT"; }

# The corpus: every doc, and the root instruction files, which hold rules too.
{ find "$DOCS_DIR" -name '*.md' -type f; for f in CLAUDE.md AGENTS.md; do [ -f "$f" ] && echo "$f"; done; } | LC_ALL=C sort > "$TMP/corpus"
NDOCS="$(wc -l < "$TMP/corpus" | tr -d ' ')"
TODAY="$(date +%F)"

# Each axis with its description: '<name><tab><description><tab><last audited>'.
awk '/last audited:/ {
  l = $0; sub(/^[ \t]*[-*][ \t]*/, "", l); n = l; sub(/:.*/, "", n)
  desc = l; sub(/^[^:]*:[ \t]*/, "", desc); sub(/[ \t]*·?[ \t]*last audited:.*/, "", desc)
  d = l; sub(/.*last audited:[ \t]*/, "", d); sub(/[ \t].*/, "", d)
  print n "\t" desc "\t" d }' "$DOCS_DIR/_index.md" 2>/dev/null > "$TMP/axes"
NAXES="$(wc -l < "$TMP/axes" | tr -d ' ')"

both "== AXES SCOUT =="
both "today: $TODAY   docs: $NDOCS files under $DOCS_DIR/ and the root instruction files   full report: $REPORT"
both "" "== 1. AXES ($NAXES): audit every one =="
if [ "$NAXES" = 0 ]; then
  both "(no 'last audited:' lines in $DOCS_DIR/_index.md: there is no axes section to audit)"
else
  awk -F'\t' '{ printf "- %s: %s · last audited: %s\n", $1, $2, $3 }' "$TMP/axes" | while IFS= read -r l; do both "$l"; done
fi

# A term is a word of four letters or more from the axis's name and description, cut to a
# stem so "deleted" also finds "deletion"; a hit is recall, not relevance.
STOP='with|what|which|when|where|from|that|this|they|their|them|each|every|other|into|than|then|does|more|most|some|such|also|only|over|both|about|across|after|before|while'
terms() {
  printf '%s %s\n' "$1" "$2" | tr -cs '[:alnum:]' '\n' | tr '[:upper:]' '[:lower:]' \
    | awk -v stop="^($STOP)\$" 'length($0) >= 4 && $0 !~ stop {
        w = $0
        if (w ~ /ied$/) w = substr(w, 1, length(w) - 3) "y"
        else if (w ~ /ies$/) w = substr(w, 1, length(w) - 3) "y"
        else if (w ~ /(ing|ion)$/ && length(w) > 6) w = substr(w, 1, length(w) - 3)
        else if (w ~ /ed$/ && length(w) > 5) w = substr(w, 1, length(w) - 2)
        else if (w ~ /es$/ && length(w) > 5) w = substr(w, 1, length(w) - 2)
        else if (w ~ /s$/ && length(w) > 4) w = substr(w, 1, length(w) - 1)
        if (!seen[w]++) print w }'
}

both "" "== 2. WHERE EACH AXIS'S TERMS APPEAR (recall, not relevance: read in full what bears on the axis, and follow its links) =="
while IFS="$(printf '\t')" read -r name desc date; do
  T="$(terms "$name" "$desc" | paste -sd' ' -)"
  # Per file: how many of the axis's terms it holds, and the lines that hold any.
  xargs awk -v terms="$T" '
    BEGIN { nt = split(terms, t, " ") }
    { l = tolower($0); hit = 0
      for (i = 1; i <= nt; i++) if (index(l, t[i])) { got[FILENAME, i] = 1; hit = 1 }
      if (hit) { lines[FILENAME] = lines[FILENAME] (lines[FILENAME] ? "," : "") FNR; text[FILENAME, ++k[FILENAME]] = FNR ": " substr($0, 1, 160) } }
    END { for (f in lines) { c = 0; for (i = 1; i <= nt; i++) if ((f, i) in got) c++
            printf "%d\t%s\t%s", c, f, lines[f]
            for (j = 1; j <= k[f]; j++) printf "\t%s", text[f, j]
            printf "\n" } }' < "$TMP/corpus" | sort -t"$(printf '\t')" -k1,1nr -k2,2 > "$TMP/hits"
  NF_="$(wc -l < "$TMP/hits" | tr -d ' ')"
  both "" "-- $name  (terms: $T; $NF_ files hold one or more)"
  awk -F'\t' -v shown="$FILES_SHOWN" -v ls="$LINES_SHOWN" 'NR <= shown {
      printf "   %s  %d term%s  lines %s\n", $2, $1, ($1 == 1 ? "" : "s"), $3
      for (j = 4; j <= NF && j < 4 + ls; j++) printf "      %s\n", $j }' "$TMP/hits" >> "$D"
  [ "$NF_" -gt "$FILES_SHOWN" ] && echo "   (+$((NF_ - FILES_SHOWN)) more files in the full report)" >> "$D"
  awk -F'\t' '{ printf "   %s  %d term%s  lines %s\n", $2, $1, ($1 == 1 ? "" : "s"), $3
      for (j = 4; j <= NF; j++) printf "      %s\n", $j }' "$TMP/hits" >> "$REPORT"
done < "$TMP/axes"

both "" "== 3. EVERY DOC (lines), for what no term reached =="
while IFS= read -r f; do printf '%5d  %s\n' "$(wc -l < "$f" | tr -d ' ')" "$f"; done < "$TMP/corpus" | while IFS= read -r l; do both "$l"; done

END="== END AXES SCOUT — for every axis above: read in full the docs that bear on it, list each of its rules by file:line, and report the axis as composing or each conflict with its resolutions =="
printf '%s\n' "" "$END" >> "$REPORT"
SIZE="$(wc -c < "$D" | tr -d ' ')"
if [ "$SIZE" -gt "$BUDGET" ]; then
  head -c "$BUDGET" "$D" | sed '$d'
  echo "== DIGEST CUT at $BUDGET of $SIZE bytes; the rest is in $REPORT =="
else
  cat "$D"
fi
echo
echo "$END"
