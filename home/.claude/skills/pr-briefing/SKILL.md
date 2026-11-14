---
name: pr-briefing
description: "Write a PR title, description, and commit bodies as a one-minute briefing for a reviewer who has the diff. Use when opening or editing a PR, writing a squash commit, or when asked to 'write the PR description'."
---

# PR briefing

The PR body is a one-minute briefing, not a lab notebook. The reader has the diff. Tell them what the diff cannot: why the change exists, what it leaves out, what it could break, and how you proved it works.

Adapted from pstack's Opening a PR playbook (cursor/plugins, `pstack/skills/poteto-mode/playbooks/opening-a-pr.md`).

## Before you write

1. Read the full diff against the base branch, not your memory of the session.
2. Collect the proof: the commands you ran and what they printed. A claim with no run behind it is not verification. Say "not verified" instead.
3. Find the one fact the change is safe because of (for example, "the new branch only runs when the flag is on"). It goes in Blast radius.

## Title

Conventional Commits: `type(scope): subject`, no trailing period. Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `perf`. The subject is short and imperative, and names a real symbol when one carries the change: `fix(auth): refresh token in useSession before expiry`.

## Body

Use `##` headings in this order. Drop a section that has nothing to say, except Scope. Keep the whole body under about 40 lines, because it becomes the squash commit body.

- `## Why`: the problem and the approach, in 1 to 3 short sentences. No SHAs, no rebase history, no "based on main".
- `## What changed`: 1 to 3 short bullets. Name a real symbol or path only when it carries the change. For a rename or retarget, name both sides.
- `## Scope`: always present. 1 to 3 short items on what the PR covers and what it leaves out on purpose (a follow-up, a known gap). No file-by-file list.
- `## Tradeoffs`: only the rejected alternatives a reviewer would otherwise ask about. Skip it when there was no real choice.
- `## Blast radius`: 1 to 2 sentences on who or what the change touches, and why that is safe or risky. If main is red, state the cost of leaving it red.
- `## Verification`: 1 to 3 bullets. Each is a real command or run path and its outcome. For perf, one number with its unit, `before → after`, and a link to the rest.

After the sections, attach screenshots or videos only when they prove a claim. Put long material (full logs, decision logs, metric tables, file-by-file checklists, agent transcripts) in a linked artifact or a collapsed `<details>` block, never in the body.

## Sentences

- Write for a tired engineer on the first read. Short sentences. One thought each.
- Use the real symbol, file, flag, or command name. Don't invent jargon.
- Use the plain word: "use", not "leverage". "Is", not "serves as".
- Say who does what: "the worker retries", not "retries are performed".
- No filler ("in order to", "it is important to note"), no hedging stacks, no em dashes, no emoji, no bold lead-ins, no "This PR...".
- Every count or claim must be true at the commit that lands it.

## Example

```markdown
fix(billing): skip proration for zero-amount plan changes

## Why
Downgrading to the free plan created a $0 invoice and emailed the customer. We now skip proration when the new plan costs nothing.

## What changed
- `prorateChange` returns early when `newPlan.amount === 0`.
- Added a test for free-plan downgrades.

## Scope
- Covers plan downgrades only. Cancellations already skip proration.
- Does not clean up existing $0 invoices. Follow-up: #812.

## Blast radius
Only plan changes to a zero-amount plan take the new path. Paid-to-paid changes run the same code as before.

## Verification
- `pnpm test billing/prorate` passes, including the new case.
- Downgraded a staging account to Free. No invoice or email was created.
```

## Commit bodies

Each commit should land on its own and tell part of the story in order. The body says why, and does not restate the subject.
