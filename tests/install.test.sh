#!/usr/bin/env bash
# install.mjs : init et update sur des dépôts jetables.
source "$(dirname "$0")/lib.sh"
I="$ROOT/scripts/install.mjs"
inst(){ OUT="$(cd "$1" && node "$I" "${@:2}" 2>&1)"; }
commit(){ git -C "$1" add -A && git -C "$1" commit -q -m "chore: init"; }

# 1. dossier vide, sans git → git init + lucid en commit initial sur main
D="$(tmp)"; inst "$D" init; eq 0 $? "init dossier vide"
has "dépôt git créé" "$OUT" "git init annoncé"
eq main "$(git -C "$D" branch --show-current)" "reste sur main"
eq 1 "$(git -C "$D" rev-list --count HEAD)" "un seul commit (initial)"
[ -f "$D/.lucid-version" ]; eq 0 $? ".lucid-version"
has "aucun remote origin" "$OUT" "remote absent signalé"
hasnt "branch" "$(git -C "$D" branch --list 'chore/*')" "pas de branche de travail"

# 2. arbre sale → refus, rien d'écrit
D="$(repo)"; echo x > "$D/a"; inst "$D" init; eq 1 $? "arbre non propre refusé"
[ ! -e "$D/lucid.just" ]; eq 0 $? "rien écrit si refus"

# 3. node + pnpm + GitLab → recettes détectées, include GitLab créé, branche de travail
D="$(repo)"; echo '{"name":"x","scripts":{"lint":"eslint .","test":"vitest run","format":"prettier -w .","typecheck":"tsc --noEmit"}}' > "$D/package.json"
touch "$D/pnpm-lock.yaml"; git -C "$D" remote add origin git@gitlab.example.com:o/x.git; commit "$D"
inst "$D" init --dry-run; eq 0 $? "dry-run"; has "rien n'a été écrit" "$OUT" "dry-run n'écrit rien"
[ ! -e "$D/lucid.just" ]; eq 0 $? "dry-run : aucun fichier"
inst "$D" init; eq 0 $? "init node"
eq chore/integrate-lucid "$(git -C "$D" branch --show-current)" "branche de travail"
J="$(cat "$D/justfile")"
has "pnpm run lint" "$J" "lint détecté"; has "pnpm run typecheck" "$J" "typecheck détecté"
has "corepack enable && pnpm install --frozen-lockfile" "$J" "ci-setup pnpm"
has ".gitlab/lucid.gitlab-ci.yml" "$(cat "$D/.gitlab-ci.yml")" ".gitlab-ci.yml créé avec include"
hasnt "complète les recettes" "$OUT" "pas de recette à compléter"

# 4. go + GitHub + .gitlab-ci.yml existant → include ajouté dans la liste existante, recettes go
D="$(repo)"; echo "module x" > "$D/go.mod"; printf 'include:\n  - local: other.yml\n' > "$D/.gitlab-ci.yml"
git -C "$D" remote add origin https://github.com/o/x.git; commit "$D"
inst "$D" init; eq 0 $? "init go"
has "go test ./..." "$(cat "$D/justfile")" "test go"
G="$(cat "$D/.gitlab-ci.yml")"; has "lucid.gitlab-ci.yml" "$G" "include ancré"; has "other.yml" "$G" "include existant gardé"
has "just forge-protect" "$OUT" "protection de la forge proposée"

# 5. justfile existant → seulement l'import, recettes du projet intactes
D="$(repo)"; printf 'set shell := ["bash", "-c"]\ntest:\n    make test\n' > "$D/justfile"; commit "$D"
inst "$D" init; eq 0 $? "init justfile existant"
J="$(cat "$D/justfile")"; has "import 'lucid.just'" "$J" "import ajouté"; has "make test" "$J" "recette du projet gardée"
has "recette « lint » absente" "$OUT" "recettes manquantes signalées"

