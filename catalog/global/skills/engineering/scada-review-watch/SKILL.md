---
name: scada-review-watch
description: Watch GitLab MRs where I am reviewer or assignee and run scada-review on each new or updated one, leaving GitLab draft notes for me to check and submit.
disable-model-invocation: true
argument-hint: "[poll seconds, default 1800]"
---

# scada-review-watch

Long-running session in the repo root. Counterpart to `mr-watch`: there I am the author, here I am the reviewer. Read-only on code — no worktree edits, no commits, no push. I own the review decision; you only prepare draft notes, and touch labels or Draft state only when I say so in step 5.

## 1. Arm the watch

Start a Monitor running `bash ~/.claude/skills/scada-review-watch/poll.sh ` from the repo root, `timeout_ms` 1800000, description `MRs awaiting my review`. Pass my arguments through verbatim. Event lines are `MR !<iid> <source_branch> <head_sha>` (step 2) and `SUBMITTED !<iid>` (step 5). On expiry, re-arm it. An `ERROR …` line breaks the watch: `PushNotification` it and stop until I fix it. Handle events one at a time; queue the rest.

The script dedupes on `iid + head_sha` in `~/.claude/state/scada-review-watch.seen`: a new push re-triggers, an unchanged MR does not. On an iid's first sighting it skips MRs where I already left a comment. Delete that file to reset.

It also checks every iid in `~/.claude/state/scada-review-watch.pending` each minute and emits `SUBMITTED` once that MR has no draft notes of mine left: I submitted the review (in GitLab or Rider) or deleted every draft. A closed or merged MR drops out silently.

Done when the monitor is armed; report one line and stay idle.

## 2. Review

1. `git fetch origin <branch>` and create a throwaway worktree `.claude/worktrees/review-<iid>` from `origin/<branch>` for reading code. Reuse nothing; never touch other worktrees.
2. Follow `~/.claude/skills/scada-review/REVIEW-FLOW.md` for MR `<iid>`, with these overrides:
   - Read every file it names (`SKILL.md`, `RULES.md`, `DOTNET-BEST-PRACTICES.md`) from `~/.claude/skills/scada-review/`, never from the repo's `.claude/skills/scada-review/`: that is the team copy and may lag.
   - **Step 2, no `IWS-*` in the title:** don't ask; run without the Spec axis and say so in the notification.
   - **Skip step 7 (confirmation).** The unpublished draft notes are the gate: post every finding as a draft note in step 8, 1:1, nothing filtered.
   - Never call `bulk_publish` or any endpoint that submits the review.
   - Sub-agents read code from the worktree path.

Done when every finding exists as a draft note on the MR (or there are no findings).

If the review fails before that, delete the line `<iid> <head_sha>` from `~/.claude/state/scada-review-watch.seen` so the next poll retries it, `PushNotification` "!<iid> review pao: <razlog>", and go to clean up.

## 3. Notify

`PushNotification` "!<iid> review spreman: <N> draft komentara (🔴<a> 🟠<b> 🟡<c>)". Show: MR web_url, the MR summary from `REVIEW-FLOW.md` step 6a, the findings table (axis, priority, `file:line`, one-line summary), ticket checklist verdicts, "what's done well". Tell me to check the diff, edit or delete drafts and submit in GitLab (or Rider). Do not wait for an answer: go straight to clean up and the next queued event.

If at least one draft note was posted, append `<iid>` to `~/.claude/state/scada-review-watch.pending`.

## 4. Clean up

`git worktree remove --force .claude/worktrees/review-<iid>`. Take the next queued event or return to idle.

## 5. After I submit

On `SUBMITTED !<iid>`: `PushNotification` "!<iid> review submitovan: label `review::changes-requested` i/ili Draft?" and ask in the session which of the two I want: label, Draft, both or neither. Do not block the queue: keep handling events and act when I answer.

Apply only what I chose, with `curl -sf -X PUT -H "PRIVATE-TOKEN: $GITLAB_TOKEN"` on `$API/merge_requests/<iid>` (`$API` as in scada-review's Setup; `glab`'s token is read-only):

- label: `--data-urlencode "add_labels=review::changes-requested"`;
- Draft: `--data-urlencode "title=Draft: <current title>"`, unless the title already starts with `Draft:`.

Report the resulting labels and title in one line.
