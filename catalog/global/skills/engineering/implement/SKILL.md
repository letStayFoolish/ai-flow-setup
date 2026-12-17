---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

Before writing code, run a one-paragraph **structure check** against `~/.claude/docs/design-patterns.md`: what varies in this work, what shape the codebase already uses for it, and whether every abstraction you are about to introduce is earned *today* — a second concrete implementation exists, or it crosses an architectural boundary. Cut whatever isn't. Skip this for mechanical or single-file changes.

Before writing the first test, invoke the `tdd` skill: its red rule decides whether a test counts as evidence. Work test-first at pre-agreed seams.

Run typechecking regularly, the tests of the files you touched and of the files that import them regularly (`vitest related <files>`, or the touched layer's test project), and the full test suite once at the end. Run the repo's format command first (the factory config's `Format command`, else its `format` script), so the full run checks formatted files. When `~/.claude/hooks/verify-changes.sh` exists, the full run is `~/.claude/hooks/verify-changes.sh --now` from the repo root: it holds the repo's verify lock and marks the tree green, so the Stop hook skips a second run.

Every file the spec or issue lists (its modules, its files involved) ends either changed by the diff or named in the PR body with the reason it stays as it is. A doc or sample that shows the output you changed is a file you change.

Commit to the current branch once the full suite and the check for every acceptance criterion have finished green, then use /code-review: it reads commits only.

Fix its findings and commit. A `qa` pre-check tests the worktree as it stands: dispatch it on a committed tree and keep the tree still until it returns. A fix that changes behaviour, whether it came from the review or from a late check, is unreviewed code: rerun the full suite, then /code-review with the last reviewed commit as the fixed point. At most two such rounds; findings still open → stop and report them.