# 6. update : retire les anciens fichiers de lucid, puis rien à faire
git -C "$D" switch -q main; git -C "$D" merge -q --ff-only chore/integrate-lucid
mkdir -p "$D/.ai/skills/iac-conventions"; printf -- '---\nname: iac-conventions\ndescription: x\n---\nold\n' > "$D/.ai/skills/iac-conventions/SKILL.md"
# posé par l'install précédente (manifeste) → intact, donc supprimé ; un fichier retiré mais modifié serait gardé
node -e 'const [f,h]=process.argv.slice(1),m=JSON.parse(require("fs").readFileSync(f));m[".ai/skills/iac-conventions/SKILL.md"]=h;require("fs").writeFileSync(f,JSON.stringify(m))' "$D/.ai/lucid-manifest.json" "$(git -C "$D" hash-object .ai/skills/iac-conventions/SKILL.md)"
(cd "$D" && node scripts/ai-sync.mjs >/dev/null); commit "$D"
inst "$D" update; eq 0 $? "update"
[ ! -e "$D/.ai/skills/iac-conventions" ] && [ ! -e "$D/.claude/skills/iac-conventions" ]; eq 0 $? "skill retiré supprimé partout"
git -C "$D" switch -q main; git -C "$D" merge -q --ff-only "$(git -C "$D" branch --list 'chore/update-lucid-*' --format='%(refname:short)')"
inst "$D" update; eq 0 $? "update à jour"; has "déjà à jour" "$OUT" "rien à faire"

# 7. fichiers de lucid modifiés dans le projet : gardés, version de lucid dans .lucid-merge/
D="$(repo)"; mkdir -p "$D/scripts"; echo "// release du projet" > "$D/scripts/release.mjs"; commit "$D"
inst "$D" init; eq 0 $? "init avec un fichier du projet au chemin de lucid"
eq "// release du projet" "$(cat "$D/scripts/release.mjs")" "fichier du projet gardé"
cmp -s "$ROOT/scripts/release.mjs" "$D/.lucid-merge/scripts/release.mjs"; eq 0 $? "version de lucid dans .lucid-merge"
has "à fusionner" "$(git -C "$D" log -1 --format=%b)" "commit signale la fusion"
has "scripts/release.mjs" "$OUT" "fichier à fusionner listé"
has "merge-check" "$(cat "$D/lucid.just")" "just check bloque tant que .lucid-merge existe"
[ -f "$D/.ai/lucid-manifest.json" ]; eq 0 $? "manifeste écrit"
# fusion faite (le projet garde sa version), puis update : lucid inchangé → rien à refusionner
git -C "$D" switch -q main; git -C "$D" merge -q --ff-only chore/integrate-lucid
git -C "$D" rm -rq .lucid-merge; git -C "$D" commit -qm "chore: fusionne lucid"
M="$D/.ai/lucid-manifest.json"
# un fichier intact (contenu posé par la dernière install, d'après le manifeste) est remplacé
echo "// ancienne version de lucid" > "$D/scripts/vision.mjs"
node -e 'const [f,h]=process.argv.slice(1),m=JSON.parse(require("fs").readFileSync(f));m["scripts/vision.mjs"]=h;require("fs").writeFileSync(f,JSON.stringify(m))' "$M" "$(git -C "$D" hash-object scripts/vision.mjs)"
# un fichier modifié à la main que lucid n'a pas changé depuis → gardé, rien à fusionner
echo "# perso" >> "$D/scripts/ci.sh"; commit "$D"
inst "$D" update; eq 0 $? "update avec manifeste"
cmp -s "$ROOT/scripts/vision.mjs" "$D/scripts/vision.mjs"; eq 0 $? "fichier intact remplacé"
eq "// release du projet" "$(cat "$D/scripts/release.mjs")" "fichier fusionné gardé"
[ ! -e "$D/.lucid-merge/scripts/release.mjs" ]; eq 0 $? "lucid inchangé : pas de nouvelle fusion"
has "# perso" "$(cat "$D/scripts/ci.sh")" "modif locale gardée"
[ ! -e "$D/.lucid-merge/scripts/ci.sh" ]; eq 0 $? "modif locale, lucid inchangé : rien à fusionner"
finish
