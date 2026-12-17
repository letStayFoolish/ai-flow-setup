# Software Factory — Glossary & Rules

Applies to any repo, tracker (GitHub/GitLab issues, Jira, local markdown, pasted text) and host (GitHub, GitLab). Repo-specific values live in the repo's factory config, never here.

## Terms

- **Software Factory** — way of working where the developer designs and maintains the production line (skills, rules, tests) instead of hand-producing each part. Not a platform.
- **Line** — one task going from ticket to merged PR/MR that passed QA, in its own git worktree and branch. Several Lines run concurrently. State: `~/.claude/lines/<line>/` (`<line>` = branch name with `/` → `-`): `line.md` (size, route, ticked steps), `ticket.md`, `findings.md`, `qa-precheck.md`.
- **Station** — a standardized step, embodied as a skill or agent: `grill-with-docs`/`grill-me`, `to-spec`, `to-tickets`, `implement`/`implement-spec`, `code-review`, `qa`, `pr`, `verify-change`, `address-review`, `retro`.
- **Orchestrator** — `/factory`: checks setup, takes the task, sizes it, starts the Line, and names the next command. It never runs a Station; the developer types each one.
- **Automated Check** — feedback the agent uses to verify itself without a human (red/green tests, build, `code-review`).
- **Human Gate** — a point where work stops until the developer decides: route confirmed, spec approved, ticket breakdown approved, QA, review, push.
- **Factory config** — per-repo `factory.md` beside `issue-tracker.md` (default `docs/agents/`): base branch, verify command, worktree setup, schema check, disposable database, how to run the app, what is off limits unattended. Template: the `factory` skill's `FACTORY-CONFIG.md`.
- **Factory host** — the machine Lines run on; it needs everything in the `factory` skill's `REQUIRES.md`. Any other device is a console (e.g. Remote Control).

## Rules

- **Entry triage** — every task is sized before its first Station. **S**: one layer or a bug with a known cause, no schema change, no open domain question → `/implement`, no spec. **M**: one vertical slice, decisions mostly settled → short grilling, spec, one ticket, `/implement-spec`. **L**: several slices, a schema change across layers, or open domain questions → full grilling, several tickets. Brownfield → `/grill-with-docs`; greenfield → `/grill-me`. `/factory` proposes; the developer decides.
- **One command per step** — each Station is started by the developer typing its command; `/factory` (or the Station itself) ends with `Next: <command>`. No hidden chaining.
- **Schema ownership** — every ticket carries `Schema: yes|no` (`implement-spec` infers it when missing). Schema tickets form one `blocked by` chain and never run in parallel; each adds exactly one migration. Parallel migrations collide in the model snapshot.
- **Integration gate** — after the last merge, before the PR/MR: full verify, migrations applied/rolled back/re-applied on the config's disposable database, `code-review` against the spec, `qa` pre-check against the spec's acceptance criteria. At most two fix rounds; then the Line stops.
- **Green before commit** — a commit lands on a green run of the config's verify command, or of the targeted tests that cover the change. A suite that fails because the environment broke (Docker, ports, network) is still red: try the factory config's fallback (e.g. the disposable database), then either reach green or stop and record a `BLOCKED` row in `findings.md` with the failing check and its error.
- **Push + PR/MR** — the developer runs `/pr`: it pushes and opens a draft PR/MR on the repo's host with the description posted on it. No local `PR.md`.
- **Line states** — `active` → `handed-over` (PR/MR ready, colleagues review and QA test) ⇄ `returned` (changes requested, or the ticket is in the config's `Ticket returned` state) → `done` (merged, QA passed, `/retro` ran). `/verify-change` runs before every hand-over.
- **Ticket state** — the tracker follows the Line through the config's commands: `Claim ticket` when the Line starts or comes back, `Ticket in review` at every hand-over (an `/agent-queue` Line: when its draft PR opens). A claimed ticket is never started twice.
- **Returns** — a returned Line is fixed in its own worktree before any new Line starts. Every finding that came back goes to `findings.md` with its source (reviewer, QA) and class; each one is evidence that a Station missed it before the hand-over. A Line with returns always gets `/retro`, and its findings rank first there.
- **QA pre-check before human review** — the developer reviews a PR/MR that already runs. The `qa` pre-check doesn't replace the developer's QA Human Gate; it shortens it.
- **WIP limit** — max 2 active Lines and max 2 finished Lines waiting for QA/review, counted across `/factory` and `/agent-queue` (unattended, `Mode: unattended` in `line.md`) Lines together — one machine, one reviewer; no new Line starts while the QA queue is full. Raise only after measuring.
- **Unattended Lines** — `/agent-queue` runs S Lines, and M Lines whose spec and tickets already exist, without the developer typing each Station. Its Human Gates move to the edges: sizing at triage (`size:S|M|L` label; L never goes to the queue) and review of the draft PR. It still writes `line.md`, `findings.md` and the log row, and stops launching while a recurring **escaped** finding (one that got past the Line's own `code-review` and QA pre-check) waits for `/retro factory`.
- **Unattended ambiguity** — implementation detail: record under `Assumptions:` in the ticket and continue. Contradiction with spec or domain: stop the Line and ask.
- **Unattended permissions** — local commits and merges into the Line branch allowed. An `/agent-queue` session also pushes its own `feature/issue-<N>` branch, opens the draft PR, and files the follow-up issue when it built only the issue's first step; every other unattended run leaves push and PR/MR to the developer. Whatever the factory config lists as off limits stays untouched. Enforced via permission allowlist, not prompt.
- **Finding classes** — every review, QA or verify finding gets one: **code bug** (fix the code), **spec gap** (stop, decide, update the spec), **Station issue** (a Station let it through). Each goes to the Line's `findings.md`.
- **Feedback into stations** — through `/retro`: after every Line, and whenever the same Station misses the same kind of finding in 2+ Lines (`/retro factory`). Fix the code; fix the Station too.
- QA and code review stay human and serial — they are how the developer understands what was generated.
- **Control Room** — none: `/factory` with no Line lists open Lines; `git worktree list`.
- **Cross-Line conflicts** — no upfront check; resolved at merge into the base branch.
- **QA environment** — one app at a time, run from the Line's worktree per the factory config. Watch for test projects binding fixed ports during parallel Lines.

## Findings format

`~/.claude/lines/<line>/findings.md`, appended by `implement-spec`, `verify-change`, `address-review` and the developer's own review:

| Date | Source | Finding | Class | Station that missed it | → Change |
|---|---|---|---|---|---|

`→ Change` is filled by `/retro` with the file it changed, or stays empty.

## Pilot

Per Line log: findings (and how many became Station changes), returns from review and from QA, nights spent waiting on the developer.
Stop signal: returned PRs/MRs rise, or the developer no longer understands code they ship.

## Log

Rows live in `~/.claude/factory-log.md`, outside this catalog-managed file. `implement-spec` appends a row per Line, `address-review` one per PR/MR returned by a reviewer, `/retro` fills `→ Station changes`; the developer fills `MR returned` and nights waiting. Header:

| Date | Line | Size | Findings → Station that missed it | Fix rounds | → Station changes | MR returned | Returns (review / QA) | Nights waiting |
|---|---|---|---|---|---|---|---|---|
