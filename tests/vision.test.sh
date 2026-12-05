#!/usr/bin/env bash
# vision.mjs : profils lite / full.
source "$(dirname "$0")/lib.sh"
errs(){ MOD="$ROOT/scripts/vision.mjs" NAMES="$1" PROF="$2" node --input-type=module -e '
  const { checkVision } = await import(process.env.MOD);
  const T = "| A | B | C | D |\n|---|---|---|---|\n| a | b | c | d |";
  const body = { "Critères de succès": T, "Glossaire": T, "Risques": T, "Questions ouvertes": "Aucune.",
    "Non-objectifs": "- pas de mobile", "Exigences non fonctionnelles": "| E | Cible | M |\n|---|---|---|\n| p95 | 200 ms | k6 |" };
  const names = process.env.NAMES.split(",");
  const md = names.map((n) => `## ${n}\n${body[n] || "Contenu précis."}\n`).join("\n");
  console.log(checkVision(md, process.env.PROF).errors.length);'; }
LITE="Intention,Utilisateurs,Problème,Critères de succès,Périmètre MVP,Non-objectifs,Contraintes,Sécurité,Exploitation,Glossaire,Risques,Questions ouvertes"
eq 0 "$(errs "$LITE" lite)" "vision lite complète acceptée en lite"
[ "$(errs "$LITE" full)" -gt 0 ]; eq 0 $? "vision lite refusée en full (sections manquantes)"
[ "$(errs "${LITE/Sécurité,/}" lite)" -gt 0 ]; eq 0 $? "lite sans Sécurité refusée"
finish
