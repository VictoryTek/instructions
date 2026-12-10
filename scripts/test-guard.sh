#!/usr/bin/env bash
# Runs the git guard hook, as written in the current customization prompt, against
# a throwaway repository and a fake gh. Needs git and jq or python3.
set -uo pipefail
cd "$(dirname "$0")/.."

p=$(ls "Claude customization prompt v"*.md | sort -V | tail -1)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
guard="$tmp/guard-git.sh"
awk '/^### Step 7b/{s=1} s && /^```bash/{f=1; next} f && /^```/{exit} f' "$p" >"$guard"
[ -s "$guard" ] && bash -n "$guard" || { echo "FAIL guard hook missing or does not parse"; exit 1; }

repo="$tmp/repo"; wt="$tmp/wt"; spaced="$tmp/w t"; other="$tmp/other"
g() { git -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
g init -qb main "$repo"
g -C "$repo" commit -q --allow-empty -m i
g -C "$repo" remote add origin git@github.com:me/r.git
g -C "$repo" worktree add -q "$wt" -b feat/x
# Make main the previous branch ("-") of the worktree.
g -C "$wt" switch -q --ignore-other-worktrees main
g -C "$wt" switch -q feat/x
g -C "$repo" worktree add -q "$spaced" -b feat/s
g init -qb main "$other"

# Fake gh. FILES = changed files ("fail" = gh pr diff errors), REVIEWED = PR number with a review,
# CHECKS = exit code of gh pr checks (8 = pending).
mkdir "$tmp/bin"
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
[ -z "${GH_LOG:-}" ] || echo "$*" >>"$GH_LOG"
# COMMENT = the only comment on the pull request; the guard's own --jq filter reads it.
case "$*" in "pr view"*comments*) [ -n "${COMMENT:-}" ] && { jq -n --arg b "$COMMENT" '{comments: [{body: $b}]}' | jq -r "${@: -1}"; exit; } ;; esac
case "$*" in
  "repo view"*) echo false ;;
  "pr view"*headRefOid*) echo abc1234 ;;
  "pr view"*comments*) [ "$3" = "${REVIEWED:-}" ] && echo 1 || echo 0 ;;
  "pr diff"*) [ "${FILES:-}" = fail ] && exit 1; printf '%s\n' ${FILES:-} ;;
  "pr checks"*) exit "${CHECKS:-0}" ;;
esac
EOF
chmod +x "$tmp/bin/gh"

fail=0
# t <expected exit, or "ask"> <cwd> <command>
t() {
  local json rc out
  if command -v jq >/dev/null 2>&1; then
    json=$(jq -n --arg c "$3" --arg d "$2" '{cwd: $d, tool_input: {command: $c}}')
  else
    json=$(python3 -c 'import json,sys; print(json.dumps({"cwd": sys.argv[2], "tool_input": {"command": sys.argv[1]}}))' "$3" "$2")
  fi
  printf '%s' "$json" | PATH="$tmp/bin:$PATH" CLAUDE_PROJECT_DIR="$repo" bash "$guard" >"$tmp/out" 2>/dev/null; rc=$?
  out=$(cat "$tmp/out")
  [[ $rc == 0 && $out == *'"permissionDecision":"ask"'* ]] && rc=ask
  [ "$rc" = "$1" ] || { echo "FAIL guard: exit $rc, wanted $1 (in ${2##*/}): $3"; fail=1; }
}

# Branch is judged where the command runs (main checkout is on main, worktrees are not).
t 2 "$repo" 'git commit -m x'
t 2 "$repo" 'git push'
t 0 "$wt"   'git commit -m x'
t 0 "$wt"   'git push -u origin feat/x'
t 0 "$repo" "git -C $wt commit -m x"
t 0 "$repo" 'git -C ../wt commit -m x'
t 0 "$repo" "cd $wt && git commit -m x"
t 0 "$repo" "git -C \"$spaced\" commit -m x"
t 2 "$wt"   "git -C $repo commit -m x"
t 2 "$wt"   "cd $repo && git add a && git commit -m x"
t 2 "$wt"   "git -C \"\$SOMEWHERE\" commit -m x"
t 0 "$other" 'git commit -m x'
t 0 "$wt"   'git commit -m "fix: a; cd /nowhere && git push upstream x"'

