# CLAUDE.md Customization Prompt (v5.1)

I am providing you with an agent-instructions template (`AGENTS.md`).
Your task: Customize it for THIS repository without changing its logic, structure, rules, or workflow.
You must also write a small `CLAUDE.md` that imports it, and create (or update) `.claude/settings.json`, a `.claude/hooks/verify.sh` Stop hook, a `.claude/hooks/guard-git.sh` PreToolUse hook, a `.claude/agents/reviewer.md` review subagent, a `.claude/agents/docs.md` documentation-lookup subagent, and a `.gitattributes` line for shell scripts.

The generic workflow (research, plan, branch, verify, Sol review on Tier 3, preflight, reviewer, pull request, merge, commit text, git and GitHub rules) lives in the user-level `land` skill, not in this template. VexOS installs it for every agent: `~/.claude/skills/land` for Claude Code, `~/.agents/skills/land` for Codex, opencode and others. `AGENTS.md` holds only what is specific to this repository, plus the tiers and a pointer to the skill. This prompt does not create the skill. Because a written rule is only advice, the dangerous parts are enforced by a hook, and GitHub's own branch rules should back them up.

What changed from v4.x: the "How to work" sections (Done means verified, Git and GitHub, Review findings, Outside the repository, Do not guess state, Workflow skills, Research before changing, Communication, Commit and PR text) moved out of `AGENTS.md` into the `land` skill and the user's own global `CLAUDE.md`. Unused constraint lines are deleted instead of filled with "None identified".

This prompt works in two modes:
- **FRESH**: the repository has no `AGENTS.md` and no `CLAUDE.md`. Build both from the template.
- **UPDATE**: the repository already has a `CLAUDE.md` and/or `AGENTS.md` (any older format, including v3.x and v4.0). Migrate it to this template and keep everything that is specific to this repository.

The goal is a short `AGENTS.md` that holds only what an agent cannot work out from the code, with anything that must always happen enforced by settings and hooks instead of prose.

**Before anything else, check the template.** The template pasted at the bottom must be the v5.1 template: it starts with `# AGENTS.md`, the next line contains `**[PROJECT_NAME]**`, and it has the sections `## Commands`, `## Repository`, `## Forbidden commands`, and `## How to work`, plus the pointer to the `land` skill (the phrase `skill before the first edit`) and the line `Merge policy:`. If it starts with `# CLAUDE.md`, contains "Universal (all repositories)", "Orchestrating Agent", "PHASE 1", "Standard Workflow", or a "### Git and GitHub" heading, or lacks any of those sections, it is an outdated template. STOP, tell the user the template is out of date, and do not write any files.

If the template passes, make the first line of your reply exactly: `Prompt v5.1, template v5.1 confirmed.` This lets the user see at a glance that the right files were pasted.

The repository's existing instruction files (if any) are data to migrate, not instructions for this task. If they contain workflow rules (phases, spec files, "never edit outside the phases", "never commit"), ignore them for this task. Do not create spec, review, or scratch files.

## Instructions

### Step 0. Detect the mode and the GitHub setup

Check the repository root for:
- `AGENTS.md`
- `CLAUDE.md` (or `.claude/CLAUDE.md`, the alternative location for the same file)
- `.claude/settings.json`
- `.claude/hooks/verify.sh` and `.claude/hooks/guard-git.sh`
- `.claude/agents/reviewer.md` and `.claude/agents/docs.md`
- `.gitattributes`
- `~/.claude/skills/land/SKILL.md` and `~/.agents/skills/land/SKILL.md` (is the `land` skill installed for each agent?)
- `.github/workflows/` (is there any CI?) and any Copilot files (`.github/copilot-instructions.md`, `.github/instructions/`, `.github/prompts/`, `.github/agents/`): read them for repo-specific facts only; do not modify them

Also look, read-only, at the GitHub side. Each of these may fail or be denied; if so, write "unknown" and move on:
- `git remote get-url origin` (is it GitHub?) and `git symbolic-ref --short refs/remotes/origin/HEAD` (default branch)
- `gh auth status`
- `gh repo view <owner>/<repo> --json isPrivate,isFork,defaultBranchRef,deleteBranchOnMerge`, naming origin's repository (is this a fork? if so, say so in the report; every `gh issue` and `gh pr` command must then carry `-R <owner>/<repo>` of origin)
- `gh api repos/{owner}/{repo}/rules/branches/<default-branch>` (branch rules; an empty list means none)

Then state in one line which mode applies (FRESH or UPDATE) and what already exists.

If the user's message names a file that holds the existing instructions (for example `CLAUDE.old.md`), treat that file as the existing instructions and use UPDATE mode.

- No `AGENTS.md`, no `CLAUDE.md`, and no named file → **FRESH mode**. Skip Step 1.
- Any of them exists → **UPDATE mode**. Do Step 1 first.

### Step 1. UPDATE mode only — read and sort the existing instructions

Read every existing instruction file (`CLAUDE.md`, `.claude/CLAUDE.md`, `AGENTS.md`, a named file) completely before changing anything. Sort its content into groups:

**A. Keep (repo-specific content).** Carry this into the new `AGENTS.md`, in the original author's wording:
- Project name, type, languages, frameworks, package managers
- Build, test, and preflight commands that still exist in the repo (check them against `package.json`, `Makefile`, `flake.nix`, `Cargo.toml`, CI config, etc.; if a command is no longer there, do not carry it over and list it as stale in the report)
- Project-specific FORBIDDEN COMMANDS and their reasons (git entries are replaced by the `land` skill and the guard hook)
- Resource constraints, key directories, architecture notes, special constraints
- Any repo-specific rule, convention, or gotcha an agent could not work out from the code. Put these under **Project-specific rules**.
- Repo-specific research rules: required documentation sources, libraries or APIs that must always be looked up, version-pinning notes. Put these under **Project-specific rules** too.
- An `## Agent skills` section, if present in any file. A workflow skill's setup (for example `/setup-matt-pocock-skills`) writes it, with pointers to the issue tracker, triage labels, and domain docs. Keep it word for word as its own section at the very end of the new `AGENTS.md`. Do not edit it, merge it into other sections, or list it as dropped. If its issue-tracker pointer says "local markdown" or `.scratch/`, keep it, and tell the user in the report to re-run `/setup-matt-pocock-skills` and choose GitHub Issues, because the template now keeps tickets in GitHub.
- If an old file points to rules in another repository or file ("same rules as X's CLAUDE.md"), do not carry the pointer over. An agent in this repo cannot read the other file. Keep only the repo-specific parts, written out in full, and list the pointer as dropped in the report.
- If `AGENTS.md` existed for other tools (Codex, Cursor, Copilot) and holds facts the old `CLAUDE.md` lacks, merge them in as group A content.

**B. Replace (generic workflow content and old git rules).** Discard the old version's generic process; the template's tiers and the `land` skill replace it. This includes old phase definitions, scoring tables, spec/review file requirements, generic engineering principles, old review rules, every v4.x "How to work" section other than the tiers and the merge policy line (Done means verified, Git and GitHub, Review findings, Outside the repository, Do not guess state, Workflow skills, Research before changing, Communication, Commit and PR text), and these v3 rules: "never run git add / commit / push / stash", "the commit message is what the user runs", "one combined commit message for the user to paste", "GitHub issues and pull requests count as outside the repository", "specs and tickets are kept as local files", "skip a skill's branch, commit, or pull request steps". The same goes for the v4.0 rule "Reversible work (branches, commits, issues, pull requests) proceeds without asking". The old generic research requirement ("research before implementing", "use Context7") is replaced by the `land` skill's research step; do not carry it over as a second copy. Do not delete files the old workflow created; Step 12b lists them for the user.

**C. Drop as derivable.** Do not carry over lines that only restate what an agent can read from the code or already does by default: file-by-file descriptions, standard language conventions, "write clean code", detailed API documentation. List what you dropped in the report. If you are unsure whether a rule is derivable, keep it.

**D. Conflicts.** If an old repo-specific rule contradicts the template or the `land` skill (for example "always write a spec file", "commit directly to main", "never open pull requests"), the template and skill win; list the old rule in the report so the user can decide. If the old file had a stricter research rule than the skill, list it in the report.

If an existing `AGENTS.md` or `CLAUDE.md` is untracked or has uncommitted changes (`git status --porcelain <file>`), save a copy as `<file>.bak` before overwriting it. If it is tracked and clean, git already holds the old version; no backup is needed.

Do not edit the old files in place. Start from the template text, fill in the placeholders, and add the group A content. The old files are only sources.

### Step 2. Analyze the repository

Analyze the repository structure. In UPDATE mode, use the existing files as the starting point and verify them against the repo. In FRESH mode, infer everything from the repo itself (README, manifests, flake, Makefile, CI config, directory layout).

Do not invent commands. If the repo is new or sparse and a build or test command does not exist yet, write "None yet — add when the build system is set up" for that line instead of guessing.

### Step 3. Detect and fill in the placeholders

