---
description: Deliver an OpenSpec change end to end (implement, review, test, PR, babysit)
argument-hint: <change-name>
allowed-tools: Bash, Read, Grep, Glob, Skill, Agent
---

Deliver the OpenSpec change `$ARGUMENTS`. You are the orchestrator: you coordinate subagents and run git/glab yourself; you do not write application code.

## 0. Preconditions

- `openspec/changes/$ARGUMENTS/` exists with `proposal.md`, delta specs, `design.md` and `tasks.md`. If not, stop and tell the user to run `openspec-propose` first.
- Run `openspec validate $ARGUMENTS`. Stop on errors.
- You are on a feature branch (`git switch -c feat/$ARGUMENTS` from a freshly fetched `gl_origin/main` if needed), never on `main`.

## 1. Implement

Invoke the `implementer` agent with the change name and the unchecked tasks from `tasks.md`, in small batches that each leave `bin/ci` green. Commit after each batch (English message, Co-Authored-By trailer as configured). Repeat until all tasks are ticked.

## 2. Review

Run the four reviewers **in parallel**, in one message, each on `git diff gl_origin/main...HEAD`:
`review-consistency`, `review-security`, `review-architecture`, `review-performance`.

Collect their findings. If any verdict is `CHANGES REQUESTED`, merge the findings into one fix list (drop duplicates, resolve contradictions with the architecture ADRs first) and pass it to `implementer`. Re-run only the reviewers that raised blockers or majors. Stop after 3 rounds and ask the user how to proceed.

## 3. Test

- Run `local-tester` for the change. Bugs it reports go back to `implementer` as a fix list.
- If the change touches a critical user path and `e2e/` exists, run `e2e-writer`. If E2E scaffolding is missing, tell the user instead of creating it.

## 4. PR

1. Run `bin/ci` yourself and confirm it passes.
2. Push with `git push -u gl_origin <branch>` and open a merge request with `glab mr create -R hesler/sztruksowa --source-branch <branch> --target-branch main --title "<title>" --description-file - --yes`. Title and body in English: what changed, link to the OpenSpec change, how it was verified, review summary. Use the `mattpocock-skills:pr` skill for the body.
3. Run `pr-babysitter` on the PR. If it returns `NOT READY`, pass its fix list to `implementer`, push, and repeat. A pipeline that is still running is `NOT READY`: wait with `glab ci status -R hesler/sztruksowa --branch <branch> --wait`, then run the babysitter again.

## 5. Finish

When `pr-babysitter` returns `READY TO MERGE`, report to the user (in Polish, in chat) with the PR link and a short summary. **Do not merge.** Merge only when the user explicitly says so. After the merge, suggest `openspec-archive-change`.

## Rules

- Everything written to the repo and to the remote is in English.
- If the user asks for GitHub, use the `origin` row of the Remotes table in `AGENTS.md`: push to `origin`, open the PR with `gh pr create`, and give reviewers and the babysitter that base branch and host.
- Never skip `bin/ci`, never bypass Packwerk or disable lint rules to get green.
- Reviewers and the babysitter are read-only; only `implementer` edits application code.