# Forced branch deletes, switches that discard work.
for c in 'git branch -D x' 'git branch --delete --force x' 'git branch -d -f x' \
         'git branch -df x' 'git branch --force -d x' \
         'git switch -f feat/y' 'git switch --discard-changes feat/y'; do t 2 "$wt" "$c"; done
for c in 'git branch -d x' 'git branch --delete x' 'git branch -d fix/a-f' \
         'git switch -c feat/y' 'git switch main'; do t 0 "$wt" "$c"; done

# A switch to the default branch earlier in the command counts for later commits and pushes.
for c in 'git switch main && git commit -m x' 'git checkout main; git commit -m x' \
         'git switch main && git push' 'git switch -C main && git commit -m x' \
         'git checkout -B main origin/main && git commit -m x' '(git switch main) && git commit -m x' \
         'git switch main && git checkout README.md && git commit -m x' \
         'git switch - && git commit -m x' 'git switch -Cmain && git commit -m x' 'git checkout -Bmain && git commit -m x' \
         'git switch main && git switch feat/s && git switch - && git commit -m x' \
         'git switch main && git switch - && git switch - && git commit -m x' \
         'git checkout -t origin/main && git commit -m x' 'git checkout main -- && git commit -m x' \
         'git checkout main -- 2>&1 && git commit -m x'; do t 2 "$wt" "$c"; done
for c in 'git switch main && git pull' 'git switch main && git switch -c feat/y && git commit -m x' \
         'git switch main && git checkout feat/s && git commit -m x' \
         'git checkout main -- a && git commit -m x' 'git switch --detach main && git commit -m x' \
         "git -C $repo switch main && git commit -m x" \
         'git switch main && git switch - && git commit -m x'; do t 0 "$wt" "$c"; done

# Quoted refspecs are read like unquoted ones.
for c in "git push origin 'HEAD:main'" 'git push origin "main"' "git push origin 'HEAD:refs/heads/master'" \
         "git push origin '+HEAD:feat/x'" "git push origin ':feat/x'"; do t 2 "$wt" "$c"; done
for c in "git push origin 'HEAD:feat/x'" "git push origin 'feat/main'" \
         "git push origin --push-option 'main' HEAD"; do t 0 "$wt" "$c"; done

# Discarding every local edit.
for c in 'git restore -- .' 'git checkout -- .' 'git checkout HEAD -- .' "git restore '.'" \
         'git restore --source=HEAD -- .' 'git restore --staged --worktree .' 'git restore -SW .' \
         'git restore -sS -- .' 'git checkout -- *' 'git restore *' 'git checkout -- ./*' 'git restore :/**' 'git checkout -- **' 'git restore :/*' 'git checkout -- ./**'; do t 2 "$wt" "$c"; done
for c in 'git restore --staged .' 'git restore --staged *' 'git restore -S -- .' 'git restore -- a.c' 'git checkout -- ./a.c'; do t 0 "$wt" "$c"; done

# Skipping commit hooks.
for c in 'git commit -n -m x' 'git commit -nm x' 'git commit -an -m x' 'git commit -m x -n' \
         "git commit '--no-verify' -m x" 'git commit --no-veri -m x' 'git commit --no-verif -m x' \
         'git push --no-veri origin x' 'git merge --no-verif x' 'git rebase --no-veri main' 'git pull --no-verify' 'git pull --no-veri origin main' \
         'git merge --no-verify-signatures --no-verify x' 'git am --no-verify p.patch' 'git am --no-veri p.patch' 'git am -n p.patch' 'git am -sn p.patch' 'git am -3n p.patch' \
         'git -C x am -n p.patch' 'git am -qn p.patch' 'git am -n' "git am '-n' p.patch"; do t 2 "$wt" "$c"; done