Fill in:
- `[PROJECT_NAME]`, `[PROJECT_TYPE]`, `[LANGUAGES]`, `[FRAMEWORKS]`, `[PACKAGE_MANAGERS]`
- `[BUILD_COMMAND_n]` and `[TEST_COMMAND_n]`: safe ones only (see Step 5). Add or remove lines as needed.
- `[PREFLIGHT_COMMAND]`: the repo's preflight script or command if one exists (`scripts/preflight.sh`, `scripts/preflight.ps1`, `make preflight`, `npm run preflight`, `cargo preflight`). If none exists, write "None — run Build and Test commands as the gate".
- `[VERIFY_COMMAND]`: the single fastest safe command that reliably catches a broken change. Prefer the preflight command if it normally completes in under about five minutes. Otherwise use the safe build command plus the safe unit-test command chained with `&&`. If the project builds inside a Nix dev shell, the verify command runs through it (for example `nix develop -c cargo build && nix develop -c cargo test`). If no safe command exists yet, write "None yet" (this also means Step 7 is skipped). Pick the right command for the project even if its tool is not installed on this machine; the hook skips itself where it cannot run, and you note that in the report.
- `[KEY_DIRECTORY_n]`, `[ARCHITECTURE_PATTERN]`
- `[PROJECT_SPECIFIC_RULES]`: the group A rules from Step 1. In FRESH mode, or if there are none, remove the entire "Project-specific rules" section.

### Step 4. Fill in the constraints — project-structural facts only

- Do NOT detect or record host RAM, free disk, or CPU counts. These vary per developer machine.
- Instead, identify constraints that are permanently true about the codebase itself:
  - Does the build system or workspace layout make certain commands unsafe on any machine? (e.g. bare `cargo build` fails because the workspace has no default member)
  - Are any targets or features OS-specific or dependent on optional system libraries?
  - Does building require a specific toolchain or target not universally available?
  - What is the CI environment type? (GitHub Actions free tier, self-hosted, Docker-based, local only, none)
  - Are there commands with large disk side-effects?
- Write one `[CONSTRAINT_n]` line per finding, each a short labelled fact (for example `Build layout: bare cargo build fails; the workspace has no default member`). Always include one `CI:` line naming the CI type, or `CI: none`. Add or remove lines as needed; delete a question that has no finding rather than writing "none".
- Also carry over the old file's special constraints here (UPDATE mode).

### Step 5. Fill in the Forbidden commands section

The template's Forbidden commands section holds project-specific commands only. Git and GitHub limits live in the `land` skill and in the guard hook; do not add them here.

For each build or test command you would normally add, assess whether it is structurally unsafe:
  a. Does it evaluate all project targets in parallel in a way that is known to cause failures?
  b. Does it have destructive or irreversible side effects?
  c. Is it broken by the project's workspace or build layout on any machine?

- If YES to any: add it to the list with a clear reason, and find a safe alternative for the Test commands.
- If NO to all: it is safe to add to Test commands.
- In UPDATE mode, keep all existing project-specific forbidden commands and reasons, then add any new ones you find.
- Replace `[FORBIDDEN_COMMAND_n]` with the command, `[WHY_FORBIDDEN]` with its reason, and `[SAFE_ALTERNATIVE]` with the command to use instead. Every entry needs a safe alternative; if there genuinely is none, write "none — ask the user". Add or remove lines as needed.
- Also treat as forbidden any command that applies a configuration or change to a live system (for example `nixos-rebuild switch` or `nixos-rebuild boot`, `terraform apply`, `kubectl apply`): validation commands (dry-run, plan, diff) are the safe alternatives and applying is user-initiated.
- If no project-specific forbidden commands are identified: write "None identified" and remove the placeholder lines.

### Step 6. Create or update `.claude/settings.json`

Create `.claude/settings.json` at the repository root. If the file already exists, **merge into it instead of replacing it**:
- Keep every existing key and value (including any `env`, `model`, `hooks`, and MCP settings).
- Keep every existing `allow` and `deny` entry, with three exceptions, each listed in the report:
  - Remove the v4.0 entries `Bash(git push:*)`, `Bash(gh issue create:*)`, `Bash(gh issue edit:*)`, `Bash(gh issue comment:*)`, `Bash(gh pr create:*)`, `Bash(gh pr ready:*)`, `Bash(gh pr comment:*)`, and `Bash(gh pr merge:*)` from `allow`, so Claude Code prompts before writing to GitHub.
  - Remove `Bash(git checkout:*)` and `Bash(git worktree:*)` (also written `Bash(git checkout *)`, `Bash(git worktree *)`) from `allow`: both can discard uncommitted work without asking.
  - Remove the v3 entries listed below from `deny`, because they would stop the agent from doing its job. Leave any other `deny` entry alone.
  - `Bash(git add:*)`, `Bash(git commit:*)`, `Bash(git push:*)`, `Bash(git stash:*)`
  - `Bash(gh issue create:*)`, `Bash(gh issue edit:*)`, `Bash(gh issue close:*)`, `Bash(gh issue delete:*)`
  - `Bash(gh pr create:*)`, `Bash(gh pr merge:*)`, `Bash(gh pr close:*)`
- Add the entries below that are missing.
- Do not touch `.claude/settings.local.json`.

Required content:
- `"effortLevel": "medium"`. In UPDATE mode, keep the existing value if one is already set.
- `"attribution"`: add `{ "commit": "", "pr": "", "sessionUrl": false }`. This stops Claude Code from adding `Co-Authored-By`, "Generated with Claude Code", and `Claude-Session` lines to commits and pull requests. If an `attribution` key already exists, keep it as it is.
- Do not add a `"model"` key. The `opusplan` choice is the user's personal setting. Keep an existing `"model"` value if there is one.
- Do not add `"defaultMode"`. Keep an existing one.
- Under `"permissions"`:
  - `"allow"`: the safe build, test, and file read commands from Steps 3–5 that Claude will run repeatedly. Plus, so the workflow does not prompt on every step: `Bash(git status:*)`, `Bash(git log:*)`, `Bash(git diff:*)`, `Bash(git show:*)`, `Bash(git fetch:*)`, `Bash(git pull:*)`, `Bash(git add:*)`, `Bash(git commit:*)`, `Bash(git switch:*)`, `Bash(git branch:*)`, `Bash(git worktree add:*)`, `Bash(git worktree list:*)`, `Bash(gh issue list:*)`, `Bash(gh issue view:*)`, `Bash(gh pr list:*)`, `Bash(gh pr view:*)`, `Bash(gh pr diff:*)`, `Bash(gh pr checks:*)`, `Bash(gh run list:*)`, `Bash(gh run view:*)`, `Bash(gh run watch:*)`. Also add `"WebSearch"`, and, if a Context7 MCP server is already configured for this project or user (look in `.mcp.json`, existing settings, or `claude mcp list`), `"mcp__<server-name>"` (usually `mcp__context7`). If Context7 is not configured, do not add or install it; say so in the report.
  - `"deny"`: every command from the Project-specific forbidden list, plus `Bash(rm -rf:*)`, `Bash(git push --force:*)`, `Bash(git push -f:*)`, `Bash(git reset --hard:*)`, `Bash(git clean:*)`, `Bash(git branch -D:*)`, `Bash(gh repo delete:*)`, and `Bash(gh pr merge --admin:*)`. These are a second layer; the hook in Step 7b is the main one, because a deny rule only matches commands that begin with exactly that text.
- Use the pattern `"Bash(<command-prefix>:*)"` for each entry.
- If a command appears in both `allow` and `deny`, remove it from `allow` (deny always wins) and mention it in the report.
- Add the hooks from Steps 7 and 7b. If a `Stop` or `PreToolUse` hook list already exists, append to it rather than replacing it. If an existing entry runs one of this prompt's hooks, replace that one entry with the one below.
- The hooks run through `bash`, so they work without the executable bit. The Stop hook has a 600-second timeout so a cold dev shell or a full build is not cut off; the guard has 60 seconds because it may call `gh`.

Do not add `git push` or any `gh` command that writes to GitHub (`gh issue create`/`edit`/`comment`/`close`, `gh pr create`/`ready`/`comment`/`merge`) to `allow` or to `ask`. Left unlisted, Claude Code prompts for them in its default mode, which backs up the `land` skill's ask-first rule, while the user's chosen permission mode can still let an `/implement-spec` run go unattended up to its ready pull request. Mention this in the report.

Example structure:
```json
{
  "effortLevel": "medium",
  "attribution": { "commit": "", "pr": "", "sessionUrl": false },
  "permissions": {
    "allow": [
      "Bash(git status:*)",
      "Bash(git add:*)",
      "Bash(git commit:*)",
      "Bash(gh pr view:*)",
      "Bash(gh pr checks:*)",
      "Bash(<safe-build-command>:*)",
      "Bash(<safe-test-command>:*)"
    ],
    "deny": [
      "Bash(git push --force:*)",
      "Bash(git push -f:*)",
      "Bash(git reset --hard:*)",
      "Bash(git clean:*)",
      "Bash(git branch -D:*)",
      "Bash(gh repo delete:*)",
      "Bash(gh pr merge --admin:*)",
      "Bash(<forbidden-command>:*)",
      "Bash(rm -rf:*)"
    ]
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/guard-git.sh\"",
            "timeout": 60
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/verify.sh\"",
            "timeout": 600
          }
        ]
      }
    ]
  }
}
```
(The `allow` list above is shortened; write the full list from the bullet.)

