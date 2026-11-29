# Factory requirements

Everything `/factory` and the Stations it routes to call. `catalog:build` turns the Catalog list into the `factory` install bundle and into the install sections of the README and the factory guide; `/factory` checks the same list on every run. Add an entry here when a Station starts calling something new.

## Catalog

- `factory` — the orchestrator: setup check, intake, triage, next command
- `software-factory` — terms and rules every Station follows
- `setup-agent-skills` — per-repo issue tracker and domain docs config
- `grilling` — the interview the grill skills run
- `grill-me` — greenfield grilling
- `grill-with-docs` — brownfield grilling, updates `CONTEXT.md` and ADRs as it goes
- `domain-modeling` — glossary and ADR format for `grill-with-docs`
- `to-spec` — conversation → spec on the tracker
- `to-tickets` — spec → vertical-slice tickets with blocking edges
- `implement` — S route: one change, test-first, reviewed
- `tdd` — red → green at the agreed seams
- `implement-spec` — M/L route: tickets in parallel worktrees, integration gate
- `implementer` — agent: one ticket per worktree
- `resolving-merge-conflicts` — implementer and merger conflicts
- `code-review` — Standards and Spec axes
- `review-spec` — agent: Spec axis
- `review-standards` — agent: Standards axis
- `qa` — agent: QA pre-check and manual QA support
- `pr` — push, open or update the PR/MR with its description
- `verify-change` — verify the pushed PR/MR against ticket, spec and the running app
- `address-review` — answer a reviewer's comments (GitHub or GitLab)
- `retro` — feed findings back into the Stations
- `writing-for-agents` — style guide `retro` writes Station changes with
- `design-patterns` — structure check before implementing
- `clean-code` — Standards axis baseline
- `git-workflow` — branch and PR/MR title conventions

## Tools

- `git`
- `gh` (GitHub remote) or `glab` (GitLab remote), authenticated — picked from `origin`
- `docker` — only when the repo's factory config names a container for the disposable database or the app

## Retired

Files older installs left behind; the installer never deletes, so `/factory` asks the developer to remove them:

- `~/.claude/agents/spec-writer.md`
- `~/.claude/agents/ticket-splitter.md`
- `~/.claude/agents/pr-writer.md`
- `~/.claude/bin/factory-line`