for c in 'git commit -m -n' 'git commit -mn' 'git commit -am "note -n"' 'git commit -F -n' \
         'git commit --message -n' 'git commit -uno -m x' 'git commit -m x -- -n' "git commit -m '--no-veri'" 'git commit --no-verbose -m x' 'git pull --no-verbose' 'git pull --verify' 'git pull origin main' \
         'git merge --no-verify-signatures x' 'git rebase --no-verify-signatures main' 'git pull --no-verify-signatures' 'git pull --no-verify-sig origin main' \
         'git am p.patch' 'git am -s p.patch' 'git am -3 p.patch' 'git am -C1 p.patch' 'git am -p0 p.patch' 'git am --no-verbose p.patch' 'git am -- -n' \
         'git am -sCn p.patch' 'git am -pn p.patch' 'git am -Sn p.patch' 'git am --directory=-n p.patch'; do t 0 "$wt" "$c"; done

# Redirecting hooks with -c.
for c in 'git -c core.hooksPath=/dev/null commit -m x' 'git -c core.hookspath=x commit -m x' 'git -c CORE.HOOKSPATH=x commit -m x' \
         'git -ccore.hooksPath=x commit -m x' 'git -cCore.HooksPath=x commit -m x' 'git -C . -c core.hooksPath=x commit -m x' \
         'git -c user.name=a -c core.hooksPath=x commit -m x' 'git --config-env=core.hooksPath=V commit -m x'; do t 2 "$wt" "$c"; done
for c in 'git -c user.name=a commit -m x' 'git -cuser.name=a commit -m x' 'git -c core.hooksPathX=x commit -m x' \
         'git commit -m "-c core.hooksPath=x"'; do t 0 "$wt" "$c"; done

# Pushes go to origin only.
for c in 'git push https://github.com/other/r.git feat/x' 'git push git@github.com:other/r.git feat/x' \
         'git push ../other feat/x' 'git push upstream feat/x' 'git push -u upstream feat/x' \
         'git push --repo=https://github.com/other/r.git' \
         'git push --repo=origin https://github.com/other/r.git feat/x' \
         "echo 'a << b'
git push upstream feat/x" \
         "cat >n <<E
don't
E
git push upstream feat/x"; do t 2 "$wt" "$c"; done
for c in 'git push' 'git push origin HEAD' 'git push -o ci.skip origin feat/x' \
         'git push 2>&1 | tail -n 3' 'git push git@github.com:me/r.git feat/x'; do t 0 "$wt" "$c"; done

# Merge gate.
export FILES='src/a.c' REVIEWED=5
t 0 "$wt" 'gh pr merge 5 --squash'
t 0 "$wt" 'gh pr merge -R me/r 5 --squash'
t 0 "$wt" 'gh -R me/r pr merge 5'
t 0 "$wt" 'gh pr merge --subject "fix: a 6 b" --body-file m 5'
t 2 "$wt" 'gh pr merge 6'
t 2 "$wt" 'gh pr merge -R me/r 6'
t 2 "$wt" 'gh -R me/r pr merge 6'
t 2 "$wt" 'gh pr merge --squash 6'
t 2 "$wt" 'gh pr merge 5 && gh pr merge 6'
# A push in the same command moves the head, so the merge gate would check the old commit.
t 2 "$wt" 'git push && gh pr merge 5'
t 2 "$wt" 'git push; gh pr merge 5'
t 2 "$wt" "bash -c 'git push && gh pr merge 5'"
t 0 "$wt" 'gh pr merge 5 && git push'
t 0 "$wt" 'git push && gh pr merge --help'
t 2 "$wt" 'gh pr merge -R other/r 5'
t 2 "$wt" 'gh -Rother/r pr merge 5'
t 2 "$wt" 'gh pr merge https://github.com/other/r/pull/5'
FILES=fail      t 2 "$wt" 'gh pr merge 6'
FILES=''        t 2 "$wt" 'gh pr merge 6'
FILES='a.md'    t 0 "$wt" 'gh pr merge 6'

# A value glued to a short flag does not take the next word, here the PR number.
t 0 "$wt" 'gh pr merge -btext 5 --squash'
t 0 "$wt" 'gh pr merge -sb "a note" 5'

# --auto can merge at once, so it needs green checks like any merge.
t 0 "$wt" 'gh pr merge 5 --auto'
for c in 'gh pr merge 5' 'gh pr merge 5 --auto' 'gh pr merge --auto=true 5'; do
  CHECKS=1 t 2 "$wt" "$c"; CHECKS=8 t 2 "$wt" "$c"
done

