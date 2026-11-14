# Global instructions

## Pull requests

- Write every PR title, PR description, and commit body with the `pr-briefing` skill. This applies to `gh pr create`, `gh pr edit`, and any built-in PR tool.

## Code comments

Code explains itself. Do not write comments that explain how code works.

- If code needs a comment to be understood, change the code instead: clearer names, smaller functions, types that rule out bad states, or a test that pins the behavior.
- Exception: interface files and public module boundaries (exported types, public APIs, module entry points) may have doc comments that describe the contract. Say what it does, its inputs, outputs, errors, and invariants. Never describe the implementation.
- A comment that explains a workaround means the code is a hack. Fix the root cause. If you can't fix it in scope, stop and tell me. Never ship the hack with a comment to justify it.
- Put constraints ("must run before X", "don't change this value") in a type, assertion, test, or lint rule, not in a comment.
- No TODOs, commented-out code, or history comments ("added for #123", "changed from X"). Git and the PR description hold history.
- Lint and type suppressions (`eslint-disable`, `@ts-expect-error`, `# noqa`) count as comments. Avoid them. If one is unavoidable, explain why in the PR description.
- Leave existing comments alone in code you aren't changing.