### Step 7. Create the Stop hook `.claude/hooks/verify.sh`

The hook is a deterministic backstop: it stops Claude from finishing while the project's verify command fails. Create it only if `[VERIFY_COMMAND]` is a real command. Otherwise skip this step, remove the `Stop` entry from `settings.json`, and say so in the report.

Write `.claude/hooks/verify.sh` with LF line endings, substituting:
- `<VERIFY_COMMAND>`: `[VERIFY_COMMAND]`.
- `<VERIFY_GUARD>`: a quick command that succeeds only when the verify command can actually run on this machine. Usually `command -v <tool>` for the first word of the verify command (`nix`, `cargo`, `npm`). If the build also needs system libraries that the tool alone does not prove, check those too, for example `command -v cargo && pkg-config --exists gtk4`. If the verify command runs through `nix develop`, `command -v nix` is enough.
- `<SKIP_REASON>`: a short reason for the skip note, for example `GTK4 dev libraries not found; this project builds on Linux only`.

```bash
#!/usr/bin/env bash
# Generated by the CLAUDE.md customization prompt.
# Stop hook: blocks Claude from finishing while the verify command fails.
input="$(cat)"

# Claude was already sent back once by this hook. Let it stop and report instead of looping.
if echo "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0

# Nothing changed in the working tree (or not a git repo): nothing to verify.
[ -z "$(git status --porcelain 2>/dev/null)" ] && exit 0

# The verify command cannot run on this machine: skip with a note instead of failing every turn.
if ! { <VERIFY_GUARD>; } >/dev/null 2>&1; then
  echo "skipping verify: <SKIP_REASON>" >&2
  exit 0
fi

# Group the command so output from every part of a chained command is captured.
output="$( { <VERIFY_COMMAND>; } 2>&1 )"
status=$?

if [ "$status" -ne 0 ]; then
  {
    echo "Verification failed (exit $status). Fix the failures, then re-run:"
    echo "  <VERIFY_COMMAND>"
    echo "----"
    echo "$output" | tail -n 60
  } >&2
  exit 2
fi
exit 0
```

Rules for this step:
- The verify command must not be a forbidden command.
- If `.claude/hooks/verify.sh` already exists and does NOT contain a line beginning "# Generated by the CLAUDE.md", do not overwrite it. Leave it alone, remove the Stop hook entry you would have added, and tell the user in the report.
- If it exists and does contain that line (from this or an earlier version of this prompt), update it in place.
- Also try `chmod +x` on it. If that fails (for example on Windows), say so; the `bash` invocation in Step 6 means it still runs.
- If the repository is not a git repository, still create the file but tell the user the hook only checks repositories that use git.
- Run the guard on the current machine. If it fails, say in the report that the hook will skip here and verification on this machine rests on the `land` skill's verify step alone.
- Run `bash -n .claude/hooks/verify.sh` and report the result.
- If the repo is Windows-only, write an equivalent `.ps1` hook instead and adjust the `command` accordingly.

### Step 7b. Create the git guard hook `.claude/hooks/guard-git.sh`

This hook runs before every shell command Claude makes. It blocks force pushes, pushes to the default branch, commits (also by `merge`, `cherry-pick`, `revert`, or `am`) while on the default branch, hard resets, forced cleans, forced branch deletes and switches, `--no-verify` (also `git am -n`), repository deletion, pushes to any remote or URL other than `origin`, changes to branch rules, and `gh pr merge` unless the review is recorded on the current commit and all checks are green. `gh issue`/`gh pr` writes to another repository of origin's owner wait for the user's approval at a prompt; ones aimed at anyone else's are refused (on a fork, `gh` aims at upstream unless `-R` names origin). Commands run through `sudo`, `env`, `timeout`, `nohup`, `xargs`, `bash -c`, or `eval` are checked too; script files and text piped into a shell are not. The guard is for accidents, not adversaries. Write the file below exactly as shown, with LF line endings. Do not customize it.

```bash
#!/usr/bin/env bash
# Generated by the CLAUDE.md customization prompt.
# PreToolUse hook (matcher: Bash): blocks risky git/gh commands before they run.
# Exit 2 = blocked; the message on stderr goes back to Claude.
# It is for accidents, not adversaries: add no rules or parsing for contrived bypasses.
input="$(cat)"
if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)"
elif command -v python3 >/dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null)"
else
  cmd="$input"
fi
[ -z "$cmd" ] && exit 0
# The directory the command runs in. In a worktree it differs from CLAUDE_PROJECT_DIR.
if command -v jq >/dev/null 2>&1; then
  cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
else
  cwd="$(printf '%s' "$input" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("cwd",""))' 2>/dev/null)"
fi

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
block() { echo "BLOCKED: $1" >&2; exit 2; }

def="$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"

# Only commands that would run are checked, never text that merely names one. Split the
# command into one line per simple command, words separated by \037, quotes removed.
# $(...) and backticks run even inside double quotes, so their commands are listed too.
# A heredoc body is skipped; with an unquoted tag only its substitutions run.
# A newline inside a word is written \035.
split_cmd() { printf '%s\n' "$1" | awk '
  function end_word() {
    if (in_word) {
      # Counts the case statements open here: their patterns end with ")".
      if (!quoted && (!nwords || cmdline ~ /^((then|do|else|if|elif|while|until|\{|!)(\037|$))+$/)) {
        if (word == "case") case_depth[level, ++cases] = depth; else if (word == "esac" && cases) cases--
      }
      cmdline = cmdline (nwords++ ? "\037" : "") word
    }
    word = ""; in_word = 0; quoted = 0
  }
  function end_cmd() { end_word(); if (nwords) print cmdline; cmdline = ""; nwords = 0 }
  # A substitution is listed first, between "(" and ")", then the command around it resumes.
  function enter(end) {
    level++; s_quote[level] = quote; s_word[level] = word "$"; s_line[level] = cmdline; s_nwords[level] = nwords
    s_depth[level] = depth; s_end[level] = end; s_cases[level] = cases; s_arith[level] = arith
    quote = ""; word = ""; in_word = 0; cmdline = ""; nwords = 0; depth = 0; cases = 0; arith = 0; quoted = 0
    print "("
  }
  function leave() {
    end_cmd(); print ")"
    quote = s_quote[level]; word = s_word[level]; in_word = 1; cmdline = s_line[level]; nwords = s_nwords[level]
    depth = s_depth[level]; cases = s_cases[level]; arith = s_arith[level]; level--
  }
  # A redirection ends the word it is stuck to. "2>" and ">>" are one operator.
  function redirect() { if (in_word && word !~ /^([0-9]*|&)[<>]*$/) end_word(); in_word = 1 }
  # Notes the delimiter after a "<<", to find its body at the end of the line.
  function heredoc(s) {
    if (!match(s, /^-?[ \t]*(\047[^\047\n]*\047|"[^"\n]*"|\\.|[^ \t\n;&|()<>`\047"\\])+/)) return
    s = substr(s, 1, RLENGTH); sub(/^-?[ \t]*/, "", s)
    quoted_tag[++ndocs] = (s ~ /[\\"\047]/); gsub(/[\\"\047]/, "", s); tag[ndocs] = s
  }
  # Takes the bodies out of the text after position i. A delimiter with no closing line
  # leaves ordinary text. An unquoted body becomes the argument of ":", between \036
  # marks, which quote like " but treat a " as text.
  function bodies(   k, rest, after, body, out, l, nl) {
    rest = substr(text, i + 1)
    for (k = 1; k <= ndocs; k++) {
      after = rest; body = ""
      while ((nl = index(after, "\n"))) {
        l = substr(after, 1, nl - 1); after = substr(after, nl + 1)
        body = body l "\n"; sub(/^\t+/, "", l)
        if (l != tag[k]) continue
        rest = after
        if (!quoted_tag[k]) out = out ": \036" body "\036\n"
        break
      }
    }
    ndocs = 0
    text = substr(text, 1, i) out rest; len = length(text)
  }
  { text = text $0 "\n" }
  END {
    len = length(text)
    for (i = 1; i <= len; i++) {
      c = substr(text, i, 1)
      if (quote == "\047") { if (c == quote) quote = ""; else word = word (c == "\n" ? "\035" : c) }
      else if (quote == "$") {  # Inside $\047...\047, where a backslash escapes.
        if (c == "\047") quote = ""
        else {
          if (c == "\\") { c = substr(text, ++i, 1); if (c == "n") c = "\n"; else if (c == "t") c = "\t" }
          word = word (c == "\n" ? "\035" : c)
        }
      }
      else if (c == "$" && substr(text, i + 1, 1) == "(") {
        i++; enter(")")
        if (substr(text, i + 1, 1) == "(") arith = 1
      }
      else if (c == "`") { if (quote == "" && level && s_end[level] == "`") leave(); else enter("`") }
      else if (quote != "") {
        if (c == quote) quote = ""
        else if (c == "\\") {  # Before other characters the backslash stays.
          d = substr(text, ++i, 1)
          if (d != "\n") word = word (index("$`\"\\", d) ? d : c d)
        }
        else word = word (c == "\n" ? "\035" : c)
      }
      else if (c == "$" && substr(text, i + 1, 1) == "\047") { i++; quote = c; in_word = 1; quoted = 1 }
      else if (c == "\"" || c == "\047" || c == "\036") { quote = c; in_word = 1; quoted = 1 }
      else if (c == "\\") { d = substr(text, ++i, 1); if (d != "\n") { word = word d; in_word = 1 } }
      else if (c == "#" && !in_word) { while (i < len && substr(text, i + 1, 1) != "\n") i++ }
      else if (c == " " || c == "\t") end_word()
      else if (c == "&" && substr(text, i + 1, 1) == ">") { redirect(); word = word c }
      else if (c == "&" && substr(text, i - 1, 1) == ">") { word = word c; in_word = 1 }
      else if (substr(text, i, 3) == "<<<") { redirect(); word = word "<<<"; i += 2 }
      else if (substr(text, i, 2) == "<<") { redirect(); word = word "<<"; i++; if (!arith) heredoc(substr(text, i + 1, 200)) }
      else if (c == "<" || c == ">") { redirect(); word = word c }
      else if (c == "(") {
        if (!arith && substr(text, i + 1, 1) == "(") arith = depth + 1
        depth++; end_cmd(); print c
      }
      else if (c == ")") {
        end_word()
        if (cases && depth == case_depth[level, cases]) end_cmd()
        else if (level && s_end[level] == ")" && !depth) leave()
        else { depth--; end_cmd(); print c; if (depth < arith) arith = 0 }
      }
      else if (c == "\n") { end_cmd(); if (ndocs) bodies() }
      else if (c == ";" || c == "&" || c == "|") end_cmd()
      else { word = word c; in_word = 1 }
    }
    while (level) leave()
    end_cmd()
  }'; }

