---
name: retro
description: "Conduct a retrospective on a coding session or a finished Software Factory Line, and feed what went wrong back into the agent's environment."
disable-model-invocation: true
argument-hint: "[session | Line branch | 'factory' for recurring findings across Lines] — default: the current Line, else the current session"
---

The user has asked for a **retrospective**. You are suggesting improvements to the coding agent's **environment** to improve future runs.

## Modes

- **Session** — a plain coding session, no factory. Sources: that session's log.
- **Line** — the current branch (or the branch passed) has `~/.claude/lines/<line>/line.md` (`<line>` = branch name with `/` → `-`). Sources: everything in that directory plus every session that ran in the Line's worktree.
- **Factory** — argument `factory`, or `/factory` sent you here because a finding recurs. Sources: `~/.claude/factory-log.md` and every `~/.claude/lines/*/findings.md`.

## Steps

1. Call the Skill tool with `writing-for-agents` for the writing style guide.

2. Read the primary sources for the mode.
   - **Session**: the session the user specifies; default the current one. This may mean searching session logs on this machine.
   - **Line**:
     - `line.md` (size, route, which steps ran), `ticket.md`, the spec and tickets it points to.
     - `findings.md` (each finding with its class and the Station that missed it) and `qa-precheck.md`.
     - The Line's row in `~/.claude/factory-log.md`.
     - Every session log of the Line's worktree, subagent transcripts included: Claude Code stores them under `~/.claude/projects/` in the directory named after the worktree's absolute path. That directory is missing (the repo moved, the worktree was renamed) → find the logs by the branch name: `grep -l '<branch>' ~/.claude/projects/*/*.jsonl`.
     - The PR/MR and its review threads (`gh pr view --comments` / `glab mr view --comments`).
   - Returns (Line mode): `Returns:` in `line.md` above 0 → every finding whose source is a reviewer or QA ranks first. For each, ask which Station before the hand-over should have stopped it — `qa` pre-check, `code-review`, `verify-change`, `tdd`, grilling — and what it lacked.
   - **Factory**: group the rows and findings by the Station that missed them. A group with 2+ Lines is a **recurring finding** and outranks everything else.

3. Look for candidates for improvement in these categories.

- **Stations** (Line and Factory modes): for every finding classed `Station issue`, and every `code bug` a later Station caught, name the Station that should have caught it and what it lacked: a rule, a check, a step, a pointer. Map it onto the categories below; a Station that runs the wrong step or in the wrong order is a change to that skill. _Use when_ a finding reached review, QA or a reviewer instead of being stopped earlier.
- **Triage**: was the size right? Signs it wasn't: an S that grew a migration or a spec question, an L whose grilling had nothing to ask, more than two fix rounds at the integration gate. The fix is the Entry triage rule in `~/.claude/docs/software-factory.md` or the repo's factory config. _Use when_ the route didn't fit the work.
- **Navigation**: how easy was it for the agent to find the right files? Are there hidden dependencies between files? Would a **navigation pointer** make it easier? _Use when_ the session took a long time to find a piece of information.
- **Automated checks**: are there automated checks that could catch errors the agent made? Linting, typing, tests, filesystem linters? Read the repo's own check command first (its `package.json`/build-tool `lint`/`check` scripts, its CI workflow, the verify command in its factory config), so a check that already exists but sits unwired or silently broken is the finding, not a reinvention. A repo with no **guardrail** (no pre-commit hook and no CI job running its lint/typecheck/test command) is itself a finding: an un-linted repo is a standing missed opportunity, not a neutral default. _Use when_ the agent made a mistake an automated check could have caught, or the repo has no guardrail at all.
- **Coding standards**: should the **reviewer agent** be given a new rule to enforce? Should an existing rule be removed or clarified? Classify the violation first: a **mechanical** one (a fixed syntactic pattern, a banned API, an import shape, a file-location rule) gets a deterministic check, full stop: a custom rule in the repo's own linter, a new pre-commit hook, or a new CI job, whichever the repo's language and existing guardrail make cheapest. Default to building the check over writing the rule. Reserve `CODING_STANDARDS.md` for genuine **judgement calls** (cross-file consistency, "matches the surrounding style," anything no guardrail could ever substitute for). _Use when_ the reviewer agent failed to catch a mistake.
- **Global AGENTS.md**: are there any steering instructions that should be moved to coding standards (or automated checks) instead? _Use when_ the AGENTS.md file is particularly large - in the repo OR the user's global scope.
- **Tool economy**: did the agent make expensive tool calls that could be streamlined? Is there any custom tooling (CLI's, MCP's) that is particularly token-inefficient? _Use when_ the agent made an expensive tool call.
- **No-ops**: look for instructions in steering files that don't modify the agent's behavior. _Use when_ the steering files are large and unwieldy.
- **Information access**: look for opportunities to increase the agent's access to information. Teeing dev server logs, readonly access to third-party services. A QA pre-check row that is BLOCKED or NOT RUN is a candidate here. _Use when_ a crucial piece of information was not available to the agent.

4. Present these candidates to the user, in order of severity (recurring findings first). Each candidate names the file it changes.

5. **Line and Factory modes** — after the user picks which candidates to apply and they land:
   - Fill the Line's `→ Station changes` column in `~/.claude/factory-log.md` with each applied change (file + one line); the Line has no row yet (an S route never writes one) → append it first from `line.md` and `findings.md`. A finding left without a change stays listed, so the next Factory retro sees it recur.
   - Mark each finding the change addresses in `findings.md` as `→ <file>`.
   - An applied change filed as an issue names its places and a verification that lists exactly those places when run at filing: a grep matches the shape the places share, not a name other code also uses (a type every caller constructs), and the list is that grep's output.
   - Line mode, PR/MR merged and QA passed: set `Status: done` in `line.md` and offer to remove the Line's worktree (`git worktree remove <path>`). A Line still `handed-over` or `returned` keeps its status — a mid-Line retro is fine, and the closing one still follows.

## Reference

### Implementation vs Review

Remember that all work goes through two stages: implementation and review. The implementation agent has the most **context pressure**. They are responsible for exploration, writing code, and debugging failures.

The review agent has the least context pressure - it receives a diff, so no exploration needed. It often does not need to write code or debug.

This means that the review agent should be responsible for imposing coding standards, not the implementation agent.

### Files

You have access to several files in the repo:

- `CLAUDE.md`/`AGENTS.md`: these files are pushed to the context window of any agent working in this repo. They should be used incredibly sparingly, usually only for **navigation pointers** to other files.
- `CODING_STANDARDS.md`: this file is read during review, not implementation. Add **navigation pointers** to docs folders if the standards file gets more than 1,000 lines long.
- Docs: use docs as references files, pointed to by other files. Look for existing docs before writing new ones.
- Skills: use skills for docs (since their description goes into the agent's context window), or for user-invoked commands. Follow the advice in the `writing-for-agents` skill.
- Factory (Line and Factory modes): the Station skills under `~/.claude/skills/`, the agents under `~/.claude/agents/`, the rules in `~/.claude/docs/software-factory.md`, and the repo's factory config (`factory.md` beside `issue-tracker.md`). A change to a global Station affects every repo; prefer the repo's own files when the cause is repo-specific.
