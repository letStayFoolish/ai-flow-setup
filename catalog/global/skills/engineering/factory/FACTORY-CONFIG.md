# Factory config template

Per-repo file, next to `issue-tracker.md` (default `docs/agents/factory.md`). Draft it from what the repo already has — `package.json`/build scripts, the CI workflow, `.gitmodules`, a migrations folder, a `run`-style skill, `docker-compose*.yml`, the tracker's labels or workflow states (`triage-labels.md`, `gh label list`, Jira transitions) — then confirm each line with the developer. Write `none` for a line that doesn't apply; never leave a `<...>`.

```md
# Factory config

- Base branch: <branch Lines start from and PRs/MRs target, e.g. `develop`>
- Verify command: <one command that runs build, lint and every test project, e.g. `npm run verify`>
- Format command: <one command that rewrites the files a branch touches into the shape lint checks, e.g. `npm run format`; or none>
- Worktree setup: <commands a fresh worktree needs, e.g. `npm ci`, `git submodule update --init <paths>`; or none>
- Schema check: <command proving the migration chain is linear, e.g. `dotnet ef migrations has-pending-model-changes`; or none>
- Disposable database: <how to start a throwaway DB for migration apply/rollback/apply, e.g. `docker run --rm -d -p 55432:5432 postgres:16`; or none>
- Run the app: <how QA starts the app from a worktree — a command or a skill name; or none>
- Off limits unattended: <shared resources no agent may touch, e.g. stage DB, message brokers; or none>
- Claim ticket: <command run when a Line starts, `<ticket>` = its number/key, e.g. `gh issue edit <ticket> --remove-label ready-for-agent --add-label agent-in-progress`; or none>
- Ticket in review: <command run when the developer hands the PR/MR over to review and QA, e.g. `gh issue edit <ticket> --remove-label agent-in-progress --add-label agent-review`; or none>
- Ticket returned: <how to see that review or QA sent the ticket back, besides changes requested on the PR/MR — e.g. label `qa-rejected`, Jira status `Reopened`; or none>
```
