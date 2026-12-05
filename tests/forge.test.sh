#!/usr/bin/env bash
# forge-protect.sh --dry-run : appels attendus, avec de faux gh / glab.
source "$(dirname "$0")/lib.sh"
R="$(repo)"
fp(){ OUT="$(cd "$R" && bash -c '
  gh(){ case "$*" in "repo view"*) echo o/r;; "api user"*) echo 42;; *"rulesets --jq"*) echo "${RS_ID:-}";; esac; }
  glab(){ :; }; export -f gh glab; bash "$1" --dry-run "${@:2}"' _ "$ROOT/scripts/forge-protect.sh" "$@" 2>&1)"; }

git -C "$R" remote add origin https://github.com/o/r.git
fp; eq 0 $? "github dry-run"
has "POST repos/o/r/rulesets" "$OUT" "ruleset créé"
has '"context":"check"' "$OUT" "check requis par défaut"
has '"required_approving_review_count":0' "$OUT" "0 approbation par défaut"
has "refs/tags/v*" "$OUT" "tags v* protégés"
has '"id":42' "$OUT" "approbateur de production = utilisateur courant"
has '"name":"v*","type":"tag"' "$OUT" "prod déployée depuis les tags"
RS_ID=7 LUCID_REVIEWS=1 fp socle lint
has "PUT repos/o/r/rulesets/7" "$OUT" "ruleset existant mis à jour (idempotent)"
has '[{"context":"socle"},{"context":"lint"}]' "$OUT" "checks passés en argument"
has '"required_approving_review_count":1' "$OUT" "LUCID_REVIEWS"

git -C "$R" remote set-url origin git@gitlab.example.com:o/r.git
fp; eq 0 $? "gitlab dry-run"
has "projects/:id/protected_branches" "$OUT" "main protégée"
has "only_allow_merge_if_pipeline_succeeds=true" "$OUT" "pipeline verte obligatoire"
has "projects/:id/protected_tags" "$OUT" "tags protégés"
git -C "$R" remote remove origin
fp; eq 1 $? "sans remote : échec explicite"
finish
