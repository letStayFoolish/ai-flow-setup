# ai-flow-setup

Pull your Claude Code AI-flow — global `CLAUDE.md`, rules, skills, and
commands — into any machine or project, without a manual copy-paste ritual
and without clobbering work you already have in place.

```bash
# Browse the catalog interactively
npx github:letStayFoolish/ai-flow-setup

# Or install specific skills/rules/docs directly by name — no prompts
npx github:letStayFoolish/ai-flow-setup grilling code-review
```

## What it does

1. **No args** → lets you pick which rules, skills, and docs to pull from an
   interactive multiselect, grouped by scope (`global` → `~/.claude/...`,
   `project` → `./...`) and type.
2. **Args given** → installs exactly those catalog entries by name, no
   prompts. A name is either a skill's name (`grilling`), a rule/doc's
   filename without extension (`clean-code`), or — if that's ambiguous
   across scopes — the entry's full id as reported in the error (e.g.
   `global:CLAUDE.md`).
3. **Never silently overwrites.** For any destination file that already
   exists and differs from the incoming version, it shows a unified diff and
   asks:
   - **Keep existing** — do nothing
   - **Overwrite** — replace with the incoming version
   - **Merge** — append only the incoming lines missing from the existing file
   - **Skip** — leave it for later

Files that don't exist yet are created directly; files that are byte-identical
are left alone and reported as unchanged.

Global skills install by copying into `~/.claude/skills` by default. Pass
`--mode symlink-global` (symlink to a centrally-updatable copy) or
`--mode project-local` (install into `./.claude/skills` instead) to change
that.

## Example

```
$ npx github:letStayFoolish/ai-flow-setup grilling
┌  ai-flow-setup
│
●  Global setup found at /Users/you/.claude
│
◆  created /Users/you/.claude/skills/grilling/SKILL.md
│
└  Done.
```

## Your own machines: link instead of copy

On a machine where you maintain this catalog, make the checkout the single
source of truth instead of installing copies:

```bash
git pull
./scripts/link-local.sh
```

Every catalog skill (global and project scope), agent, and doc becomes a
symlink into `catalog/` — under `~/.claude/` and, for skills, also
`~/.agents/skills/` (Codex and other agents). Retired skills and anything a
link replaces move to `~/.claude/backups/link-local-<timestamp>/`; delete it
once everything works. Re-run after every pull that adds or retires an entry.
`~/.claude/CLAUDE.md` is left alone — merge it by hand or via the CLI.

## Learn the flow

[`docs/ai-coding-guide.pdf`](./docs/ai-coding-guide.pdf) walks through the
7-step AI-coding flow these skills and rules are built around, and how to use
them day to day. Read it before your first `npx github:letStayFoolish/ai-flow-setup`
run if the skill names above don't mean anything yet.

## Software Factory

Run tasks as Lines — each in its own git worktree, sized first, with the
developer typing every step and deciding at every gate. Works with any repo,
GitHub or GitLab, and any tracker (GitHub/GitLab issues, Jira, local
markdown files, or ticket text pasted into the session).

- How to use it: [`docs/software-factory-guide.md`](./docs/software-factory-guide.md)
- Terms and rules: [`catalog/global/docs/software-factory.md`](./catalog/global/docs/software-factory.md)

### Install on the factory host

<!-- BUNDLE:factory:START -->
```bash
npx github:letStayFoolish/ai-flow-setup factory
```

Installs:

| Entry | Why |
| --- | --- |
| `factory` | the orchestrator: setup check, intake, triage, next command |
| `software-factory` | terms and rules every Station follows |
| `setup-agent-skills` | per-repo issue tracker and domain docs config |
| `grilling` | the interview the grill skills run |
| `grill-me` | greenfield grilling |
| `grill-with-docs` | brownfield grilling, updates `CONTEXT.md` and ADRs as it goes |
| `domain-modeling` | glossary and ADR format for `grill-with-docs` |
| `to-spec` | conversation → spec on the tracker |
| `to-tickets` | spec → vertical-slice tickets with blocking edges |
| `implement` | S route: one change, test-first, reviewed |
| `tdd` | red → green at the agreed seams |
| `implement-spec` | M/L route: tickets in parallel worktrees, integration gate |
| `implementer` | agent: one ticket per worktree |
| `resolving-merge-conflicts` | implementer and merger conflicts |
| `code-review` | Standards and Spec axes |
| `review-spec` | agent: Spec axis |
| `review-standards` | agent: Standards axis |
| `qa` | agent: QA pre-check and manual QA support |
| `pr` | push, open or update the PR/MR with its description |
| `verify-change` | verify the pushed PR/MR against ticket, spec and the running app |
| `address-review` | answer a reviewer's comments (GitHub or GitLab) |
| `retro` | feed findings back into the Stations |
| `writing-for-agents` | style guide `retro` writes Station changes with |
| `design-patterns` | structure check before implementing |
| `clean-code` | Standards axis baseline |
| `git-workflow` | branch and PR/MR title conventions |
<!-- BUNDLE:factory:END -->

Plus `git`, and `gh` or `glab` authenticated for the repo's host. `/factory`
checks all of it on every run and prints the command for anything missing.

## Catalog contents

See `catalog/global/` (installs under `~/.claude/`) and `catalog/project/`
(installs into the current project). Some skills are reused from
[mattpocock/skills](https://www.skills.sh/mattpocock/skills) rather than
original to this repo — see [`ATTRIBUTION.md`](./ATTRIBUTION.md) for the
full list and license.

## Contributing / maintaining the catalog

See [`CONTRIBUTING.md`](./CONTRIBUTING.md) for how to add, remove, or update
a skill or `.md` file, and how the `catalog:build` step ties it all together.

## License

MIT for this repo's own code and content. Reused third-party skills keep
their original license — see [`ATTRIBUTION.md`](./ATTRIBUTION.md).