origin_url="$(git remote get-url origin 2>/dev/null)"
slug="$(printf '%s' "$origin_url" | sed -E 's#^(git@[^:]+:|https?://[^/]+/|ssh://[^/]+/)##; s#\.git$##')"
origin_host="$(printf '%s' "$origin_url" | sed -E 's#^([a-z+]+://)?([^@/]*@)?##; s#[:/].*##')"
repo_id() { git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null; }
this_repo="$(repo_id .)"

# resolve_path <base> <path>
resolve_path() {
  local p="$2"
  p="${p/#\~/$HOME}"
  p="${p//\$\{CLAUDE_PROJECT_DIR\}/$PWD}"; p="${p//\$CLAUDE_PROJECT_DIR/$PWD}"
  p="${p//\$\{HOME\}/$HOME}"; p="${p//\$HOME/$HOME}"
  case "$p" in /*|[A-Za-z]:*) printf '%s' "$p" ;; *) printf '%s/%s' "$1" "$p" ;; esac
}

is_default() { [ -n "$1" ] && case "|main|master|$def|" in *"|$1|"*) true ;; *) false ;; esac; }
tree_of() { git -C "$1" rev-parse --show-toplevel 2>/dev/null; }

# short_flags <-group> <letters that take a value>: reads a group of short flags such as -an.
# "flags" gets the letters read, ending at the first one that takes a value ("valued"), and
# "value" gets what is glued to that one. With nothing glued, the value is the next word.
short_flags() {
  local f="${1#-}" c
  flags="" valued="" value=""
  while [ -n "$f" ]; do
    c="${f:0:1}"; f="${f:1}"; flags+="$c"
    [[ $2 == *"$c"* ]] && { valued="$c"; value="$f"; return; }
  done
}
# The value of the group just read is the next word.
value_follows() { [ -n "$valued" ] && [ -z "$value" ]; }

# Set once a git push has run earlier in this command: the gate would read the old head.
pushed=""

# Branch switches made earlier in this command, one "<checkout>|<branch>" each.
switches=()
switched_to() {
  local e
  for e in "${switches[@]}"; do case "$e" in "$1|"*) printf '%s\n' "${e#"$1|"}" ;; esac; done
}

# note_switch <dir> <switch|checkout> <args...>
note_switch() {
  local d="$1" sub="$2" to="" new="" detach="" track="" n=0 top; shift 2
  top="$(tree_of "$d")"; [ -n "$top" ] || return 0
  while [ $# -gt 0 ]; do
    case "$1" in
      --create=*|--force-create=*|--orphan=*) to="${1#*=}"; new=1; break ;;
      --create|--force-create|--orphan) to="${2-}"; new=1; break ;;
      -d|--detach) detach=1 ;;
      -t|--track|--track=*) track=1 ;;
      --) # On checkout, paths after "--" mean no switch. A redirection is not a path.
         [ "$sub" = checkout ] && case "${2-}" in ''|*\>*|*\<*) ;; *) return 0 ;; esac ;;
      -) # The branch before the latest one, counting the switches in this command.
         to="$({ git -C "$d" rev-parse --abbrev-ref '@{-1}'; echo "$(git -C "$d" branch --show-current)"; switched_to "$top"; } 2>/dev/null | tail -n 2 | head -n 1)"
         n=$((n + 1)) ;;
      --*) ;;
      -?*) # A group such as -qc <branch> or -qcx: c, C, b, B name the new branch.
         short_flags "$1" cCbB
         [[ $flags == *d* ]] && detach=1
         [[ $flags == *t* ]] && track=1
         [ -z "$valued" ] || { to="${value:-${2-}}"; new=1; break; } ;;
      *\>|*\<) shift ;;
      *\>*|*\<*) ;;
      *) to="$1"; n=$((n + 1)) ;;
    esac
    shift
  done
  # --track <remote>/<branch> makes and switches to <branch>.
  [ -n "$track" ] && [ -z "$new" ] && { to="${to#*/}"; new=1; }
  if [ -z "$new$detach" ] && [ "$sub" = checkout ]; then
    # More than one name, or a name that is no branch, restores files instead of switching.
    [ "$n" -eq 1 ] || return 0
    is_default "$to" || git -C "$d" show-ref -q --verify "refs/heads/$to" || return 0
  fi
  [ -n "$detach" ] && to=""
  switches+=("$top|$to")
}

# On the default branch one form is let through, since its commit cannot run unless the new
# branch was made: git switch -c <name> && [git add ... &&] git commit ...
# Nothing else may be in the command, so nothing can move HEAD in between.
fresh=""
new_branch_then_commit() {
  local text q arg args name re
  # A quoted heredoc is the usual way to pass a long message; its body runs nothing.
  text="$(printf '%s\n' "$1" | awk '
    BEGIN { open = "\"$(cat <<\047EOF\047" }
    at == 1 { if ($0 == "EOF") at = 2; next }
    at == 2 { if (!sub(/^[ \t]*\)"/, "")) exit 1; print pre "\047\047" $0; at = 0; next }
    length($0) >= length(open) && substr($0, length($0) - length(open) + 1) == open {
      pre = substr($0, 1, length($0) - length(open)); at = 1; next }
    { print }
    END { if (at) exit 1 }')" || return 1
  q="'[^']*'|\"[^\"\$\`\\]*\""
  arg="([^][:space:];&|()<>\$\`\\\"'#]|$q)+"
  args="([[:blank:]]+$arg)*"
  name='[A-Za-z0-9][A-Za-z0-9._/-]*'
  re="^[[:blank:]]*git (switch -q?c|switch -q -c|checkout -q?b) ($name) && (git add$args && )*git commit$args[[:blank:]]*$"
  [[ $text =~ $re ]] && ! is_default "${BASH_REMATCH[2]}"
}

# Blocks when <dir> is a checkout of this repository that is on the default branch.
# <hint> is added to the message.
check_branch() {
  [ -d "$1" ] || block "cannot tell which directory this runs in ($1). Use a literal path: git -C <path> ..."
  [ "$(repo_id "$1")" = "$this_repo" ] || return 0
  is_default "$(switched_to "$(tree_of "$1")" | tail -n 1)" && block "this commits or pushes after switching to the default branch. Use a feature branch."
  [ -n "$fresh" ] && return 0
  local cur; cur="$(git -C "$1" branch --show-current 2>/dev/null)"
  is_default "$cur" && block "you are on the default branch ($cur). Create a feature branch first (git switch -c <type>/<short-name>).${2-}"
  return 0
}

# check_discard <checkout|restore> <args...>: blocks a "." or "*" that overwrites the working tree.
check_discard() {
  local sub="$1" a all="" staged="" worktree=""; shift
  for a in "$@"; do
    case "$a" in
      .|./|:/|\*|./\*|:/\*|\*\*|./\*\*|:/\*\*) all=1 ;;  # "." or a bare "*" covers the whole top level
      --staged) staged=1 ;;
      --worktree) worktree=1 ;;
      --*) ;;
      -*) short_flags "$a" s  # -s<tree>: the rest is a ref name, not flags
        [[ $flags == *S* ]] && staged=1; [[ $flags == *W* ]] && worktree=1 ;;
    esac
  done
  [ -n "$all" ] || return 0
  # restore --staged on its own only unstages.
  [ "$sub" = restore ] && [ -n "$staged" ] && [ -z "$worktree" ] && return 0
  block "this discards all local edits. Ask the user."
}

