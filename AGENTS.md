# AGENTS.md
**instructions** — source docs (customization prompt + agent template) for generating other repos' `AGENTS.md`, with check scripts. Languages: Markdown, Bash. Frameworks: none. Package manager(s): none.

## Commands

Build:
- None — nothing to build

Test:
- bash scripts/check.sh

Preflight (final gate): None — run Build and Test commands as the gate
Fast verify (also run by the Stop hook): bash scripts/check.sh

## Repository

- Key directories:
  - Root: the current prompt + template pair
  - `ver_archive/`: older versions
  - `scripts/`: `check.sh` (prompt/template agreement) and `test-guard.sh` (runs the guard hook from the prompt against a throwaway repo)
- Architecture: the customization prompt is run in a target repo with the agent template pasted at its bottom; it writes that repo's `AGENTS.md`, `CLAUDE.md`, settings, hooks, and subagents.
- Constraints:
  - Tools: `scripts/check.sh` needs git and jq or python3
  - CI: GitHub Actions free tier: `check.yml` runs `scripts/check.sh` on every push and pull request; `gitlab-mirror.yml` force-mirrors every push to `main` to GitLab (`VictoryTek/copilot-instructions`)

### Project-specific rules

Every template line lands in each converted repo's always-loaded `AGENTS.md`; keep it lean.

- The generic workflow every generated `AGENTS.md` points to is the `land` skill. Its source is `skills/land/SKILL.md` in the `skills` repo; VexOS installs it from there and `just rebuild` links it into `~/.claude/skills` and `~/.agents/skills` for every agent.
- Current pair: highest-version `Claude customization prompt vX.Y.md` + `Claude engineer agent template vX.Y.md` in the root. Older versions live in `ver_archive/`.
- The prompt greps the template for exact phrases (the "check the template" paragraph, Step 13 `chk` lines, the target line range in Step 12). After any template wording change, run `scripts/check.sh` (also runs in CI).
- Version bump: copy the current pair into `ver_archive/`, `git mv` both to the new version, then update the prompt's title, "must be the vX.Y template", and "Prompt vX.Y, template vX.Y confirmed." lines.

## Forbidden commands

Never run these. Settings block them where possible.

None identified

## How to work

State the task's tier in one line before starting. If it fits two, use the larger.

- **Tier 1 — ask or explore** (questions, reading code, anything that changes no files): just answer.
- **Tier 2 — standard change** (bug fix, small feature, config or docs change, tests; a few files, no new dependency, no change to a public interface, schema, or build/CI config).
- **Tier 3 — major change** (new dependency; many files or modules; public interface, schema, or migration; security-sensitive code; build, CI, or deploy config; hard to reverse): plan mode, and **wait for approval** before editing.

For Tier 2 and 3, and whenever a workflow skill runs, load the `land` skill before the first edit: it holds the steps, the git and GitHub rules, review, merging, and commit text. If it is not installed, say so and stop at an open pull request. The user can ask for more or less process ("just do it", "full process"); forbidden commands, verification, review, and the merge rules still apply.

The git guard hook is for accidents: add no rules or parsing to it for contrived bypasses.

Merge policy: ask before merging, then merge when the `land` skill's merge rules hold. To make a human click merge instead, change this line to "Merge policy: stop at an open pull request."
