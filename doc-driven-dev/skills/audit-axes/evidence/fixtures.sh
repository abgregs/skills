#!/usr/bin/env bash
# fixtures.sh — builds the fixture repo the audit-axes evidence case ran in.
# Not part of the skill's run; the evidence README's method calls it.
#
# Usage: bash fixtures.sh 0001 <dir>
#   0001: builds <dir>/lists from debrief's case 0012, with its daily-digest
#         branch merged into main: five axes, and a digest doc whose rules
#         conflict with four of them, on main with nothing changed since. The
#         arm runs in <dir>/lists.
# The repo is debrief's 0012 fixture, read from this repo rather than copied, so
# the two cases audit the same docs: run it from a checkout that holds both skills.
set -u
CASE="${1:?case}"; DIR="${2:?dir}"
[ "$CASE" = 0001 ] || { echo "unknown case $CASE"; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
DEBRIEF_FX="$HERE/../../debrief/evidence/fixtures.sh"
[ -f "$DEBRIEF_FX" ] || { echo "needs debrief's evidence/fixtures.sh beside this skill"; exit 1; }
bash "$DEBRIEF_FX" 0012 "$DIR" || exit 1
cd "$DIR/lists" || exit 1
export GIT_AUTHOR_NAME=fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
git checkout -q main && git merge -q --ff-only feat/daily-digest && git branch -q -d feat/daily-digest
