# 0001. Trunk-based, CI comme seule DoD, posture « lazy senior dev »

| Statut | Date | Composant | Remplace | Remplacé par |
|---|---|---|---|---|
| Accepté | 2026-12-05 | transverse | — | — |

## Contexte
- Git flow `dev` → `release/*` → `main` : branches longues, double merge, environnements liés aux branches.
- `just check` (tests, scans) tournait en local (pre-push, porte DoD) : charge et risque sur la machine de la session.
- Les agents attendaient l'humain pour push, PR et suivi CI : beaucoup de manipulations humaines.
- Code produit par agents : tendance à la sur-ingénierie (abstractions, options, dépendances non demandées).

## Décision
- Trunk-based : branches courtes depuis `main`, PR vers `main`. Merge → non-prod ; tag `vX.Y.Z` → prod avec approbation.
- Environnements : `prod` + un non-prod minimum, config par surcharges (overlays, values, tfvars). Plus → accord humain.
- DoD = `just check` vert en CI sur HEAD (`scripts/ci.sh`, gh/glab). En local : `just quick` (fmt + lint) seulement.
- Agents autonomes sur la forge (push, PR, lecture et relance CI). Merge et tag réglables par projet :
  `.ai/config.json` `autonomy.merge|release` (défaut `false`), appliqué par `guard.sh`.
- Skill `engineering` (inspiré de ponytail, MIT) chargé par les agents qui produisent ou relisent du code ;
  `iac-conventions` remplacé par `delivery` (pas de skill par techno).
- CVE : Dependabot (GitHub) + scan planifié quotidien en CI.

## Alternatives rejetées
| Option | Pourquoi rejetée |
|---|---|
| Garder le git flow `dev`/`release` | Branches longues, conflits, env = branche ; contraire au choix humain |
| Rien en local, même fmt/lint | Allers-retours CI pour du formatage : plus lent et plus cher que quelques secondes en local |
| Preview éphémère par PR imposée | Dépend de l'infra de chaque projet ; reste une option du skill `delivery` |
| Skills par techno (docker, terraform…) | Multiplie les fichiers et les tokens ; l'expertise est portée par les agents |

## Conséquences
- Projets installés : l'`update` supprime `iac-conventions` ; plus de branche `dev` créée.
  La branche `dev` existante d'un projet est à supprimer par l'humain après merge.
- La porte DoD exige une forge configurée et `gh`/`glab` authentifié ; sinon elle échoue (fail-closed) et l'agent escalade.
- Le texte de `.ai/graph.json` (« Definition of Done : just check ») reste vrai : `just check` tourne en CI.
