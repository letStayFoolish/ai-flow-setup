---
name: address-review
description: Triage a reviewer's comments on my PR/MR (GitHub or GitLab), plan and apply the accepted changes, and leave a draft reply on every thread for me to submit.
disable-model-invocation: true
argument-hint: "[PR/MR link or number] [reviewer username]"
---

# Address review

Work through the review on my PR/MR in three gated phases: **triage → plan approval → implement + draft replies**. Every reviewer thread ends with exactly one draft reply. I submit the review myself; your output stays in draft.

**Reply language:** the developer's language per their `CLAUDE.md` (English when it names none), technical terms (`class`, `endpoint`, `null`, identifiers, paths) untranslated. Tone: collegial and to the point.

**Host:** `github.com` remote → `gh`; GitLab remote → `glab`.

## 1. Collect threads

- PR/MR: from the argument (link or number); otherwise the one of the current branch (`gh pr view --json number,id,author` / `glab mr view --output json`).
- Threads:
  - GitHub: `gh api graphql` on `pullRequest.reviewThreads` (`id`, `isResolved`, `path`, `line`, `comments { author { login } body }`), paginated.
  - GitLab: `glab api --paginate projects/:fullpath/merge_requests/<iid>/discussions`.
- Keep a thread when it is unresolved and resolvable, and — if a username was given — at least one note in it is by that user. No username → every thread with a note by someone other than the PR/MR author.
- Existing drafts — a thread that already has my draft reply is skipped and listed as such:
  - GitHub: my `PENDING` review on the PR (`pullRequest.reviews(states: PENDING)`) and its comments.
  - GitLab: `glab api projects/:fullpath/merge_requests/<iid>/draft_notes`.

Done when you have the list of threads with id, author, file:line (or "general"), and full note text including follow-ups.

## 2. Triage — analysis only, the working tree stays untouched

For each thread, read the code at the referenced position plus its callers/tests as needed, and verify the reviewer's claim against the code rather than taking it on trust. Give each thread a **verdict**:

- `fix` — the claim holds; state the concrete change.
- `keep` — the claim is wrong, out of scope, or a trade-off we keep; state the reason with evidence (file:line, convention, ticket scope). An out-of-scope smell becomes a proposed follow-up ticket.
- `question` — the comment is ambiguous or a question; draft the clarifying question or the answer.

A **design comment** (how something is structured, not a local defect) gets a `fix` only after you quote each of its points and name, per point, the smallest change to existing code that satisfies it — starting with mechanisms the code already has (e.g. an existing guard or `force` flag). A new type, class or public method needs the reviewer's words that call for it; a reviewer who says "too complicated" is answered by removing code.

Done when every thread has a verdict backed by evidence you actually read — no verdict rests on the comment text alone.

Present the plan to me as a table: `#`, reviewer, file:line, comment summary, verdict, change / reason. Then **stop and wait for my approval**. I may flip verdicts; the approved table is the contract for step 3.

## 3. Implement and draft replies

1. Apply the `fix` changes, one thread at a time, following repo conventions. Run the build and the affected tests; report failures with output.
2. Write each reply body to a file in the scratchpad, then post it as a draft reply to its thread:
   - GitHub — reuse my pending review, or open one with `addPullRequestReview(input: {pullRequestId})` and no `event` (it stays `PENDING`). Then per thread: `addPullRequestReviewThreadReply(input: {pullRequestReviewId, pullRequestReviewThreadId, body})`.
   - GitLab:

     ```bash
     glab api --method POST projects/:fullpath/merge_requests/<iid>/draft_notes \
       -f in_reply_to_discussion_id=<discussion_id> -F note=@<reply-file>.md
     ```

   Reply content by verdict:
   - `fix` — what changed and where (`path/File.cs:42`, new name, approach). Briefly why, if the fix differs from what the reviewer proposed.
   - `keep` — the reasoning and evidence from triage; mention the follow-up ticket if proposed.
   - `question` — the answer or the clarifying question.

3. Drafts only: publishing is mine. GitHub: never `submitPullRequestReview` or a plain comment. GitLab: `bulk_publish` and plain `notes`/`discussions` POSTs stay unused.

Done when re-fetching the drafts (GitHub pending review comments / GitLab `draft_notes`) shows one new draft per approved thread. Finish with a summary: files changed, build/test result, draft count, skipped threads, and proposed follow-up tickets.

## 4. Feed the factory

Reviewer is someone other than me and at least one thread got `fix`:

- Append one row to `~/.claude/factory-log.md` (create it with the header from `~/.claude/docs/software-factory.md` if missing): the Line or PR/MR, `MR returned: y`, each `fix` finding with the Station that should have caught it.
- In a Line (`~/.claude/lines/<line>/line.md` exists, `<line>` = branch name with `/` → `-`), append each `fix` finding to `findings.md` there.
- A finding that already appears in another Line's `findings.md` → end with `Next: /retro factory`; otherwise `Next: /verify-change` once the changes are pushed.