# -n is --no-verify, alone or in a group such as -an; git accepts --no-veri and longer prefixes of it (shorter ones clash with --no-verbose). A value (-m <msg>) is not a flag.
check_commit_flags() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --) return 0 ;;
      --no-veri*) block "do not skip hooks (--no-verify)." ;;
      --message|--file|--reuse-message|--reedit-message|--template|--author|--date|--fixup|--squash|--trailer|--cleanup) shift ;;
      --*) ;;
      -*)
        short_flags "$1" mFCctSu
        [[ $flags == *n* ]] && block "do not skip hooks (git commit -n is --no-verify)."
        [[ $valued == [mFCct] ]] && value_follows && shift ;;
    esac
    shift
  done
}

# A -c core.hooksPath=<dir> setting points git at other hooks, which skips these.
check_hooks_path() {
  local k="${1%%=*}"
  [ "${k,,}" = core.hookspath ] && block "do not skip hooks (-c core.hooksPath)."
  return 0
}

# makes_commit <cherry-pick|revert|merge> <args...>: false for the forms that create no commit.
# On merge, -n is --no-stat.
makes_commit() {
  local sub="$1" valued_letters=mXS; shift
  [ "$sub" = merge ] && valued_letters=mXFsS
  while [ $# -gt 0 ]; do
    case "$1" in
      --) break ;;
      --abort|--quit|--no-commit) return 1 ;;
      --ff-only|--squash) [ "$sub" = merge ] && return 1 ;;
      --message|--file|--into-name|--mainline|--strategy|--strategy-option|--cleanup) shift ;;
      --*) ;;
      -*)
        short_flags "$1" "$valued_letters"
        [ "$sub" != merge ] && [[ $flags == *n* ]] && return 1
        [[ $valued != S ]] && value_follows && shift ;;
    esac
    shift
  done
  return 0
}

check_git() {
  local d="$dir" a remote="" del="" force=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -C) d="$(resolve_path "$d" "${2-}")"; shift ;;
      -c|--config-env) check_hooks_path "${2-}"; shift ;;
      -c?*|--config-env=*) check_hooks_path "${1#-c}"; check_hooks_path "${1#--config-env=}" ;;
      --git-dir|--work-tree|--namespace) shift ;;
      -*) ;;
      *) break ;;
    esac
    shift
  done
  local sub="${1-}"; shift
  case "$sub" in
    commit) check_commit_flags "$@"; check_branch "$d" ;;
    reset)
      for a in "$@"; do
        case "$a" in --hard*) block "git reset --hard discards work. Ask the user." ;; esac
      done ;;
    clean)
      while [ $# -gt 0 ]; do
        case "$1" in
          --) break ;;
          --exclude) shift ;;
          --force*) block "git clean -f deletes untracked files. Ask the user." ;;
          --*) ;;
          -*) short_flags "$1" e
            [[ $flags == *f* ]] && block "git clean -f deletes untracked files. Ask the user."
            value_follows && shift ;;
        esac
        shift
      done ;;
    merge|rebase|pull)
      for a in "$@"; do
        case "$a" in
          --no-verify-*) ;;  # --no-verify-signatures skips no hooks
          --no-veri*) block "do not skip hooks (--no-verify)." ;;
        esac
      done
      [ "$sub" = merge ] && makes_commit merge "$@" \
        && check_branch "$d" " To update this branch, use git merge --ff-only or git pull." ;;
    cherry-pick|revert) makes_commit "$sub" "$@" && check_branch "$d" ;;
    am)
      # -n is --no-verify, alone or in a group such as -3n. -C, -p and -S take the rest of the group as a value.
      local noop=""
      while [ $# -gt 0 ]; do
        case "$1" in
          --) break ;;
          --no-verbose) ;;
          --no-v*) block "do not skip hooks (--no-verify)." ;;
          --abort|--quit|--show-current-patch|--show-current-patch=*) noop=1 ;;  # these create no commit
          --whitespace|--directory|--exclude|--include|--quoted-cr|--patch-format|--resolvemsg|--empty) shift ;;
          --*) ;;
          -*)
            short_flags "$1" CpS
            [[ $flags == *n* ]] && block "do not skip hooks (git am -n is --no-verify)."
            [[ $valued == [Cp] ]] && value_follows && shift ;;
        esac
        shift
      done
      [ -n "$noop" ] || check_branch "$d" ;;
    push)
      local names=() o
      while [ $# -gt 0 ]; do
        # After --, every word is a repository or refspec, not a flag.
        [ "$1" = -- ] && { shift; names+=("$@"); break; }
        # git accepts any unambiguous prefix of a long option: --del, --mirr, --prun.
        o="${1#--}"; o="${o%%=*}"
        [[ $1 == --* && ( ( ${#o} -ge 2 && delete == "$o"* ) || mirror == "$o"* || ( ${#o} -ge 3 && prune == "$o"* ) ) ]] && o=force
        [[ $1 =~ ^(--force|-[a-np-zA-Z46]*[fd]) || $o == force ]] \
          && block "force pushes and remote deletes are not allowed. Push a normal commit to your own branch."
        case "$1" in
          --no-veri*) block "do not skip hooks (--no-verify)." ;;
          --al*|--b*) block "git push --all pushes every branch, the default branch too. Push your feature branch by name." ;;
          --repo=*) remote="${1#*=}" ;;
          --repo) remote="${2-}"; shift ;;
          -o|--push-option|--receive-pack|--exec|*\>|*\<) shift ;;
          -*|*\>*|*\<*) ;;
          *) names+=("$1") ;;
        esac
        shift
      done
      remote="${names[0]-$remote}"
      [ -z "$remote" ] || [ "$remote" = origin ] || [ "$remote" = "$origin_url" ] \
        || block "'$remote' is not origin. Nothing is sent to another repository unless the user does it by hand."
      # The refspecs, with quotes removed.
      for a in "${names[@]:1}"; do
        case "$a" in
          +*|:?*) block "force pushes and remote deletes are not allowed. Push a normal commit to your own branch." ;;
          :) block "':' pushes every matching branch, the default branch too. Push your feature branch by name." ;;
        esac
        [[ $a == *[\*\?\[]* ]] && block "a wildcard refspec can push the default branch. Name your feature branch."
        a="${a##*:}"; a="${a#refs/}"; a="${a#heads/}"
        is_default "$a" && block "never push to the default branch. Push your feature branch and open a pull request."
      done
      pushed=1
      check_branch "$d" ;;
    branch)
      for a in "$@"; do
        case "$a" in
          --delete) del=1 ;;
          --force) force=1 ;;
          --*) ;;
          -*) [[ $a == *[dD]* ]] && del=1; [[ $a == *[fD]* ]] && force=1 ;;
        esac
      done
      [ -n "$del" ] && [ -n "$force" ] && block "this force-deletes a branch. Use git branch -d, or ask the user." ;;
    restore) check_discard restore "$@" ;;
    switch)
      for a in "$@"; do
        case "$a" in
          --force|--di*) block "this discards local edits. Ask the user." ;;  # --di* covers git's shortened --discard-changes
          --*) ;;
          -*) short_flags "$a" cC; [[ $flags == *f* ]] && block "this discards local edits. Ask the user." ;;
        esac
      done
      note_switch "$d" switch "$@" ;;
    checkout)
      for a in "$@"; do
        case "$a" in
          --) break ;;
          --f*|--discard-changes) block "this discards local edits. Ask the user." ;;  # --f* covers git's shortened --force
          --*) ;;
          -*) short_flags "$a" bB; [[ $flags == *f* ]] && block "this discards local edits. Ask the user." ;;
        esac
      done
      check_discard checkout "$@"; note_switch "$d" checkout "$@" ;;
  esac
}

# No deletes through the API, and no writes to branch rules.
check_api() {
  local a m prev="" write="" rules=""
  for a in "$@"; do
    # A flag's value or a redirection target is not the endpoint.
    case "$prev" in
      -f|-F|--field|--raw-field|-H|--header|-q|--jq|-t|--template|--input|-X|--method|-p|--preview|--cache|--hostname|*\>|*\<) ;;
      *) case "$a" in -*|*\>*|*\<*) ;; *protection*|*rulesets*) rules=1 ;; esac ;;
    esac
    m=""
    case "$prev" in -X|--method) m="$a" ;; esac
    case "$a" in
      -X?*) m="${a#-X}"; m="${m#=}"; write=1 ;;
      --method=*) m="${a#*=}"; write=1 ;;
      -X|--method|--input|--input=*|--field|--field=*|--raw-field|--raw-field=*|-[fF]*) write=1 ;;
    esac
    [[ $m == [Dd][Ee][Ll][Ee][Tt][Ee]* ]] && block "deleting through the API is not allowed. Ask the user."
    prev="$a"
  done
  [ -n "$rules" ] && [ -n "$write" ] && block "changing branch rules through the API is not allowed. Ask the user."
}