# Text that only names a blocked command is not run, so it passes.
for c in "cat >n <<'E'
git reset --hard
git clean -fd
gh repo delete me/r
E" 'cat >n <<"E"
$(git reset --hard)
E' 'cat >n <<\E
`git reset --hard`
E' 'cat >n <<E
git reset --hard
"git push --force" don'\''t
\$(git reset --hard)
E' 'echo "a; git reset --hard"' "echo '\$(git reset --hard)'" 'echo "\$(git reset --hard) \`x\`"' \
         'git commit -m "x
git push --force"' 'git commit -m "mentions --no-verify; gh pr merge 1 --admin"' \
         'git status # && git reset --hard' 'echo "$(date) (git reset --hard)"' \
         'git commit -m "$(cat <<'\''E'\''
don'\''t run (git reset --hard) or `git clean -f`
E
)"'; do t 0 "$wt" "$c"; done

# The same commands are blocked where they do run.
for c in 'git reset --hard' 'git -C . reset --hard HEAD~1' 'git --no-pager reset --hard>log' \
         'echo "$(git reset --hard)"' 'echo "a $(cd . && git reset --hard) b"' \
         'echo "$(echo "$(git reset --hard)")"' 'echo "$( (true); git reset --hard)"' \
         'echo "`git reset --hard`"' 'echo `git reset --hard`' \
         'cat >n <<E
don'\''t $(git reset --hard)
E' 'cat >n <<-E
	`git reset --hard`
	E' 'git clean -fd' 'git clean -d --force' \
         'git push --force' 'git push -uf origin feat/x' 'git push --force-with-lease origin feat/x' \
         'git push --mirror' 'git push origin --delete x' 'git push --no-verify' \
         'git merge --no-verify x' 'git rebase --no-verify main' 'git pull --no-verify' \
         'gh repo delete me/r --yes' 'gh api -X DELETE repos/me/r' 'gh api -XDELETE repos/me/r' \
         'gh api --method=delete repos/me/r' \
         'gh api repos/me/r/branches/main/protection -X PUT' 'gh api repos/me/r/rulesets -f name=x' \
         'gh api repos/me/r/rulesets --input r.json'; do t 2 "$wt" "$c"; done
for c in 'git push origin feat/main' 'git clean -n' 'git clean -n -e -f' 'git reset --soft HEAD~1' \
         'git merge main' 'gh api repos/me/r/branches/main/protection' \
         'gh api repos/me/r/issues -f title=x'; do t 0 "$wt" "$c"; done

# "<<" in quotes or a comment opens no heredoc; here-strings and shifts have no body.
for c in "printf '%s\n' '<<E'
git reset --hard
cat <<E
E" 'true # <<E
git reset --hard
E' 'cat <<<E
git reset --hard
E' 'echo $((1<<n))
git reset --hard'; do t 2 "$wt" "$c"; done
# Every heredoc on a line is skipped, whatever its delimiter looks like.
for c in "cat <<'A' <<'B'
x
A
git reset --hard
B" "cat >n <<'EOF-end'
git reset --hard
EOF-end"; do t 0 "$wt" "$c"; done

# A redirection stuck to a word does not hide it.
for c in 'gh pr merge 5 --admin>out' 'gh repo delete>out me/r --yes' 'git clean --force>log' \
         'git reset>log --hard' 'git push origin main>log'; do t 2 "$wt" "$c"; done

# Field values are text, not the endpoint.
t 0 "$wt" "gh api repos/me/r/issues -f 'title=gh api repos/me/r/rulesets -X DELETE'"
t 0 "$wt" 'gh api repos/me/r/issues -F body=protection'

# $'...' ends at the first unescaped quote, and nothing inside it runs.
t 2 "$wt" "echo \$'it\\'s'; git reset --hard"
t 0 "$wt" "echo \$'it\\'s; git reset --hard \$(git clean -f)'"

# A redirection target is not the endpoint.
t 0 "$wt" 'gh api repos/me/r/issues -f title=x >rulesets.log'
t 0 "$wt" 'gh api repos/me/r/issues -f title=x > rulesets.log'
t 2 "$wt" 'gh api repos/me/r/rulesets -f name=x >out'

