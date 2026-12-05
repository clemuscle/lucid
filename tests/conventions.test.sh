#!/usr/bin/env bash
# git-conventions.sh : noms de branche (trunk-based) et messages de commit.
source "$(dirname "$0")/lib.sh"
b(){ B="$2" bash -c 'git(){ echo "$B"; }; export -f git; bash "$1" branch' _ "$ROOT/scripts/hooks/git-conventions.sh" >/dev/null 2>&1
     eq "$1" "$?" "branche $2"; }
b 0 main
b 0 feat/US-12-export-csv
b 0 fix/login-timeout
b 0 chore/update-lucid-2.0.0
b 0 chore/release-1.2.0
b 1 dev
b 1 release/1.0.0
b 1 hotfix/1.0.1
b 1 Feat/x
b 1 feature/x

M="$(tmp)/msg"
m(){ printf '%b' "$2" > "$M"; bash "$ROOT/scripts/hooks/git-conventions.sh" msg "$M" >/dev/null 2>&1; eq "$1" "$?" "message « ${2%%\\n*} »"; }
m 0 'feat(export): ajoute l export csv\n\n- endpoint\n\nRefs: US-1'
m 0 'refactor!: change le socle'
m 1 'Ajoute un truc'
m 1 'feat: Ajoute en majuscule'
m 1 'feat: finit par un point.'
m 1 'feat: sujet\nligne 2 non vide'
m 1 "feat: $(printf 'x%.0s' {1..70})"
finish