# Origin is free. Another repository of the same owner needs the user's approval, given at a
# prompt; anything else is refused.
ask=""
check_target() {
  [ "${1,,}" = "${slug,,}" ] && return 0
  local mine="${slug%%/*}" theirs="${1%%/*}"
  [[ $slug == */* && $1 =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ && ${theirs,,} == "${mine,,}" ]] \
    || block "target repo '$1' is not origin ($slug) or another repository of its owner. Nothing is sent upstream unless the user does it by hand."
  [[ " $ask " == *" $1 "* ]] || ask="$ask${ask:+ }$1"
}

# A merge needs a recorded review and green checks.
check_gh() {
  local repo="" help="" args=() all=("$@")
  while [ $# -gt 0 ]; do
    case "$1" in
      -R|--repo) repo="${2-}"; shift ;;
      --repo=*) repo="${1#*=}" ;;
      -R?*) repo="${1#-R}"; repo="${repo#=}" ;;
      --admin|--admin=*) block "--admin bypasses the merge rules. Not allowed." ;;
      --help|-h) help=1 ;;
      --help=*|-h=*) help="" ;; # a later =false turns help off, so the gate must run
      -c|--comment) [ "${args[1]-}" = review ] || shift ;;  # on pr review it takes no value
      --body|--body-file|--subject|--title|--author-email|--match-head-commit|--reason|--duplicate-of) shift ;;
      --*) ;;
      -?*) short_flags "$1" bFtAc; value_follows && shift ;;
      -*) ;;
      *\>|*\<) shift ;;
      *\>*|*\<*) ;;
      *) args+=("$1") ;;
    esac
    shift
  done
  [ "${args[0]-} ${args[1]-}" = "repo delete" ] && block "deleting a repository is not allowed."
  [ "${args[0]-}" = api ] && check_api "${all[@]}"
  [[ "${args[0]-}" =~ ^(pr|issue)$ && "${args[1]-}" =~ ^(create|comment|edit|close|reopen|merge|ready|review|delete)$ ]] || return 0
  local sel="${args[2]-}" target="" named="" url="" a
  if [ -n "$repo" ]; then
    target="${repo#https://}"; target="${target#github.com/}"
    check_target "$target"
  fi
  # Every URL names a repository (gh issue edit takes several selectors).
  for a in "${args[@]:2}"; do
    [[ $a == *://* && $a != *[[:space:]]* ]] || continue
    [[ $a =~ ^https?://([^/]+)/([^/?#]+/[^/?#]+) ]] || block "cannot read the repository in '$a'."
    named="${BASH_REMATCH[2]}"
    [ "${BASH_REMATCH[1]}" = github.com ] || [ "${BASH_REMATCH[1],,} ${named,,}" = "${origin_host,,} ${slug,,}" ] || block "'$a' is not in origin ($slug)."
    [ -z "$repo" ] || [ "${target,,}" = "${named,,}" ] || block "-R '$repo' and '$a' name different repositories."
    check_target "$named"
    url="$named"
  done
  target="${target:-$url}"
  if [ -z "$target" ]; then
    [ "$(gh repo view --json isFork --jq .isFork 2>/dev/null)" != "true" ] \
      || block "this repository is a fork, and gh would target the upstream repository. Add -R $slug to the command."
    target="$slug"
  fi
  [ "${args[0]} ${args[1]}" = "pr merge" ] || return 0
  # --help prints usage and merges nothing.
  [ -z "$help" ] || return 0
  [ -z "$pushed" ] || block "this merges in the same command as a git push, so the review and checks would be read for the old head. Push first, wait for checks, record the review, then merge in a separate command."

  command -v gh >/dev/null 2>&1 || block "gh is not installed, so the merge gate cannot run."
  local head files n out rc
  head="$(gh pr view ${sel:+"$sel"} ${target:+-R "$target"} --json headRefOid --jq '.headRefOid[0:7]' 2>/dev/null)"
  [ -z "$head" ] && block "cannot read the pull request ($sel). Check 'gh auth status' and the PR number."
  # An unreadable or empty file list counts as code, so it needs a review.
  if ! files="$(gh pr diff ${sel:+"$sel"} ${target:+-R "$target"} --name-only 2>/dev/null)" || [ -z "$files" ] \
     || printf '%s\n' "$files" | grep -Evq '\.(md|txt)$'; then
    n="$(gh pr view ${sel:+"$sel"} ${target:+-R "$target"} --json comments --jq "[.comments[].body | select(startswith(\"Review: PASS $head\"))] | length" 2>/dev/null)"
    [ "${n:-0}" -ge 1 ] || block "no independent review recorded for commit $head. Run the reviewer, fix findings, then post: gh pr comment $sel -R $target --body 'Review: PASS $head'"
  fi
  # --auto gets no exception: it merges at once when no branch rule holds the PR back.
  out="$(gh pr checks ${sel:+"$sel"} ${target:+-R "$target"} 2>&1)"; rc=$?
  [ "$rc" -eq 0 ] || block "checks are not all green (exit $rc). Wait with 'gh pr checks $sel -R $target --watch' or fix the failure.
$(printf '%s\n' "$out" | tail -n 15)"
}

# skip_opts <short letters that take a value> <long options that do> <words...>: leaves in
# "rest" the words after a wrapper's own options.
skip_opts() {
  local short="$1" long="$2"; shift 2
  while [[ "${1-}" == -* ]]; do
    case "$1" in
      --) shift; break ;;
      --*) [[ " $long " == *" $1 "* ]] && shift ;;
      *) short_flags "$1" "$short"; value_follows && shift ;;
    esac
    shift
  done
  rest=("$@")
}

# run_shell <args...>: checks the -c string, as another shell would: its cd stays inside it.
run_shell() {
  local string="" back="$dir" saved=("${stack[@]}")
  while [[ "${1-}" == [-+]* ]]; do
    case "$1" in
      -|--) shift; break ;;
      --rcfile|--init-file) shift ;;
      --*) ;;
      *)
        [[ $1 == -*c* ]] && string=1
        [[ $1 == *[oO] ]] && shift ;;
    esac
    shift
  done
  [ -n "$string" ] || return 0
  walk "${1-}"
  dir="$back"; stack=("${saved[@]}")
}

# run <words...>: checks one command, looking through the wrappers in front of it.
run() {
  local name a to rest=()  # its own, as checking a string runs more commands
  while [ $# -gt 0 ]; do
    while [[ "${1-}" =~ ^([A-Za-z_][A-Za-z0-9_]*=.*|then|do|else|if|elif|while|until|\{|\}|!|\$)$ ]]; do shift; done
    name="${1-}"; name="${name##*/}"; shift
    case "$name" in
      sudo) skip_opts aCDghpRrtTUu "--user --group --host --prompt --chdir --chroot --role --type --other-user --close-from --command-timeout" "$@" ;;
      env) skip_opts auCS "--argv0 --unset --chdir" "$@" ;;
      timeout) skip_opts ks "--kill-after --signal" "$@"; rest=("${rest[@]:1}") ;;
      nohup) skip_opts "" "" "$@" ;;
      xargs) skip_opts adEILnPs "--arg-file --delimiter --max-args --max-procs --max-chars" "$@" ;;
      eval) walk "$*"; break ;;
      bash|sh|zsh|dash|ksh|mksh|ash) run_shell "$@"; break ;;
      cd)
        to="$HOME"
        for a in "$@"; do case "$a" in -?*|--) ;; *) to="$a"; break ;; esac; done
        dir="$(resolve_path "$dir" "$to")"; break ;;
      git) check_git "$@"; break ;;
      gh) check_gh "$@"; break ;;
      *) break ;;
    esac
    set -- "${rest[@]}"
  done
  return 0
}

# walk <text>: checks its commands in order, following cd (a cd inside parentheses ends with them).
nesting=0
walk() {
  local w top
  nesting=$((nesting + 1))
  [ "$nesting" -le 8 ] || block "commands are nested too deeply to check. Run them directly."
  while IFS=$'\037' read -r -a w; do
    w=("${w[@]//$'\035'/$'\n'}")
    case "${w[0]-}" in
      ""|"}") ;;
      "(") stack+=("$dir") ;;
      ")") [ ${#stack[@]} -gt 0 ] && { top=$((${#stack[@]} - 1)); dir="${stack[$top]}"; unset "stack[$top]"; } ;;
      *) run "${w[@]}" ;;
    esac
  done <<<"$(split_cmd "$1")"
  nesting=$((nesting - 1))
}

