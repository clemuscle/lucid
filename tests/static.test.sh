#!/usr/bin/env bash
# Syntaxe des scripts, JSON valides, config des harness synchronisée, board valide.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
for f in scripts/*.mjs; do node --check "$f" 2>/dev/null; eq 0 $? "node --check $f"; done
for f in scripts/*.sh scripts/hooks/*.sh tests/*.sh .devcontainer/*.sh; do bash -n "$f" 2>/dev/null; eq 0 $? "bash -n $f"; done
for f in .ai/config.json .ai/graph.json .ai/harness/*.json board/schema/*.json board/*.json package.json; do
  node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$f" 2>/dev/null; eq 0 $? "JSON $f"
done
node scripts/ai-sync.mjs --check >/dev/null 2>&1; eq 0 $? "ai-sync --check (lance just ai-sync)"
node scripts/install.mjs hashes --check >/dev/null 2>&1; eq 0 $? "known-hashes à jour (node scripts/install.mjs hashes)"
node scripts/board.mjs validate >/dev/null 2>&1; eq 0 $? "board.mjs validate"
for f in scripts/*.sh scripts/hooks/*.sh; do [ -x "$f" ]; eq 0 $? "exécutable $f"; done
finish
