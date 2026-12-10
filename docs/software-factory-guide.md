# Software Factory — How to use it

The "what do I type" guide. Terms and rules (Line, Station, Human Gate, Entry
triage) live in
[`catalog/global/docs/software-factory.md`](../catalog/global/docs/software-factory.md).

Works for any repo, GitHub or GitLab, and any tracker: GitHub/GitLab issues,
Jira, local markdown files, or ticket text pasted into the session.

## 1. Install — once per machine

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

Also needed: `git`, and `gh` or `glab` authenticated for the repo's host.
`docker` only when the repo's factory config uses a container (disposable
database, the app). Restart Claude Code after installing — skills load at
session start.

The list above is generated from the `factory` skill's `REQUIRES.md`, the same
file `/factory` checks on every run. If anything is missing, `/factory` stops
and prints the command.

Upgrading from an older setup: the installer never deletes, so `/factory`
lists leftover files (`spec-writer`, `ticket-splitter`, `pr-writer`,
`factory-line`) with the `rm` command for each.

## 2. Set up a repo — once per repo

Run `/factory` in the repo. Whatever is missing, it tells you:

| Missing | What happens |
|---|---|
| issue tracker / domain docs config | `Next: /setup-agent-skills` — pick the tracker (local markdown is fine, even if tickets arrive as pasted text) and the domain docs layout |
| factory config (`factory.md` beside `issue-tracker.md`) | `/factory` drafts it from the repo (scripts, CI, `.gitmodules`, migrations, compose files) and confirms each line with you: base branch, verify command, worktree setup, schema check, disposable database, how to run the app, what is off limits |

Commit the config on the base branch. Every Line reads it — nothing about the
repo is hardcoded in the skills.

## 3. Run a task

```text
/factory <task>
```

`<task>` is whatever you have:

| You have | Pass |
|---|---|
| GitHub/GitLab issue | its URL or number |
| Jira ticket (Atlassian MCP connected) | its key or URL |
| a markdown ticket in the repo | its path |
| nothing but text | paste it after `/factory` |

`/factory` reads the ticket, sizes it (S/M/L) and picks brownfield
(`/grill-with-docs`) or greenfield (`/grill-me`) grilling. It shows you the
route and waits. Once you confirm, it creates the worktree and branch off the
base branch, switches the session into it, saves the ticket to
`~/.claude/lines/<line>/ticket.md`, and ends with `Next: <command>`.

From there you type each step yourself. After any step, `/factory` with no
argument says where the Line stands and what comes next.

| Size | Route |
|---|---|
| **S** | `/implement` → `/pr` → `/verify-change` → hand over → merged + QA passed → `/retro` |
| **M** | `/grill-with-docs` (short) → `/to-spec` → `/to-tickets` → `/implement-spec` → `/pr` → `/verify-change` → hand over → merged + QA passed → `/retro` |
| **L** | as M, full grilling, several tickets |

`/verify-change` is your own check before colleagues spend time on it.
**Hand over** = mark the PR/MR ready for review (`gh pr ready` /
`glab mr update --ready`); `/factory` then moves the ticket to review.

### Human Gates — where you decide

| Gate | Where |
|---|---|
| route (size, grilling type) | `/factory` |
| every grilling answer, the test seams, the spec | `/grill-*`, `/to-spec` |
| ticket breakdown — check every `Schema: yes` | `/to-tickets` |
| review + QA of the PR/MR | you, on the PR/MR |
| verdict table on reviewer comments | `/address-review` |
| which Station changes to apply | `/retro` |

### What `/implement-spec` does without you