# A command after if, while, until or elif runs.
for c in 'if git reset --hard; then :; fi' 'while git clean -fd; do :; done' \
         'until git reset --hard; do :; done' 'if false; then :; elif git reset --hard; then :; fi'; do t 2 "$wt" "$c"; done
t 0 "$wt" 'if git status; then git push; fi'

# push -d deletes and --prune removes remote branches.
for c in 'git push -d origin x' 'git push origin -ud x' 'git push --prune origin'; do t 2 "$wt" "$c"; done
for c in 'git push --del origin x' 'git push --delet origin x' 'git push --mirr' 'git push --prun origin'; do t 2 "$wt" "$c"; done
for c in 'git push -n origin feat/x' 'git push origin -- -f' 'git push origin -- feat/x' 'git push --dry origin feat/x'; do t 0 "$wt" "$c"; done
# --no-ver is ambiguous with --no-verbose; git rejects it, so the guard lets it through.
t 0 "$wt" 'git commit --no-ver -m x'
for c in 'git push -od origin feat/x' 'git push --dry-run origin feat/x'; do t 0 "$wt" "$c"; done

# Commands run through a wrapper are checked like plain ones.
for c in 'sudo git reset --hard' 'sudo -u root git clean -fd' 'env -i git push --force' \
         'env -u HOME X=1 git reset --hard' 'timeout 20m git reset --hard' \
         'timeout -k 5 --signal=INT 20m git reset --hard' 'nohup git reset --hard' \
         '/usr/bin/git reset --hard' 'xargs git reset --hard' 'xargs -n 1 -I {} git clean -f {}' \
         'sudo env X=1 timeout 5 bash -c "git reset --hard"'; do t 2 "$wt" "$c"; done
for c in 'sudo -u git ls' 'timeout 5 git status' 'command -v git' 'env X=1 git status' \
         'git branch --merged | grep -v main | xargs git branch -d' 'rg -f pat -l | xargs git branch -d'; do t 0 "$wt" "$c"; done

# A quote inside a heredoc body does not hide the command after it.
t 2 "$wt" "bash <<'E'
echo don't
E
git reset --hard"

# So are commands given to a shell as an argument.
for c in 'bash -c "git reset --hard"' "sh -ec 'git reset --hard'" 'bash -o pipefail -c "git reset --hard"' \
         '/bin/bash -lc "true; git reset --hard"' "bash -c 'bash -c \"git reset --hard\"'" 'bash -c "git reset --hard >log"' \
         "bash -c 'true
git reset --hard'" "bash -c \$'true\\ngit reset --hard'" 'eval "git reset --hard"' 'eval git reset --hard'; do t 2 "$wt" "$c"; done
for c in "bash -c \"echo 'git reset --hard'\"" 'bash script.sh' 'bash script.sh "git reset --hard"' \
         'echo "git reset --hard" | grep x' 'echo "git reset --hard"; bash' 'echo "git reset --hard" | bash script.sh' \
         "cat >n.sh <<'E'
git reset --hard
E"; do t 0 "$wt" "$c"; done

# A cd in another shell stays there; one in eval carries on.
t 2 "$wt" "bash -c \"cd $repo && git commit -m x\""
t 2 "$wt" "eval \"cd $repo\"; git commit -m x"
t 0 "$wt" "bash -c \"cd $repo\"; git commit -m x"
t 2 "$wt" 'bash -c "git switch main" && git commit -m x'

# A ")" that ends a case pattern does not end the substitution around it.
for c in 'echo "$(case a in a) true;; esac; git reset --hard)"' \
         'echo "$(case a in a) git reset --hard;; esac)"' \
         'echo "$(if true; then case a in b|a) true ;; esac; fi; git reset --hard)"' \
         'case a in a) git reset --hard;; esac' \
         'echo "$(case a in (a) true;; esac)"; git reset --hard'; do t 2 "$wt" "$c"; done
t 0 "$wt" 'echo "$(case a in a) true;; esac) git reset --hard"'
t 2 "$wt" "(cd $repo; case a in a) true;; esac; git commit -m x)"

# "<<" in arithmetic is a shift.
for c in 'echo $((1<<n))
git reset --hard
n' '((x = 1<<n))
git reset --hard
n' 'echo "$(( (1)<<n ))"
git reset --hard
n'; do t 2 "$wt" "$c"; done

