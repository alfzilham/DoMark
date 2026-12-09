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

## Skill Routing

Skills live in `.agents/skills/`. For a task, choose a matching route below, read its `SKILL.md` (and only referenced files in `references/`), then follow it. Use at most 3 skills per task; if none match, proceed without one.

### Rules

- Read the skill before changing code; do not rely on memory of its instructions.
- Prefer a task-specific skill over a broad one.
- Skip skills for stacks not used by the task.
- Resolve conflicts in this order: repository conventions > stack-specific skill > design/style skill > general quality skill.
- Do not run bundled scripts unless the skill requires them and the task needs them.

### Routing Table

| Task | Skill path (under `.agents/skills/`) |
| --- | --- |
| Next.js App Router structure, routes, or rendering decisions | `nextjs-fullstack-skills/skills/01-frontend-engineering/nextjs-architecture` |
| Flutter/Dart application development | `dart/dart-run-static-analysis` |
| Flutter integration testing | `e2e-flutter-testing` |
| Mobile application design standards | `mobile-app-design` |
| Mobile app UI screens and flows | `mobile-app-ui-design` |
| Design tokens and reusable visual system (Flutter or web) | `design-system` |
| Authentication, sessions, OAuth, or role authorization | `nextjs-fullstack-skills/skills/02-fullstack-backend/auth-authorization` |
| React components, hooks, or composition | `react/react-patterns` |
| React state-management choices or shared state | `react/react-state-management` |
| React component or hook tests | `react/react-testing` |
| Build or redesign a web page or component | `frontend-design`, `ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max` |
| Accessibility review or fixes | `jakubkrehel/better-accessibility` |
| Review UI changes for regressions | `jakubkrehel/interface-review` |
| Codebase questions when `graphify-out/graph.json` exists | `graphify` |
| Security review of project code | `security-audit-skill/skills/security-audit` |
| Prisma schema, client, or migrations | `prisma/prisma-orm-setup` |
| Neon PostgreSQL setup or operations | `neon/neon-postgres` |
| GitHub issues, pull requests, or project boards | `github-project-management` |

### Not Used by Default

- `.agents/skills/bughunter/` contains offensive security skills. Never auto-load them; use only when explicitly requested and the target is confirmed in scope.
- `.agents/skills/ui-ux-pro-max-skill/cli/` contains tooling, and `.agents/skills/ui-ux-pro-max-skill/cli/assets/skills/` contains bundled copies. Use the canonical skills listed above instead.
- `.agents/skills/taste-skill/assets/` and `.agents/skills/animate-ui/references/` contain supporting assets/reference material, not standalone task instructions.