- runs one `implementer` per ready ticket, in parallel, each in its own worktree;
- never runs `Schema: yes` tickets at the same time; each adds one migration;
- after every merge, runs the config's verify command, plus the schema check after a schema merge;
- after the last merge, runs the **integration gate**: full verify → migrations apply/roll back/apply on the disposable database → `code-review` against the spec → `qa` pre-check. At most two fix rounds, then the Line stops;
- unattended it only commits locally: no push, no PR/MR, nothing the config lists as off limits (an `/agent-queue` session also pushes its own branch, opens the draft PR, and files a follow-up issue when it built only the issue's first step);
- writes implementation-detail ambiguities under `Assumptions:` in the ticket; a contradiction with the spec stops the Line.

### `/pr`

Pushes the branch and posts the description directly on the PR (GitHub) or
MR (GitLab) — creates a draft against the base branch, or updates the
existing one. No local `PR.md`.

## 4. When review or QA sends it back

A handed-over Line is **returned** when the PR/MR gets changes requested, or
the ticket lands in the state the factory config names under
`Ticket returned` (e.g. a `qa-rejected` label, Jira `Reopened`). `/factory`
checks every handed-over Line on each run and tells you:

```text
active ──/pr──▶ handed-over ──merged + QA passed──▶ /retro ──▶ done
                   │    ▲
          returned ▼    │ fix → push → /verify-change → hand over
                 returned
```

It claims the ticket back, writes what came back to the Line's
`findings.md` with its source and class, and adds the steps:

| What came back | Steps |
|---|---|
| reviewer comments on the PR/MR | `/address-review` → push → `/verify-change` → hand over |
| a bug from QA | `/implement <finding>` in the same worktree → `/pr` → `/verify-change` → hand over |
| a spec gap | you (or the ticket owner) decide and update the spec, then fix; too big → a new ticket |
| out of the ticket's scope | a new ticket; reply with its link |

A returned Line comes before any new one. Every return is a Station that
missed something before the hand-over, so the closing `/retro` starts there.

## 5. Reviewing a Line's PR/MR

Read the **Review Guide** in the description, in this order:

1. **Assumptions to check** — decisions nobody approved.
2. **QA pre-check** — the `qa` agent's table; FAIL/BLOCKED rows stay visible.
3. **Acceptance criterion → test** — `⚠️ none` means no test proves it.
4. **Read in this order** — domain change first, then the seam, then UI.

Give every finding one class: **code bug** (fix it), **spec gap** (stop,
decide, update the spec), **Station issue** (a Station let it through). Add
your own findings to `~/.claude/lines/<line>/findings.md`; the Stations add
theirs.

## 6. Feedback loop — `/retro`

`/retro` closes every Line. It reads the Line's ticket, spec, findings, QA
pre-check, PR/MR threads and every session that ran in the Line's worktree,
then proposes changes to the environment, worst first: a missing automated
check, a reviewer rule, a navigation pointer, a triage rule, a step in a
Station. What you apply goes into `~/.claude/factory-log.md`
(`→ Station changes`), and the Line is marked done.

`/factory` also sends you to `/retro factory` when the same Station misses the
same kind of finding in two Lines. Outside the factory, `/retro` still works
on a plain session.

## 7. Limits

- At most 2 active Lines and 2 finished Lines waiting for QA/review.
- One app running at a time for QA, from the Line's worktree.
- Stop signal: returned PRs/MRs rise, or you no longer understand the code you ship.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `no match for "<name>"` from the installer | the name isn't in the catalog (e.g. `pr-writer`, retired). Install with `factory` instead of a hand-made list. |
| `/factory` lists missing entries | run the printed `npx` command, restart Claude Code |
| a skill can't fetch the ticket (no MCP, no auth) | paste the ticket text after `/factory` |
| `/factory` doesn't know the next step | it marks steps from evidence (spec, tickets, commits, PR/MR); tell it what you did, or read `~/.claude/lines/<line>/line.md` |
| the schema check fails after a merge | two migrations raced the model snapshot; the implementer drops its own migration, takes the tip snapshot and regenerates |
| the Line stopped after two fix rounds | read the gate report — usually a spec gap; decide it, then rerun `/implement-spec` |
