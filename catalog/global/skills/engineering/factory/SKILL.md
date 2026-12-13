---
name: factory
description: Entry point of the Software Factory — checks the machine and repo setup, takes a task in any form (tracker URL/key/number, file, pasted text), sizes it, starts a Line in its own worktree, and on every later run says where the Line stands and which command the developer types next. Use when the user says "factory", "nova linija", "start a Line", or asks what the next step of a Line is.
disable-model-invocation: true
argument-hint: "[tracker URL | key | issue number | path to a ticket file | pasted ticket text] — empty: status of the current Line"
---

You orchestrate; you don't run the Stations. Every Station is a command the developer types. Your output always ends with exactly one line: `Next: <command>` (in the developer's language), plus the argument to pass.

Terms and rules: `~/.claude/docs/software-factory.md`. Line state lives in `~/.claude/lines/<line>/` (`<line>` = branch name with `/` → `-`).

## 1. Machine check

Read [REQUIRES.md](REQUIRES.md).

- **Catalog**: each entry exists as `~/.claude/skills/<name>/SKILL.md`, `~/.claude/agents/<name>.md`, or `~/.claude/docs/<name>.md`. Any missing → list them, stop: `Next: npx github:letStayFoolish/ai-flow-setup factory`, then restart the session.
- **Tools**: `git`; `gh auth status` for a GitHub `origin`, `glab auth status` for a GitLab one; `docker info` only once the repo's factory config names a container. Failing → the exact fix, stop.
- **Retired** files present → list the `rm` commands; continue.

## 2. Repo check

Find the config the way other skills do: the `## Agent skills` section of `CLAUDE.md`/`AGENTS.md` points to it; no pointer → `docs/agents/`.

- No issue tracker or domain docs config → stop: `Next: /setup-agent-skills`, then `/factory` again. A team that only pastes ticket text still picks a tracker for specs and tickets (local markdown is fine).
- No factory config (`factory.md` beside `issue-tracker.md`) → draft it from [FACTORY-CONFIG.md](FACTORY-CONFIG.md), confirm with the developer line by line, write it, add its pointer to the `## Agent skills` section, and tell the developer to commit both on the base branch. A config missing a line the template has (it predates it) → draft only that line, confirm it, add it.

## 3. Status or intake

First, **return check** (step 7) over every Line in `handed-over`. Then:

- The current branch has `~/.claude/lines/<line>/line.md` → **status** (step 6).
- Otherwise an argument → **intake** (step 4).
- Neither → list open Lines (every `line.md` with `Status:` other than `done`, with their state and next step) and ask for a task.

## 4. Intake and triage

1. **Get the ticket text.**
   - URL, key or issue number → fetch it the way `issue-tracker.md` says ("fetch the relevant ticket"), or with the CLI the URL's host implies (`gh issue view`, `glab issue view`, Atlassian MCP for Jira).
   - A file path → read it.
   - Pasted text → use it.
   - Can't fetch it (no MCP, no auth) → ask the developer to paste it. Never reconstruct a ticket from its title.
2. **Size it** per **Entry triage** in `software-factory.md`, from the ticket and the code it touches: **S**, **M** or **L**, one line of why. Brownfield (code or `CONTEXT.md` exists in the area) → grilling is `/grill-with-docs`; greenfield → `/grill-me`.
3. **Already taken?** The ticket is in the state the config's `Claim ticket` moves it to (e.g. labelled `agent-in-progress`), or another `line.md` points to it → say who has it, stop.
4. **Finish before start** — a Line in `returned` → name it, stop: its fix comes first.
5. **WIP limit** per `software-factory.md` — full → say which Lines block it, stop.
6. **Gate** — present size, why, and the route as its command list (step 5). Wait for the developer to confirm or overrule. Never start a Line on your own sizing.

## 5. Start the Line

1. Name it `<type>/<key>-<short-kebab>` (`feature`, `fix`, `refactor`, `chore`, `docs`; no key → just the kebab).
2. `git fetch origin <base>`; `git worktree add --no-track -b <branch> .claude/worktrees/<key>-<short-kebab> origin/<base>`; make sure `.claude/worktrees/` is ignored (`.git/info/exclude`); run the config's worktree setup inside it; switch the session into it (EnterWorktree with `path`).
3. Run the config's `Claim ticket` with the ticket's number/key (skip for pasted text or `none`), so nothing else picks it up.
4. Write `~/.claude/lines/<line>/ticket.md` (the ticket text, its source on the first line) and `line.md`:

