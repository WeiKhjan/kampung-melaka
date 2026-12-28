#!/bin/bash
# start.sh JOB : a worktree of its own for one job, on branch claude/JOB from the newest main. Prints its folder.
set -e
: "${TEAM_STATE:?set TEAM_STATE to a scratch folder outside the repository}"
root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel); dir=$TEAM_STATE/work/$1
git -C "$root" fetch -q origin main
git -C "$root" worktree add -q -b "claude/$1" "$dir" origin/main
[ -d "$TEAM_STATE/cache/.godot" ] && cp -r "$TEAM_STATE/cache/.godot" "$dir/game/"   # an earlier import saves minutes
echo "$dir"
