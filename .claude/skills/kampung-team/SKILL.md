---
name: kampung-team
description: Run the kampung game's work as a small team of agents. Use when the user hands over a job (build, fix, improve, check something in the game), asks what the team is doing, or asks for finished work to be merged. One session coordinates; workers each take one job; the village page shows every job's stage.
---

# The kampung team

One session is the **coordinator**. It talks with the user, hands out jobs, checks what comes back, looks after merging
and keeps the village page true. **Workers** are agents it starts, one job each.

## Set up (once a session)
- `export TEAM_STATE=<a scratch folder outside the repository>` and `export GODOT=<Godot 4.6.3 binary>` (the build
  workflow shows where it is downloaded). Copy an imported `game/.godot` to `$TEAM_STATE/cache/` to save import time.
- See what is under way before starting anything: open pull requests, branches ahead of main, and `job.py list`.

## A job, from words to live
1. **Take it in.** Restate it as one result a player would notice. Ask only if the answer changes what gets built.
   Split it only into parts that touch different files. `job.py add ID "Title" --kind build --who "..."`.
2. **Choose the worker.** New systems, art, animation and anything open-ended: the most capable model. Clear fixes,
   checks, translations, tidying: the quicker one. Follow the user's choice of models. At most three workers at once
   (four cores; the checks are heavy), and never two in the same files.
3. **Brief it.** `start.sh ID` makes its folder and branch. Say: the result wanted, the files to read first, what is
   already known, its folder (work only there), which checks to run, and what to report: what changed, what was
   proven and how, what was not. Workers commit in their folder. They do not push, merge or start builds.
4. **Check what comes back.** Read the diff. Run `check.sh FOLDER` yourself. Look at a picture of anything visible.
   Anything big, or two jobs that meet, gets a second agent as reviewer that did not write it.
5. **Pull request.** Push the branch, open the pull request, `job.py set ID --stage ready --pr N`.
6. **Merge.** See below. Then follow the build and the deploy, and tell the user when it is live.

## Merging without tripping over ourselves
Only one build runs at a time, and a new one stops the one before it. So:
- **One at a time, by the coordinator.** Several finished jobs are merged into one branch and tested by one build;
  merging that branch closes the others.
- Branches that merge without a conflict can still break each other (one removed `can_mark` while another began to
  use it). After combining: import, run the checks, and look for names one side removed and the other uses.
- Merge only the exact commit that passed. If main has moved, combine and test again.
- Never skip or weaken a check to get it through. A check that fails by chance has a cause: find it, prove the fix
  with repeated runs before and after.
- Merge, or start a build, only as far as the user has said you may.

## The village page
`status.py OUT.json` collects pull requests, builds, deploys and the job list; save the result to the page's
`status/current` document. Update it when a job is given out, changes stage, or a build starts or ends. Stages:
**PR in progress** (roped plot), **PR ready, not merged** (pale house on a stone base), **Merged, building**
(scaffold), **Built and live** (house), **build failed** (fire). The page is public: job titles and notes are written
for anybody to read, with no names, private details or session contents.
