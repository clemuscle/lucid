#!/usr/bin/env bash
# ci.sh : statut CI lu sur la forge, avec de faux gh / glab.
source "$(dirname "$0")/lib.sh"
R="$(repo)"; git -C "$R" commit -q --allow-empty -m "chore: init"; SHA="$(git -C "$R" rev-parse HEAD)"
export CI_POLL_SECONDS=0 CI_NO_RUN_SECONDS=0 CI_WAIT_MINUTES=1

# run <forge github|gitlab> <json> [wait] → code de sortie ; sortie dans $OUT
run(){
  local url; [ "$1" = github ] && url=https://github.com/o/r.git || url=git@gitlab.example.com:o/r.git
  git -C "$R" remote set-url origin "$url"   # set-url : garde les refs distantes (commit « poussé »)
  OUT="$(cd "$R" && JSON="$2" bash -c 'gh(){ printf "%s" "$JSON"; }; glab(){ printf "%s" "$JSON"; }; export -f gh glab; bash "$1" "$2"' _ "$ROOT/scripts/ci.sh" "${3:-}")"
}

git -C "$R" remote add origin https://github.com/o/r.git
run github '[]'; eq 3 $? "non poussé"; has "pas poussé" "$OUT" "message non poussé"
git -C "$R" update-ref refs/remotes/origin/main HEAD

run github '[{"status":"completed","conclusion":"success","url":"u"},{"status":"completed","conclusion":"skipped","url":"v"}]'; eq 0 $? "gh vert (un job ignoré)"
run github '[{"status":"completed","conclusion":"success","url":"u"},{"status":"completed","conclusion":"failure","url":"bad"}]'; eq 1 $? "gh rouge"
has bad "$OUT" "gh rouge : URL du run en échec"
run github '[{"status":"in_progress","conclusion":"","url":"u"}]'; eq 3 $? "gh en cours"
run github '[]'; eq 3 $? "gh aucun run"
run github '[{"status":"completed","conclusion":"skipped","url":"u"}]'; eq 3 $? "gh tout ignoré ≠ vert"
run github '[]' wait; eq 3 $? "gh wait sans run : abandon rapide"; has "aucun run" "$OUT" "message aucun run"

run gitlab "{\"sha\":\"$SHA\",\"status\":\"success\",\"web_url\":\"u\"}"; eq 0 $? "glab vert"
run gitlab "{\"sha\":\"$SHA\",\"status\":\"manual\"}"; eq 0 $? "glab manual (attend un job manuel) = vert"
run gitlab "{\"sha\":\"$SHA\",\"status\":\"failed\"}"; eq 1 $? "glab rouge"
run gitlab "{\"sha\":\"$SHA\",\"status\":\"running\"}"; eq 3 $? "glab en cours"
run gitlab '{"sha":"autre","status":"success"}'; eq 3 $? "glab pipeline d'un autre commit"
run gitlab "{\"sha\":\"$SHA\",\"status\":\"skipped\"}"; eq 3 $? "glab ignoré ≠ vert"
finish
