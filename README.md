# Small Games Regex

A small mobile game (Godot) that teaches regex step by step. Private repo.

## Branches

| Branch | Purpose |
| --- | --- |
| `production` | Default. What ships. Only `testing` merges here. |
| `testing` | Integration testing. `features` merges here. |
| `features` | Integration branch. Agent branches merge here. |
| `agent-1`, `agent-2`, `agent-3` | One per parallel agent. Work here, never directly on the others. |

Flow: `agent-N` -> `features` -> `testing` -> `production`, each by pull request.

## Pipelines

- **CI** (`.github/workflows/ci.yml`): shared Godot pipeline from ci-templates (secrets scan, import/build check, lint, tests when configured, dependency audit). Settings in `.github/ci.config.yml`.
- **Claude review** (`.github/workflows/review.yml`, script in `.github/scripts/review.mjs`): a reviewer agent built on the Claude Agent SDK comments on every pull request. Needs the `ANTHROPIC_API_KEY` repo secret, otherwise it skips with a visible notice.
