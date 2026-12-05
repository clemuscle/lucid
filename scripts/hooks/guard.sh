#!/usr/bin/env bash
# PreToolUse(Bash) : bloque les commandes destructrices ou de contournement, quel que soit le mode.
# Merge et tag de release : autorisés seulement si .ai/config.json autonomy.merge / autonomy.release vaut true.
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 2
read -r MERGE RELEASE CMD < <(node -e '
  let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
    let a = {}; try { a = JSON.parse(require("fs").readFileSync(".ai/config.json", "utf8")).autonomy || {}; } catch {}
    let c = ""; try { c = JSON.parse(s).tool_input.command || ""; } catch {}
    console.log(+!!a.merge, +!!a.release, c.replace(/\n/g, " "));
  })')
deny(){ echo "Bloqué par guard.sh : $1" >&2; exit 2; }
case "$CMD" in
  *"--no-verify"*)                deny "contournement des hooks git";;
  *"push --force"*|*"push -f"*)    deny "push forcé";;
  *"git push"*" main"*|*"git push"*":main"*)
                                   deny "push direct sur main : passe par une PR/MR";;
  *"rm -rf /"*|*"rm -rf ~"*|*"rm -rf ."*) deny "suppression massive";;
  *"terraform apply"*|*"tofu apply"*|*"terraform destroy"*|*"tofu destroy"*|*"kubectl delete"*|*"helm uninstall"*)
                                   deny "action infra : passe par la pipeline";;
  *"vision-approve"*|*"vision.mjs approve"*|*".vision.lock"*)
                                   deny "l'approbation de la vision est réservée à l'humain";;
  *"board/backlog.json"*|*"board/board.json"*)
    [[ "$CMD" == *"scripts/board.mjs"* ]] || deny "écris le board via scripts/board.mjs";;
  *"gh pr merge"*|*"glab mr merge"*)
    [ "$MERGE" = 1 ] || deny "merge réservé à l'humain (autonomy.merge: false)";;
  *"git tag v"*|*"git push"*" v"[0-9]*|*"git push"*"--tags"*|*"gh release create"*|*"glab release create"*)
    [ "$RELEASE" = 1 ] || deny "tag de release (= déploiement prod) réservé à l'humain (autonomy.release: false)";;
esac
exit 0