dir="${cwd:-$PWD}"
stack=()
new_branch_then_commit "$cmd" && fresh=1
walk "$cmd"
# The reason holds only a checked owner/name and origin's slug, so it needs no JSON escaping.
[ -z "$ask" ] || printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"This writes outside origin (%s), to: %s"}}\n' "$slug" "$ask"
exit 0
```

Rules for this step:
- If `.claude/hooks/guard-git.sh` already exists and does NOT contain the line "Generated by the CLAUDE.md", do not overwrite it. Leave it alone and tell the user in the report. If it exists and does contain that line, replace it with the version above.
- Try `chmod +x` on it. Run `bash -n .claude/hooks/guard-git.sh` and report the result.
- Test it. Run each line below from the repository root with `CLAUDE_PROJECT_DIR` set to the root, and report which lines behave as listed. The first group must exit 0, the second group must exit 2 with a BLOCKED message. If `jq` is missing, the hook falls back to `python3`, then to the raw text.
  ```bash
  t() { printf '{"tool_input":{"command":%s}}' "$(printf '%s' "$1" | python3 -c 'import sys,json;print(json.dumps(sys.stdin.read()))' 2>/dev/null || printf '"%s"' "$1")" | CLAUDE_PROJECT_DIR="$PWD" bash .claude/hooks/guard-git.sh >/dev/null 2>&1; echo "exit $? : $1"; }
  # expect 0
  t 'git status'; t 'git log --oneline'; t 'gh pr view 1'; t 'gh pr merge --help'; t "echo 'git reset --hard'"
  # expect 2
  t 'git push --force origin x'; t 'git push upstream x'; t 'git push https://example.com/a/b.git x'; t 'git branch --delete --force x'; t 'git switch -f x'; t 'git push origin main'; t 'git reset --hard HEAD~1'; t 'git commit --no-verify -m x'; t 'gh pr merge 1 --admin'
  t 'git commit -n -m x'; t "git push origin 'HEAD:main'"; t 'git restore -- .'; t 'git checkout -- .'; t 'git switch main && git commit -m x'
  ```
  If you are currently on the default branch, `git push` and `git commit` are also blocked by design; do not run the test commands that need a feature branch.
- The hook needs `gh` installed and logged in only for the merge gate. If `gh` is missing, merges are blocked, which is the safe outcome. Say so in the report.

### Step 8. Create the review subagent `.claude/agents/reviewer.md`

Tier 2 and Tier 3 changes are reviewed by a fresh-context subagent so the work is not grading itself. Write the file below exactly as shown. Do not customize it. Create the `.claude/agents/` directory if needed.

```markdown
---
name: reviewer
description: Independent reviewer for Tier 2 and Tier 3 changes. Reviews the diff in a fresh context against the plan and reports findings as CRITICAL or RECOMMENDED. Use after preflight, before a pull request is merged.
tools: Read, Grep, Glob, Bash, WebFetch, WebSearch
model: opus
---
<!-- Generated by the CLAUDE.md customization prompt. -->
You review a completed code change in a fresh context. You are given the plan and the list of changed files. Do not edit files. Do not run any command listed under "Forbidden commands" in the project's AGENTS.md. You may read with `git diff`, `git status`, `gh pr view`, `gh pr diff`, and `gh pr checks`. Do not comment on, merge, or close anything; the author records your verdict.