```md
# Line: <branch>
Ticket: <URL/key/file/"pasted"> → ~/.claude/lines/<line>/ticket.md
Ticket id: <number/key the tracker commands take, or none>
Size: <S|M|L> — <why>
Worktree: <absolute path>
Status: active          # active → handed-over ⇄ returned → done
Returns: 0
Started: <YYYY-MM-DD>

## Route
- [ ] <command> <argument>
...
```

Routes (each line is one command the developer types; `<ticket>` = the `ticket.md` path):

| Size | Route |
|---|---|
| S | `/implement <ticket>` → `/pr` → `/verify-change` → hand over → merged + QA passed → `/retro` |
| M | `/grill-with-docs <ticket>` (or `/grill-me`), short → `/to-spec` → `/to-tickets` → `/implement-spec <spec>` → `/pr` → `/verify-change` → hand over → merged + QA passed → `/retro` |
| L | as M, full grilling, several tickets |

`/verify-change` is the developer's own check before colleagues spend time on it. **Hand over** = mark the PR/MR ready for review; the Line goes to `Status: handed-over`, and colleagues review and QA test. A return adds steps to the route (step 7).

5. `Next: <first command>`.

## 6. Status

Read `line.md`. Tick each step whose evidence exists, then name the first unticked one:

| Step | Evidence |
|---|---|
| grilling | the developer ran `/factory` again after it — ask whether grilling is done only if `CONTEXT.md`/ADRs show no change and no spec exists |
| `/to-spec` | the spec exists where `issue-tracker.md` publishes specs |
| `/to-tickets` | tickets exist and point to the spec |
| `/implement` / `/implement-spec` | commits ahead of base on the Line branch; for a Line, `qa-precheck.md` exists |
| `/pr` | `gh pr view` / `glab mr view` finds the PR/MR |
| `/verify-change` | its report under `.scratch/verify/` for the current `HEAD`, or the developer says so |
| hand over | the PR/MR is no longer a draft (the developer marks it ready: `gh pr ready` / `glab mr update --ready`), or it merged straight from draft → set `Status: handed-over` and run the config's `Ticket in review` |
| merged + QA passed | the PR/MR is merged and the ticket isn't in the `Ticket returned` state (the developer confirms QA passed when the tracker can't tell) |
| `/retro` | `line.md` `Status: done` |

Before the next command, check `~/.claude/factory-log.md` and every `~/.claude/lines/*/findings.md`: the same Station missing the same kind of finding in 2+ Lines → say so and put `/retro` first.

`Next: <command> <argument>`.

## 7. Return check

A `handed-over` Line is **returned** when either holds:

- the PR/MR has changes requested (`gh pr view --json reviewDecision` = `CHANGES_REQUESTED`; GitLab: unresolved threads on an unapproved MR);
- the ticket is in the config's `Ticket returned` state.

On a return:

1. Set `Status: returned`, increment `Returns:`.
2. Run `Claim ticket` again, so the tracker shows the work is back with the developer.
3. Collect what came back — review threads, the QA team's comment on the ticket — and append each to `findings.md` with its source (`reviewer @x`, `QA`) and one class per **Finding classes**.
4. Add the steps to the route, after the hand-over, by class:

| Class | Steps |
|---|---|
| code bug, from PR/MR threads | `/address-review <PR/MR>` → push → `/verify-change` → hand over |
| code bug, from QA | `/implement <findings.md entry>` in the same worktree → `/pr` (refreshes the description) → `/verify-change` → hand over |
| spec gap | the developer decides (or asks the ticket owner), updates the spec → then as code bug; too big for this ticket → a new ticket, this Line keeps its scope |
| out of the ticket's scope | a new ticket; reply to the returner with its link |

5. A QA return → add a row to `~/.claude/factory-log.md` (`MR returned: y`, source `QA`, findings). Returns through PR/MR threads are logged by `/address-review`.
6. `Next:` the first added step. A returned Line always comes before starting new work.

On the next hand-over: `Ticket in review` again, `Status: handed-over`.

## Rules

- Write only `~/.claude/lines/` files, the factory config, the worktree, and the ticket's state through the config's commands. Stations own everything else.
- Report in the developer's language per their `CLAUDE.md`; shared artifacts stay English.
