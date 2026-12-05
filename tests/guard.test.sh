#!/usr/bin/env bash
# guard.sh : ce qui est bloqué (2) ou permis (0), selon .ai/config.json autonomy.
source "$(dirname "$0")/lib.sh"
R="$(repo)"; mkdir -p "$R/.ai"; cp "$ROOT/.ai/config.json" "$R/.ai/config.json"
g(){ (cd "$R" && node -e 'console.log(JSON.stringify({tool_input:{command:process.argv[1]}}))' "$2" \
      | bash "$ROOT/scripts/hooks/guard.sh" 2>/dev/null); eq "$1" "$?" "$2"; }

# push et branches
g 0 "git push -u origin feat/US-1-x"
g 0 "git push -u origin feat/main-menu"
g 0 "git push -u origin refactor/x && gh pr create --base main --fill"
g 2 "git push origin main"
g 2 "git push origin HEAD:main"
g 2 "git push origin +main"
g 2 "git push origin refs/heads/main"
g 2 "git status && git push origin main"
g 2 "printf x
git push origin main"
g 2 "git push --force origin feat/x"
g 2 "git push origin feat/x --force"
g 2 "git push origin x --force-with-lease"
g 2 "git push -f origin feat/x"
g 2 "git commit --no-verify -m x"
# merge et release (autonomy false par défaut)
g 2 "gh pr merge 12 --squash"
g 2 "echo ok; gh pr merge 1"
g 2 "glab mr merge 3"
g 0 "gh pr view 3 && echo merge"
g 2 "git tag v1.2.0"
g 2 "git tag -a v1.0.0 -m x"
g 0 "git tag -l"
g 2 "git push origin v1.2.0"
g 2 "git push --tags"
g 2 "gh release create v1.0.0"
g 2 "git push --follow-tags"
g 2 "git push origin 'v1.2.0'"
g 2 'git push origin "v1.2.0"'
g 2 "git tag 'v1.2.0'"
g 2 "gh api repos/o/r/git/refs --method POST --field ref=refs/tags/v1.0.0"
g 2 "glab api projects/1/repository/tags --method POST -f tag_name=v1.0.0 -f ref=main"
g 0 "gh api repos/o/r/git/refs/tags"
# forge, infra, board, vision
g 0 "gh pr create --base main --fill"
g 0 "gh run rerun 123 --failed"
g 0 "glab ci retry 42"
g 2 "tofu apply"
g 2 "kubectl delete ns x"
g 2 "echo x > board/board.json"
g 0 "node scripts/board.mjs status"
g 2 "node scripts/vision.mjs approve"
g 2 "rm -rf /"
# autonomy à true : merge et tag permis, push sur main toujours bloqué
node -e 'const f=process.argv[1],c=JSON.parse(require("fs").readFileSync(f));c.autonomy={merge:true,release:true};require("fs").writeFileSync(f,JSON.stringify(c))' "$R/.ai/config.json"
g 0 "gh pr merge 12 --squash --auto"
g 0 "git tag v1.2.0"
g 2 "git push origin main"
finish
