## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.

## Git Guidelines

Use concise imperative subjects, optionally scoped, such as `fix(schedule): handle empty weeks`. Pull requests should explain the user-visible change, summarize implementation choices, link related issues, and include screenshots for UI changes. Note required environment or migration steps and report the checks you ran.

- Work directly in the project root; do not use a separate worktree.
- Start every branch from the latest `main`. Before treating a PR as merged, confirm it with `gh pr list --state all`.
- Commit per batch, not per file: group related files (code, tests, docs) into one commit per logical batch. Aim for roughly 2 to 5 commits per PR. Never commit file by file.
- Create as many focused issues as are appropriate for the work covered by each pull request, and link them from the PR (`Closes #N`).
- Write multi-line issue and PR bodies to a temporary file and pass it with `--body-file`; do not pass multi-line text through `--body`.
- After opening a PR, review its code. Mark each review item complete and submit the review once all items have been checked.
- Merge the PR after the review is complete.
- After every five PRs are successfully merged into `main`, create a release tag for the project version.
  - Count merged PRs per repository since the last release.
  - Raise the patch number on each release up to 9, then raise the minor number (`v1.0.9`, then `v1.1.0`).
  - Never publish a debug APK. A release APK must be signed with the release keystore, which is kept outside the repository and never committed.
- Every commit made by Claude Code must end with this trailer:
  Co-authored-by: Claude <noreply@anthropic.com>
