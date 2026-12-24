#!/usr/bin/env bash
# Fails when any commit in BASE..HEAD is a merge or has a subject that is not a
# Conventional Commit. Every commit is checked, not just the PR title, because
# rebase-merge lands each commit on the default branch as it is.
set -euo pipefail
base="$1" head="$2"
types='feat|fix|perf|refactor|docs|test|ci|build|chore|style|revert'
pattern="^(${types})(\([^)]+\))?!?: [^ ].*"
# Captured first so an unresolvable ref fails the check instead of checking nothing.
commits="$(git rev-list --parents "$base..$head")"
rc=0
while read -r sha parents; do
    [ -n "$sha" ] || continue
    subject="$(git log -1 --format=%s "$sha")"
    if [ "$(wc -w <<<"$parents")" -gt 1 ]; then
        echo "::error::${sha:0:7} is a merge commit; rebase the branch instead"
        rc=1
    elif ! grep -Eq "$pattern" <<<"$subject"; then
        echo "::error::${sha:0:7} \"$subject\" is not <type>[(scope)][!]: <description>, type one of: ${types//|/, }"
        rc=1
    fi
done <<<"$commits"
exit $rc
