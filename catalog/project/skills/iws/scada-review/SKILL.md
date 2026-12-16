---
name: scada-review
description: Personal GitLab MR review for inViewWebScada, scoped to the diff. Run `review <mr>` to check a merge request across three parallel axes — team Standards (RULES.md), C#/.NET Best Practices, and Jira Spec conformance; run `sync-rules` to pull new reviewer comments off GitLab and propose additions to RULES.md.
disable-model-invocation: true
---

# scada-review

Personal reviewer for `inViewWebScada` GitLab MRs. Two branches — pick one from the argument:

- `sync-rules` → follow [`RULES-SYNC.md`](RULES-SYNC.md)
- anything else (MR number or URL, or nothing) → follow [`REVIEW-FLOW.md`](REVIEW-FLOW.md), which reviews the diff along **three parallel axes** — Standards, Best Practices, Spec (see below)

Both branches read [`RULES.md`](RULES.md) — the living reference of this team's real review patterns, seeded from `robert.sabo0`'s GitLab comments, extended by `sync-rules` which also mines comments from `mapatovic`. Edit only this `RULES.md`.

## Setup (both branches)

Credentials are edited in exactly one place — the `env` block of `~/.claude/settings.local.json`.

It holds `GITLAB_URL`, `GITLAB_TOKEN` (needs `api` scope: draft notes are writes), `JIRA_URL`, `JIRA_EMAIL`, `JIRA_TOKEN`. Derive the project base once per run:

```bash
API="$GITLAB_URL/api/v4/projects/inVIEW%2FinViewWebScada"
```

If any var is empty, stop and tell the user which one — don't guess or fall back to a hardcoded value. To rotate a token: edit only `~/.claude/settings.local.json`.

All GitLab calls: `curl -sf -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "$API/..."`. All Jira calls: `curl -sf -u "$JIRA_EMAIL:$JIRA_TOKEN" "$JIRA_URL/rest/api/3/issue/<ID>"`. Pipe every response through `jq` — never eyeball raw JSON.

## The three axes

`REVIEW-FLOW.md` runs one sub-agent per axis, in parallel, so no axis pollutes another's context:

| Axis | Question it answers | Sources (this axis owns them — no other axis reads them) |
|---|---|---|
| **Standards** | Does the diff follow this repo's and this team's actual enforced conventions? | [`RULES.md`](RULES.md) (highest priority — this team's real, evidence-backed conventions) + `~/.claude/docs/coding-standards.md`, `ef-core.md`, `api-guidelines.md`, `clean-code.md`, `testing-strategy.md`, `security.md`, `git-workflow.md` + repo-root `CLAUDE.md` (Kafka topics, Redis layout, custom IoC, monolith vs microservices). Where `RULES.md` contradicts one of these (e.g. `DateTime.Now` over `UtcNow`), `RULES.md` wins. |
| **Best Practices** | Does the diff follow modern C#/.NET, EF Core, SOLID, and design-pattern practice, independent of this repo's own conventions? | [`DOTNET-BEST-PRACTICES.md`](DOTNET-BEST-PRACTICES.md) only — this sub-agent never sees `RULES.md`. Runs **no matter what**, even when Standards has nothing to say. Overlap with Standards is expected and fine — `REVIEW-FLOW.md` step 6 merges same-line duplicates when it aggregates; don't try to prevent overlap here. |
| **Spec** | Does the diff faithfully implement the originating Jira ticket? | The Jira ticket fetched in `REVIEW-FLOW.md` step 2 — nothing else. |

Find the repo root with `git rev-parse --show-toplevel` from inside the working tree — never hardcode a machine-specific path, since this skill runs from different checkouts on different machines.

## Diff scope

Every finding must trace to a line the MR actually touches (a `+` line, or a `-`/context line the diff hunk includes). Pre-existing violations sitting outside the diff are never findings — call them a **carry-over**: name the pattern once, propose the better shape, and mark it explicitly non-blocking. Never ask the author to fix code the ticket didn't send them into. This rule binds all three axes equally.
