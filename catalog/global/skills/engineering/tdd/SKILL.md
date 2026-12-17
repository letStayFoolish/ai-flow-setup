---
name: tdd
description: Test-driven development. Use when the user wants to build features or fix bugs test-first, mentions "red-green-refactor", or wants integration tests.
---

# Test-Driven Development

TDD is the red → green loop. This skill is the reference that makes that loop produce tests worth keeping: what a good test is, where tests go, the anti-patterns, and the rules of the loop. Every section applies on every cycle — consult them before and during the loop, not after.

When exploring the codebase, read `CONTEXT.md` (if it exists) so test names and interface vocabulary match the project's domain language, and respect ADRs in the area you're touching.

## What a good test is

Tests verify behavior through public interfaces, not implementation details. Code can change entirely; tests shouldn't. A good test reads like a specification — "user can checkout with valid cart" tells you exactly what capability exists — and survives refactors because it doesn't care about internal structure.

See [tests.md](tests.md) for examples and [mocking.md](mocking.md) for mocking guidelines.

## Seams — where tests go

A **seam** is the public boundary you test at: the interface where you observe behavior without reaching inside. Tests live at seams, never against internals.

**Test only at pre-agreed seams.** Before writing any test, write down the seams under test and confirm them with the user. No test is written at an unconfirmed seam. You can't test everything — agreeing the seams up front is how testing effort lands on the critical paths and complex logic instead of every edge case.

Ask: "What's the public interface, and which seams should we test?"

In an unattended run nobody answers: write the seams under `Assumptions:` in the ticket and continue — the PR's Review Guide carries them to the owner.

When the shape of that interface is itself in question — how deep the module is, where the seam belongs, what the interface should expose — use the `/codebase-design` skill for the vocabulary. It is the shared source of the module, interface, depth, seam, adapter, leverage and locality terms, and it is a reference to consult, not a session to run.

## Anti-patterns

- **Implementation-coupled** — mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks when you refactor but behavior hasn't changed.
- **Tautological** — the assertion recomputes the expected value the way the code does (`expect(add(a, b)).toBe(a + b)`, a snapshot derived by hand the same way, a constant asserted equal to itself), so it passes by construction and can never disagree with the code. Expected values must come from an independent source of truth — a known-good literal, a worked example, the spec.
- **Horizontal slicing** — writing all tests first, then all implementation. Bulk tests verify _imagined_ behavior: you test the _shape_ of things rather than user-facing behavior, the tests go insensitive to real changes, and you commit to test structure before understanding the implementation. Work in **vertical slices** instead — one test → one implementation → repeat, each test a **tracer bullet** that responds to what the last cycle taught you.

## Rules of the loop

- **Red before green.** Write the test first, run it, and watch it go _red_ for the expected reason; then write only enough code to pass it. A test never seen red is not evidence. The red comes from the test as committed, against unchanged production code; for a race or timing bug, force the overlap through a test seam (a decorator or interceptor the test swaps in), never a temporary edit to production code. Don't anticipate future tests or add speculative features. A compile error is not red: when the test names a member that doesn't exist yet, add it with a default value first, then watch the assertion fail.
- **Fixtures differ from every fallback.** Pin a rule with fixture values that differ from every value the code could read instead: an entity default, a fallback the code takes when nothing is set (no signed-in user, rate 1), a hard-coded literal, a request value, a sibling field of the same type. If the expected value equals one of them, code reading that one passes the test too. A mutation check swaps in each of them, the sibling included.
- **One name per test value.** A value the test sets up and then asserts gets one name (a constant or a local), used in both places; an expected value taken from the spec's worked example is written as that example's arithmetic over the named values (`amountInEur * rateToRsd`), not as its result.
- **Every named thing asserted.** An acceptance criterion is met when a test asserts it, and it counts item by item: every field of a request or response contract, every place in the output it names (a report section, a screen region) gets its own positive assertion. A `NotContain` on a wrong value covers none of them.
- **One slice at a time.** One seam, one test, one minimal implementation per cycle.
- **Outside in.** When a change crosses layers, the first test sits at the outermost seam the spec names (the endpoint, the response contract): it goes red on the missing field, and the inner layers' cycles turn it green. A contract test written after an inner layer is green has never been red.
- **Guards in a refactor.** A test that pins behaviour the refactor keeps is a _guard_: it cannot go red before the change. Run it against the base commit before touching production code, so green there proves it pins today's behaviour. The red evidence comes from the new module's seam (a default-valued stub, then the assertion fails). The PR names the guards separately from the red tests and only claims a guard passed on the base if that run happened.
- **Refactoring is not part of the loop.** It belongs to the review stage (see the `code-review` skill), not the red → green implementation cycle.