# A quoted heredoc delimiter may hold spaces.
t 0 "$wt" "cat >n <<'END DOC'
git reset --hard
END DOC"
t 2 "$wt" "cat >n <<\"END DOC\"
x
END DOC
git reset --hard"

# The value of --input and friends is not the endpoint.
t 0 "$wt" 'gh api repos/me/r/issues --input protection.json'
t 0 "$wt" 'gh api --hostname rulesets.example repos/me/r/issues -f title=x'
t 2 "$wt" 'gh api --input r.json repos/me/r/rulesets'

# "case" opens a statement only where a command starts.
for c in 'echo "$(echo then case)" && git reset --hard' \
         'echo "$(if case a in a) true;; esac; then git reset --hard; fi)"'; do t 2 "$wt" "$c"; done
# --all, ':' and wildcard refspecs push the default branch without naming it.
for c in 'git push --all origin' 'git push --al origin' 'git push --branches origin' 'git push --b origin' \
         'git push origin :' 'git push origin +:' "git push origin 'refs/heads/*:refs/heads/*'" \
         'git push origin refs/heads/*' 'git push origin -- :' 'git push origin refs/heads/mai?' \
         'git push origin refs/heads/[m]ain'; do t 2 "$wt" "$c"; done
for c in 'git push --atomic origin feat/x' 'git push origin HEAD:feat/x'; do t 0 "$wt" "$c"; done

# On the default branch, switch -c then commit is let through; nothing else may sit in between.
for c in 'git switch -c x1 && git commit -m y' 'git switch -qc x2 && git add -A && git commit -qm "a message"' \
         'git checkout -qb x3 && git commit -m y' \
         $'git switch -c x4 && git commit -m "$(cat <<\'EOF\'\nit\'s; a || b\nEOF\n)"' \
         "git switch -c x5 && git commit -m 'a && b; \$(c)'"; do t 0 "$repo" "$c"; done
for c in 'git switch -c x; git commit -m y' 'git switch -c x || git commit -m y' \
         'git switch -c x && git commit -m a || git commit -m b' $'git switch -c x && git commit -m a\ngit commit -m b' \
         'git switch -c x && git commit -m "$(git switch -q @{-1})"' 'git switch -c x && git rebase HEAD main && git commit -m y' \
         'git switch -c x && (git switch -q @{-1}) && git commit -m y' \
         $'git switch -c x && git commit -m "$(cat <<\'EOF\'\nm\nEOF\n)"; git commit -m b'; do t 2 "$repo" "$c"; done
for c in 'git switch -qc main && git commit -m y' 'git switch -q main && git commit -m y'; do t 2 "$wt" "$c"; done

# am, cherry-pick, revert and merge make commits too.
for c in 'git am --no-v x.patch' 'git am --no-ve x.patch' 'git am --no-ver x.patch' 'git am --directory sub -n x.patch' \
         'git switch -q main && git am x.patch' 'git switch -q main && git cherry-pick abc'; do t 2 "$wt" "$c"; done
for c in 'git am --continue' 'git am --verify x.patch' 'git am -C1n x.patch' 'git am --exclude -n x.patch'; do t 0 "$wt" "$c"; done
for c in 'git am x.patch' 'git -C . am x.patch' 'git am --continue' 'git am --skip' 'git am -- --abort' \
         'git am --exclude --abort x.patch'; do t 2 "$repo" "$c"; done
for c in 'git am --abort' 'git am --quit' 'git am --show-current-patch' 'git am --show-current-patch=diff'; do t 0 "$repo" "$c"; done
for sub in cherry-pick revert; do
  for c in "git $sub abc" "git -C . $sub abc" "git $sub --continue" "git $sub --skip" "git $sub -Xn abc" \
           "git $sub --strategy-option -n abc"; do t 2 "$repo" "$c"; done
  for c in "git $sub --abort" "git $sub --quit" "git $sub -n abc" "git $sub -en abc" "git $sub --no-commit abc" \
           "git $sub -s -n abc"; do t 0 "$repo" "$c"; done
  t 0 "$wt" "git $sub abc"