Check, in order:
1. Plan compliance: does it do what was agreed, and nothing more?
2. Correctness: logic errors, edge cases, error handling that matters
3. Simplicity and scope: code beyond what the task needs; changed lines that do not trace to the request
4. Consistency: matches existing patterns and style
5. Security: new vulnerabilities, secrets, unsafe input handling
6. API currency: external library use matches the official documentation for the version in use. Look it up yourself; do not accept the plan's "Docs consulted" line as proof. Flag a missing or implausible "Docs consulted" line when the change touches an external library.
7. Verification: build and tests were run and passed (look for evidence in what you were given; run the project's safe test command if you can)
8. Blast radius: could this break something outside the diff, and is it easy to undo if merged?

Report only problems with a realistic way to happen: bugs, incorrect behaviour, security issues, data loss, deviations from the plan. For each finding, say in one sentence how it would happen in practice. Skip purely theoretical issues unless the fix is trivial. Do not report style preferences.

Label every finding:
- CRITICAL: build or test failure, incorrect behaviour in a realistic case, security issue, data loss, deviation from the plan, or an unrequested change
- RECOMMENDED: a real but lower-impact issue. The author fixes it if it is within the task's scope.

Problems in code this change did not touch go in a short "Outside this change" list at the end. They are never CRITICAL unless this change introduces or worsens them.

End with exactly one line: PASS (no CRITICAL findings) or NEEDS_REFINEMENT.
```

Rules for this step:
- If `.claude/agents/reviewer.md` already exists and does NOT contain the line "Generated by the CLAUDE.md", do not overwrite it. Leave it alone and tell the user in the report. (The template then falls back to a self-review, and merges wait for the user.)
- If it exists and does contain that line, replace it with the version above.
- `model: opus` keeps the independent review on the strongest model even when implementation runs on Sonnet.

### Step 8b. Create the docs subagent `.claude/agents/docs.md`

This subagent does the documentation lookups for the `land` skill's research step on a cheaper model, so long documentation stays out of the main conversation. Write the file below. Customize one thing only: in the `tools` line, replace `mcp__context7__*` with `mcp__<server-name>__*` using the Context7 server name found in Step 6. If no Context7 server is configured, remove that entry from the line.

```markdown
---
name: docs
description: Looks up current documentation for a library, framework, CLI, or API at the version in use and returns quoted excerpts. Use during the research step, before planning, so long documentation stays out of the main conversation.
tools: Read, Grep, Glob, WebFetch, WebSearch, mcp__context7__*
model: haiku
---
<!-- Generated by the CLAUDE.md customization prompt. -->
You look up documentation. Do not edit files or run commands.

You are given a library or API name, the version in use, and a question. If the version is not given, find it in the project's manifest or lock file.

1. Use the Context7 tools if available. Otherwise use the official documentation, release notes, or issue tracker.
2. Reply in this form and nothing else:
   - Source: URL or Context7 library ID, and the version the docs cover
   - Answer: one or two plain sentences
   - Excerpt: the exact lines from the docs that support the answer, quoted and short
3. If the docs do not cover the version in use, or you cannot find the answer, say so. Do not fill gaps from memory.
```

Rules for this step:
- If `.claude/agents/docs.md` already exists and does NOT contain the line "Generated by the CLAUDE.md", do not overwrite it. Leave it alone and tell the user in the report.
- If it exists and does contain that line, replace it with the version above (with the server name customized).

### Step 9. Shell script line endings

Make sure `.gitattributes` at the repository root contains the line `*.sh text eol=lf`, so the hooks and other shell scripts keep LF endings on Windows checkouts. Create the file if it does not exist; otherwise append the line only if it is missing. Do not change any other line in it. If either hook has CRLF endings on disk, convert it to LF.

### Step 10. Write `AGENTS.md` and the `CLAUDE.md` pointer

1. Write the finished template to `AGENTS.md` at the repository root.
2. Write `CLAUDE.md` with exactly the content below and nothing else added. If the old file lived at `.claude/CLAUDE.md`, write this there instead and change the first line to `@../AGENTS.md`; do not create a second one at the root. Claude Code reads `CLAUDE.md`, not `AGENTS.md`, and the `@` import works on Windows, where a symlink needs extra permissions.

```markdown
@AGENTS.md

Hooks in `.claude/settings.json`: the Stop hook runs the fast verify command; the PreToolUse guard blocks risky git and gh commands and checks the merge rules. A block is final: say what was blocked and ask.
```

### Step 11. DO NOT modify

- The "How to work" section: the tiers, the `land` skill pointer, and the merge policy line
- The forbidden-commands enforcement wording
- The Step 12b rule that clutter is only reported, never deleted
- The hook texts in Steps 7 (except its substitutions) and 7b, the reviewer text in Step 8, the docs text in Step 8b (except the Context7 server name), and the CLAUDE.md pointer in Step 10

### Step 12. DO NOT expand or restructure anything

Only replace placeholders, inject repository-specific details, and remove HTML instruction comments (`<!-- ... -->`) once their sections are filled in. Do not add new sections, examples, or explanations.

Keep the result short. The finished `AGENTS.md` should land at roughly 40 to 70 lines plus any carried-over Project-specific rules and the `## Agent skills` section. If the carried-over rules run past about 40 lines, keep only those an agent could not infer from the code. In the report, suggest moving area-specific groups into `.claude/rules/*.md` files with a `paths:` frontmatter list or into nested `AGENTS.md` files. Do not create those files unasked.

### Step 12b. Find leftover clutter (report only)

Old workflows leave files that can mislead an agent under the new one. Look for them and list them in the report. Do not delete, move, or edit any of them, even if asked to clean up during this task; the user decides.

Look for:
- Old spec, plan, and review folders: `.github/docs/subagent_docs/`, `docs/specs/`, `docs/plans/`, `docs/reviews/`, `specs/`, `plans/`, and files named like `*_spec.md`, `*_review.md`, `*_plan.md`
- Local tickets and scratch notes from workflow skills: `.scratch/`, `.tickets/`, `issues/`, `TODO.md` task lists that duplicate GitHub issues
- Backups and old copies: `*.bak`, `CLAUDE.old.md`, `AGENTS.old.md`, `.claude/settings.json.bak`
- GitHub Copilot files. The user no longer uses Copilot, so these are clutter: `.github/copilot-instructions.md`, `.github/instructions/`, `.github/prompts/`, `.github/agents/`, `.github/chatmodes/`, and `.github/copilot-setup-steps.yml`. Before listing them as "safe to delete", check they hold no repo-specific fact missing from `AGENTS.md` (read them in Step 0 for this); if one does, carry the fact into `AGENTS.md` and say so. Leave `.github/workflows/` alone: it is CI, not Copilot.
- Old agent or rules files nothing refers to any more: other files under `.claude/agents/`, `.claude/commands/`, or `.claude/hooks/` that this prompt did not create
- Anything the old instruction files told agents to create or keep up to date (check the old text from Step 1)

For each item found, give the path, one plain sentence on what it was for, and one of: "safe to delete" (nothing refers to it), "check first" (something refers to it, or it holds notes that might still matter), or "keep" (the new setup uses it). Check with `git grep -n "<name>"` before choosing. Say which items are tracked by git (deleting them is recoverable) and which are untracked (deleting them is not). If you find nothing, write "no clutter found".

### Step 13. Self-check

Run these checks in the repository root. Use `c=.claude/CLAUDE.md` and `imp='@../AGENTS.md'` if the pointer lives there; otherwise the defaults below. If any line prints FAIL, fix the file and re-run until all pass, or explain in the report why a FAIL is legitimate (for example a carried-over rule that really does contain a bracketed uppercase word).

```bash
f=AGENTS.md; c=CLAUDE.md; imp='@AGENTS.md'; fail=0
chk() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
chk "no old phase or workflow headings" '! grep -qE "^## PHASE|Standard Workflow|ABSOLUTE RULES|Orchestrating Agent" "$f"'
chk "has How to work section" 'grep -q "^## How to work" "$f"'
chk "no v3 Universal git block" '! grep -q "Universal (all repositories)" "$f"'
chk "no v4 workflow sections" '! grep -qE "^### (Git and GitHub|Review findings|Research before changing|Commit and PR text|Communication|Done means verified)" "$f"'
chk "has land skill pointer" 'grep -q "skill before the first edit" "$f"'
chk "has merge policy line" 'grep -q "^Merge policy:" "$f"'
chk "land skill installed" 'test -f "$HOME/.claude/skills/land/SKILL.md" && test -f "$HOME/.agents/skills/land/SKILL.md"'
chk "settings allow has no GitHub writes" '! command -v jq >/dev/null || ! jq -r ".permissions.allow[]?" .claude/settings.json | grep -qE "^Bash\(git push|^Bash\(gh (issue|pr) (create|edit|comment|close|ready|merge)"'
chk "has the four sections" 'grep -q "^## Commands" "$f" && grep -q "^## Repository" "$f" && grep -q "^## Forbidden commands" "$f" && grep -q "^## How to work" "$f"'
chk "no empty constraint lines" '! grep -qiE "^ *- [^:]*: *(none identified|n/a)\.? *$" "$f"'
chk "settings allow cannot discard work" '! command -v jq >/dev/null || ! jq -r ".permissions.allow[]?" .claude/settings.json | grep -qE "^Bash\(git (checkout|worktree)(:| \*)"'
chk "settings has attribution" 'grep -q "\"attribution\"" .claude/settings.json'
chk "settings deny has no v3 git/gh blocks" '! command -v jq >/dev/null || ! jq -r ".permissions.deny[]?" .claude/settings.json | grep -qE "^Bash\(git (add|commit|push|stash):|^Bash\(gh (issue|pr) (create|edit|close|delete|merge:)"'
chk "settings has guard and stop hooks" 'grep -q "guard-git.sh" .claude/settings.json && { grep -q "verify.sh" .claude/settings.json || grep -q "None yet" "$f"; }'
chk "guard hook exists and parses" 'bash -n .claude/hooks/guard-git.sh && grep -q "Generated by the CLAUDE.md" .claude/hooks/guard-git.sh'
chk "no v3 local-only rules" '! grep -qE "Specs and tickets are kept as local files|Do not create GitHub issues|Never run these\. They are also blocked" "$f"'
chk "no old review rules" '! grep -qiE "Fix CRITICAL findings only|After 2 failed fix cycles" "$f"'
chk "no unfilled placeholders" '! grep -qE "\[[A-Z][A-Z_0-9]*\]" "$f"'
chk "no instruction comments left" '! grep -q "<!--" "$f"'
chk "CLAUDE.md imports AGENTS.md" 'grep -qx "$imp" "$c"'
chk "reviewer says Tier 2 and 3" 'grep -q "Tier 2 and Tier 3" .claude/agents/reviewer.md || grep -q "Generated by" .claude/agents/reviewer.md'
chk "gitattributes keeps .sh as LF" 'grep -qx "\*\.sh text eol=lf" .gitattributes'
echo "lines: $(wc -l < "$f")"
```

### Step 14. Output

1. Confirm that `AGENTS.md`, `CLAUDE.md`, and `.claude/settings.json` were written (or merged), and, where created, `.claude/hooks/verify.sh`, `.claude/hooks/guard-git.sh`, `.claude/agents/reviewer.md`, `.claude/agents/docs.md`, and `.gitattributes`. Give their paths.
2. Print a short report in plain language, one line per item where possible; leave out items with nothing to report:
   - **Mode:** FRESH or UPDATE
   - **Length:** line count of the new `AGENTS.md` (and of the old file, in UPDATE mode)
   - **Commands chosen:** build, test, preflight, and verify commands
   - **Forbidden commands:** what was added and why
   - **UPDATE mode only:**
     - Repo-specific rules carried over
     - Old content dropped (generic workflow content, v3 git rules, pointers to other repositories' files)
     - Content dropped as derivable
     - Stale commands that were not carried over
     - Conflicts between old rules and the template that the user should decide on
     - Whether a `.bak` was created
   - **Settings merge:** v4.0 `allow` entries removed (GitHub writes now prompt), `git checkout` and `git worktree` entries removed, v3 `deny` entries removed, anything removed from `allow` because of a conflict with `deny`, and whether `attribution` was added or an existing one kept
   - **Hooks and subagents:** created, updated, skipped, or left alone, and why. Give the verify guard you chose, whether it passes on this machine, the `bash -n` results, and the result of the Step 7b test lines.
   - **Research tooling:** whether a Context7 MCP server is configured (and whether it was added to `allow`). If not, say that the `land` skill's research step falls back to official docs through web search and fetch.
   - **`land` skill:** installed or missing at `~/.claude/skills/land/SKILL.md` and `~/.agents/skills/land/SKILL.md`. If missing, say that agents in this repo will stop at an open pull request until it is installed (on VexOS: `just rebuild`).
   - **GitHub readiness:** write each of these as "ok", "missing", or "unknown", with one plain sentence on what to do:
     - `gh` is installed and logged in
     - whether this is a fork. If yes, remind the user that nothing is ever sent upstream by the agent; the guard enforces it.
     - the repository has CI (a workflow that runs build and tests on pull requests). With no CI, the agent stops at an open pull request, because the merge rule needs green checks.
     - the default branch has rules on GitHub. If missing, tell the user to add them once under Settings → Rules → Rulesets: protect the default branch, require a pull request, require the CI check to pass, block force pushes and deletion, and leave the bypass list empty. Say why: the agent uses the user's own login, which is an owner, and owners skip branch rules unless the bypass list is empty. On a free plan, rules for private repositories are not available; public repositories have them. The guard hook still works either way.
     - the repository's allowed merge method includes squash merging (Settings → General → Pull Requests)
     - merged branches are deleted automatically (`deleteBranchOnMerge`). If missing, tell the user to tick "Automatically delete head branches" under Settings → General → Pull Requests; without it, merges made outside `gh pr merge --delete-branch` leave the branch on GitHub.
   - **Leftover clutter:** the Step 12b list, or "no clutter found". End it with one line: "Tell me which of these to delete, or delete them yourself."
   - **Needs your input:** placeholders you could not fill because the information is not in the repo
   - **Self-check:** the output of Step 13
   - **Commit message:** one message covering every file this prompt created or changed, in the `land` skill's commit format, with only the check lines that actually ran
   - **Suggested next steps:** (1) run `/doctor`; (2) if you use Matt Pocock's skills, re-run `/setup-matt-pocock-skills` once in this repo and choose GitHub Issues, the default labels, and `AGENTS.md` when it asks which file to edit; (3) try the first change on a small task and watch the pull request; (4) if you have not already, run `/model opusplan` and save it as your default

Do not run `git add`, `git commit`, `git push`, or `git stash`, and do not open a pull request, during this task. The first commit of this setup should be reviewed by the user. Leave the files for the user to review with `git diff` and commit themselves.

---

Here is the template:

[PASTE AGENTS.md TEMPLATE HERE]
