# AGENTS.md
**[PROJECT_NAME]** — [PROJECT_TYPE]. Languages: [LANGUAGES]. Frameworks: [FRAMEWORKS]. Package manager(s): [PACKAGE_MANAGERS].

## Commands

Build:
- [BUILD_COMMAND_1]
- [BUILD_COMMAND_2]

Test:
- [TEST_COMMAND_1]
- [TEST_COMMAND_2]

Preflight (final gate): [PREFLIGHT_COMMAND]
Fast verify (also run by the Stop hook): [VERIFY_COMMAND]

## Repository

- Key directories:
  - [KEY_DIRECTORY_1]
  - [KEY_DIRECTORY_2]
- Architecture: [ARCHITECTURE_PATTERN]
- Constraints:
  - [CONSTRAINT_1]
  - [CONSTRAINT_2]

### Project-specific rules

<!-- Repo-specific rules, conventions, or gotchas carried over from an existing instructions file, in the original author's words. Remove this section if there are none. -->
[PROJECT_SPECIFIC_RULES]

## Forbidden commands

Never run these. Settings block them where possible.

<!-- Commands that are structurally unsafe for this project on any machine: they exhaust resources, need hardware that is not present, apply changes to a live system, or have destructive side effects. -->
- [FORBIDDEN_COMMAND_1] — reason: [WHY_FORBIDDEN]. Use instead: [SAFE_ALTERNATIVE]
- [FORBIDDEN_COMMAND_2] — reason: [WHY_FORBIDDEN]. Use instead: [SAFE_ALTERNATIVE]

> If no project-specific forbidden commands apply, replace the lines above with "None identified".

## How to work

State the task's tier in one line before starting. If it fits two, use the larger.

- **Tier 1 — ask or explore** (questions, reading code, anything that changes no files): just answer.
- **Tier 2 — standard change** (bug fix, small feature, config or docs change, tests; a few files, no new dependency, no change to a public interface, schema, or build/CI config).
- **Tier 3 — major change** (new dependency; many files or modules; public interface, schema, or migration; security-sensitive code; build, CI, or deploy config; hard to reverse): plan mode, and **wait for approval** before editing.

For Tier 2 and 3, and whenever a workflow skill runs, load the `land` skill before the first edit: it holds the steps, the git and GitHub rules, review, merging, and commit text. If it is not installed, say so and stop at an open pull request. The user can ask for more or less process ("just do it", "full process"); forbidden commands, verification, review, and the merge rules still apply.

The git guard hook is for accidents: add no rules or parsing to it for contrived bypasses.

Merge policy: ask before merging, then merge when the `land` skill's merge rules hold. To make a human click merge instead, change this line to "Merge policy: stop at an open pull request."
