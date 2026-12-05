#!/usr/bin/env bash
# Statut CI du commit courant, lu sur la forge (rien n'est exécuté en local).
# Usage : ci.sh [wait]   Sortie : 0 vert · 1 rouge · 3 en cours, absent ou non poussé.
set -uo pipefail
SHA="$(git rev-parse HEAD)" BR="$(git branch --show-current)"
WAIT="${1:-}" DEADLINE=$((SECONDS + ${CI_WAIT_MINUTES:-30} * 60))

if ! git branch -r --contains "$SHA" 2>/dev/null | grep -q .; then
  echo "⏳ $SHA n'est pas poussé : push la branche d'abord"; exit 3
fi

status() {  # → success | failure | pending, plus une URL
  case "$(git remote get-url origin 2>/dev/null)" in
    *github.com*)
      gh run list --commit "$SHA" --json status,conclusion,url -L 50 | node -e '
        const r = JSON.parse(require("fs").readFileSync(0, "utf8"));
        const ok = ["success", "skipped", "neutral"];
        const s = !r.length || r.some((x) => x.status !== "completed") ? "pending"
          : r.every((x) => ok.includes(x.conclusion)) ? "success" : "failure";
        console.log(s, (r.find((x) => !ok.includes(x.conclusion)) || r[0] || {}).url || "")';;
    *)  # GitLab (gitlab.com ou auto-hébergé). shortcut: suppose glab ≥ 1.40 (`ci get -F json`), non testé ici.
      glab ci get -b "$BR" -F json 2>/dev/null | node -e '
        let p = {}; try { p = JSON.parse(require("fs").readFileSync(0, "utf8")); } catch {}
        const sha = process.argv[1];
        const s = p.sha !== sha ? "pending" : p.status === "success" ? "success"
          : ["failed", "canceled"].includes(p.status) ? "failure" : "pending";
        console.log(s, p.web_url || "")' "$SHA";;
  esac
}

while :; do
  read -r S URL < <(status)
  case "$S" in
    success) echo "✓ CI verte ($SHA) $URL"; exit 0;;
    failure) echo "✗ CI rouge ($SHA) $URL"; exit 1;;
  esac
  [ "$WAIT" = wait ] && (( SECONDS < DEADLINE )) || { echo "⏳ CI en cours ou absente ($SHA) $URL"; exit 3; }
  sleep 20
done