done
for c in 'git merge feat' 'git merge --no-ff feat' 'git merge --continue' 'git merge -n feat' \
         'git merge -m --ff-only feat'; do t 2 "$repo" "$c"; done
for c in 'git merge --ff-only origin/main' 'git merge --abort' 'git merge --quit' 'git merge --no-commit feat' \
         'git merge --squash feat' 'git pull'; do t 0 "$repo" "$c"; done

# Force switches and checkouts, grouped or shortened.
for c in 'git switch -qf main' 'git switch -fq main' 'git switch -qfc z' 'git switch --disc main' \
         'git switch --di main' 'git checkout -f main' 'git checkout -qf main' 'git checkout --force main'; do t 2 "$wt" "$c"; done
for c in 'git switch -qc fix-1' 'git switch -qcfix-2' 'git switch -Cfix-3' 'git switch --force-create z' \
         'git switch --detach main' 'git checkout -qbfix-4' 'git checkout -- -f'; do t 0 "$wt" "$c"; done

# Writes to the owner's other repositories ask first; anyone else's are refused.
for c in 'gh issue create -R me/other --title t --body b' 'gh issue comment 3 --repo=github.com/Me/other --body b' \
         'gh issue comment https://github.com/me/other/issues/3 --body b' 'gh pr close 3 -Rme/other' \
         'gh issue edit 12 https://github.com/me/other/issues/13 --add-label bug'; do t ask "$wt" "$c"; done
for c in 'gh issue list -R me/other' 'gh issue create -R me/r --title t --body b' \
         'gh issue close 1 -c "see https://github.com/them/r/issues/1"' \
         'gh issue close 1 --duplicate-of https://github.com/them/r/issues/2' \
         'gh issue close 1 --duplicate-of=https://github.com/them/r/issues/2'; do t 0 "$wt" "$c"; done
for c in 'gh issue create -R them/r --title t' 'gh pr comment https://github.com/them/r/pull/3 --body b' \
         'gh pr comment https://github.com/them/r/pull/3 -R me/other --body b' \
         'gh issue create -R example.com/me/other --title t' 'gh issue create -R me/other --title t && git push --force' \
         'gh issue edit 12 https://github.com/them/r/issues/13 --add-label bug' \
         'gh issue close --comment Done https://github.com/them/r/issues/1' \
         'gh issue close -c Done https://github.com/them/r/issues/1' \
         'gh pr comment "https://github.com/them/r/pull/1?x=/me/r/" --body b' \
         'gh issue close https://example.com/me/r/issues/1' 'gh pr merge 5 -R me/other --admin'; do t 2 "$wt" "$c"; done
for c in 'gh pr review 7 --approve -R me/other' 'gh issue delete 7 --yes -R me/other'; do t ask "$wt" "$c"; done
t 2 "$wt" 'gh pr review 7 --approve -R them/r'
# On pr review, -c and --comment take no value, so they hide neither a URL nor -R.
for c in 'gh pr review -b x -c https://github.com/me/other/pull/7' 'gh pr review -b x --comment https://github.com/me/other/pull/7' \
         'gh pr review 7 -b x -c -R me/other'; do t ask "$wt" "$c"; done
t 2 "$wt" 'nohup -- git reset --hard'
t ask "$wt" 'gh issue close 1 -R me/one && gh issue close 2 -R me/two'
grep -q 'to: me/one me/two' "$tmp/out" || { echo "FAIL guard: the prompt does not list both repositories"; fail=1; }
# The merge gate reads the repository it merges in.
GH_LOG="$tmp/gh.log" t ask "$wt" 'gh pr merge 5 -R me/other --squash'
grep -q 'pr checks 5 -R me/other' "$tmp/gh.log" || { echo "FAIL guard: the merge gate does not read the target repository"; fail=1; }

# Any comment starting with "Review: PASS <head7>" records a review.
if command -v jq >/dev/null 2>&1; then
  COMMENT='Review: PASS abc1234 (reviewed 0000000; RECOMMENDED fixes only)' t 0 "$wt" 'gh pr merge 6'
  COMMENT='Review: PASS 0000000' t 2 "$wt" 'gh pr merge 6'
fi

[ "$fail" = 0 ] && echo "ok   guard hook tests"
exit $fail
