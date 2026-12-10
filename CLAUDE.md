Source docs for generating other repos' `AGENTS.md`: the customization prompt is run in a target repo with the agent template pasted at its bottom. Every template line lands in each converted repo's always-loaded `AGENTS.md`; keep it lean.

- The generic workflow every generated `AGENTS.md` points to is the `land` skill. Its source is `skills/land/SKILL.md` in the `skills` repo; VexOS installs it from there and `just rebuild` links it into `~/.claude/skills` and `~/.agents/skills` for every agent.
- Current pair: highest-version `Claude customization prompt vX.Y.md` + `Claude engineer agent template vX.Y.md` in the root. Older versions live in `ver_archive/`.
- The prompt greps the template for exact phrases (the "check the template" paragraph, Step 13 `chk` lines, the target line range in Step 12). After any template wording change, run `scripts/check.sh` (also runs in CI).
- Version bump: copy the current pair into `ver_archive/`, `git mv` both to the new version, then update the prompt's title, "must be the vX.Y template", and "Prompt vX.Y, template vX.Y confirmed." lines.
