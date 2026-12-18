---
description: Deliver one subtask of an OpenSpec change end to end (implement, review, test, PR, babysit)
argument-hint: <change-name> [subtask-number]
allowed-tools: Bash, Read, Grep, Glob, Skill, Agent
---

Deliver one subtask of the OpenSpec change named in `$ARGUMENTS` (the first word is the change name; an optional second word is a subtask number). A subtask is a `## N. <name>` group in `tasks.md` and is delivered as its own merge request. You are the orchestrator: you coordinate subagents and run git/glab yourself; you do not write application code.

## 0. Preconditions

- `openspec/changes/$ARGUMENTS/` exists with `proposal.md`, delta specs, `design.md` and `tasks.md`. If not, stop and tell the user to run `openspec-propose` first.
- Run `openspec validate <change>`. Stop on errors.
- Pick the subtask: the number given, otherwise the first `## N.` group in `tasks.md` that still has unchecked tasks. Subtasks are delivered one after another: if an earlier subtask has unchecked tasks or its merge request is not merged yet, stop and tell the user. Do not chain subtask branches.
- If `tasks.md` has no `## N.` groups, treat the whole change as one subtask and suggest to the user to split it next time.
- Work on a branch for this subtask (`git fetch gl_origin && git switch -c feat/<change>-<n>-<subtask-name> gl_origin/main`), never on `main`.
- If the subtask looks larger than about 400 changed lines outside specs, generated files and lockfiles, stop and propose splitting it before implementing.

## 1. Implement

Invoke the `implementer` agent with the change name and the unchecked tasks of this subtask only, in small batches that each leave `bin/ci` green. Commit after each batch (English message, Co-Authored-By trailer as configured). Repeat until all tasks of the subtask are ticked.

## 2. Review

Run the four reviewers **in parallel**, in one message, each on `git diff gl_origin/main...HEAD`:
`review-consistency`, `review-security`, `review-architecture`, `review-performance`.

Collect their findings. If any verdict is `CHANGES REQUESTED`, merge the findings into one fix list (drop duplicates, resolve contradictions with the architecture ADRs first) and pass it to `implementer`. Re-run only the reviewers that raised blockers or majors. Stop after 3 rounds and ask the user how to proceed.

## 3. Test

- Run `local-tester` for the change. Bugs it reports go back to `implementer` as a fix list.
- If this subtask completes a critical user path and `e2e/` exists, run `e2e-writer`; earlier subtasks do not need it. If E2E scaffolding is missing, tell the user instead of creating it.

## 4. PR

1. Run `bin/ci` yourself and confirm it passes.
2. Push with `git push -u gl_origin <branch>` and open a merge request with `glab mr create -R hesler/sztruksowa --source-branch <branch> --target-branch main --title "<title>" --description-file - --yes`. Title and body in English: the subtask (`<change>`, subtask N of M), what changed, link to the OpenSpec change, how it was verified, review summary. Use the `mattpocock-skills:pr` skill for the body.
3. Run `pr-babysitter` on the PR. If it returns `NOT READY`, pass its fix list to `implementer`, push, and repeat. A pipeline that is still running is `NOT READY`: wait with `glab ci status -R hesler/sztruksowa --branch <branch> --wait`, then run the babysitter again.

## 5. Finish

When `pr-babysitter` returns `READY TO MERGE`, report to the user (in Polish, in chat) with the PR link, a short summary and which subtasks remain. **Do not merge and stop here.** Merge only when the user explicitly says so. After the merge, update local `main`; the next subtask starts only when the user runs `/deliver` again. After the merge of the last subtask, suggest `openspec-archive-change`.

## Rules

- Everything written to the repo and to the remote is in English.
- If the user asks for GitHub, use the `origin` row of the Remotes table in `AGENTS.md`: push to `origin`, open the PR with `gh pr create`, and give reviewers and the babysitter that base branch and host.
- Never skip `bin/ci`, never bypass Packwerk or disable lint rules to get green.
- Reviewers and the babysitter are read-only; only `implementer` edits application code.
