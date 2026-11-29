# Software Factory — How to use it

A hands-on guide. The rules and terms (Line, Station, Human Gate) live in
[`catalog/global/docs/software-factory.md`](../catalog/global/docs/software-factory.md);
this page is the "what do I type" version.

## 1. Install on the factory host

```bash
npx github:letStayFoolish/ai-flow-setup \
  software-factory factory-line \
  spec-writer ticket-splitter implementer qa review-responder \
  review-spec review-standards \
  implement-spec implement pr verify-change \
  grilling grill-with-docs to-spec to-tickets tdd code-review domain-modeling
ln -sf ~/.claude/bin/factory-line ~/.local/bin/factory-line   # once per machine
```

Names are catalog entries: an agent or doc by filename (`spec-writer`,
`software-factory`), a skill by its name (`implement-spec`). An unknown name
aborts the whole run with `no match for "<name>"`. Skills you already manage
with the `skills` CLI (the mattpocock ones) can be left out of the list.

The installer never deletes. After an upgrade, remove what the catalog
dropped by hand:

```bash
rm -f ~/.claude/agents/pr-writer.md   # replaced by the pr skill
```

Prerequisites on the host: `docker` (daemon running, for Testcontainers and
the disposable migration DB), `dotnet-ef`, `glab` (GitLab) or `gh` (GitHub),
authenticated.

## 2. Pick the route — size the task first

| Size | What it is | Route |
|---|---|---|
| **S** | one layer, or a bug with a known cause; no schema change; no open domain question | `/implement` → `tdd` → `code-review` → `/pr` |
| **M** | one vertical slice, decisions mostly settled | short grilling → spec → one ticket → `/implement-spec` |
| **L** | several slices, a schema change across layers, or open domain questions | full Line (below) |

You don't need to size it yourself: `spec-writer` does it as its first step
and tells you when the task is S. You can overrule it.

## 3. Run a Line (M/L)

```bash
factory-line feature IWS-1234-alarm-ack-timeout
```

Creates the worktree `.claude/worktrees/IWS-1234-alarm-ack-timeout` on
`feature/IWS-1234-alarm-ack-timeout` off `origin/develop` and starts
`spec-writer` on the Jira key, which fetches the ticket through the Atlassian
MCP. Running the same command again reopens a session in the existing
worktree.

No Atlassian MCP / Jira API token? Paste the ticket into a file and pass it
as a third argument — `spec-writer` uses that text instead of Jira:

```bash
factory-line feature IWS-1234-alarm-ack-timeout ~/tickets/IWS-1234.md
```

The same works without `factory-line`:
`claude --agent spec-writer "IWS-1234 $(cat ~/tickets/IWS-1234.md)"`.

Then, in that worktree:

| Step | You type | Human Gate — what you decide |
|---|---|---|
| 1. Grill + spec | (started by `factory-line`) or `claude --agent spec-writer IWS-1234` | answer the questions; approve the test seams and the spec |
| 2. Tickets | `claude --agent ticket-splitter <spec>` | approve the breakdown — check every `Schema: yes` ticket |
| 3. Build | `/implement-spec <spec>` | none until the end — it can run unattended (overnight) |
| 4. Open the MR | `/pr` | — |
| 5. Review + QA | read the MR (see below) | approve, or send findings back |
| 6. After push | `/verify-change` | spec met, exercised live |
| 7. Reviewer comments | `claude --agent review-responder <MR>` | approve the verdict table |

`spec-writer`, `ticket-splitter` and `review-responder` are **agents**, not
skills: start them with `claude --agent <name>` so the whole session is that
agent and talks to you directly. `/name` is only for skills.

### What `/implement-spec` does without you

- one `implementer` per ready ticket, in parallel, each in its own worktree;
- `Schema: yes` tickets never run at the same time — each adds exactly one
  migration;
- after every merge: verify on the integration tip (and the migration chain
  after a schema merge);
- **Integration gate** after the last merge: full verify → migrations apply,
  roll back, re-apply on a throwaway DB → `code-review` against the spec →
  `qa` pre-check. At most two fix rounds, then the Line stops and waits for you;
- unattended it only commits and merges locally — never pushes, never opens
  an MR, never touches the stage DB, Kafka or Redis;
- an implementation-detail ambiguity is written under `Assumptions:` in the
  ticket; a contradiction with the spec or domain stops the Line.

### `/pr`

Pushes the branch (if missing or behind), then posts the description
directly on the MR/PR — creates a draft against `develop` or updates the
existing one. No local `PR.md`.

## 4. Reviewing a Line's MR

Read the **Review Guide** section of the MR description, in this order:

1. **Assumptions to check** — decisions nobody approved. Read these first.
2. **QA pre-check** — the `qa` agent's table; FAIL/BLOCKED rows stay visible.
   It shortens your QA, it doesn't replace it.
3. **Acceptance criterion → test** — `⚠️ none` means a criterion with no test.
4. **Read in this order** — domain change first, then the seam, then UI.

Classify every finding you make:

| Class | Means | Action |
|---|---|---|
| code bug | the code is wrong, the spec is right | fix it |
| spec gap | the spec didn't decide it | stop, decide, update the spec |
| Station issue | a skill/rule let it through | fix it, and log it |

## 5. Feedback loop

`~/.claude/factory-log.md` gets one row per Line (from `implement-spec`) and
per MR returned by a reviewer (from `review-responder`). You fill in
`MR returned` and `Nights waiting`.

When the same finding shows up twice, change the Station that missed it — the
skill, `REVIEW-RULES.md`, `CLAUDE.md` or the coding standards — not just the
code. Then add the change to the `→ Station changes` column.

## 6. Limits

- At most 2 active Lines and 2 finished Lines waiting for QA/review. Full QA
  queue → no new Line.
- One monolith running at a time for QA, from the Line's worktree.
- Stop signal for the pilot: returned MRs rise, or you no longer understand
  the code you ship.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `no match for "<name>"` | name is not in the catalog (e.g. `pr-writer`, removed). Drop it from the list. |
| an old agent still shows up | the installer doesn't delete — `rm` the file under `~/.claude/agents/` |
| `spec-writer` can't reach Jira | pass the ticket text as a file: `factory-line <type> <name> <ticket-file>` |
| `/spec-writer` does nothing | it's an agent: `claude --agent spec-writer` |
| `has-pending-model-changes` fails after a merge | two migrations raced the model snapshot; the implementer drops its own migration, takes the tip snapshot and regenerates |
| Line stopped after two fix rounds | read the gate report; usually a spec gap — decide it, then rerun `/implement-spec` |
