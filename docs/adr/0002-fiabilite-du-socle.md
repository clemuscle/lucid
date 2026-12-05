# 0002. Fiabilité du socle : tests, protection de la forge, profil lite, versions

| Statut | Date | Composant | Remplace | Remplacé par |
|---|---|---|---|---|
| Accepté | 2026-12-05 | transverse | — | — |

## Contexte
- Aucun test du socle : 4 bugs trouvés en une relecture (branche à points refusée, push forcé mal détecté,
  fichiers obsolètes jamais supprimés, setup CI écrasé à l'update), tous propagés à chaque projet.
- `guard.sh` lit le texte des commandes : contournable, c'est un filet, pas une barrière.
- Process complet trop lourd pour un petit outil, en contradiction avec la posture « lazy senior dev ».
- `npx github:clemuscle/lucid` installe l'état courant de `main` : deux installs peuvent différer sans le savoir.
- CI des gabarits non épinglée ; `ci.sh` comptait un run tout ignoré comme vert ; `po` sur le tier le moins cher.

## Décision
- Tests du socle en bash + node, sans dépendance (`tests/`, `npm test`), CI `socle.yml`. Non copiés dans les projets.
- `just forge-protect` : rulesets GitHub (main via PR + check requis, tags `v*` réservés aux admins, environnement
  `production` avec approbation) ou protections GitLab équivalentes. Idempotent, `--dry-run`.
- Profil `lite` dans `.ai/config.json`, choisi au `/grill` : 12 sections de vision, process allégé, mêmes garde-fous.
- Versions taguées `vX.Y.Z` + `CHANGELOG.md` ; installation documentée avec `#vX.Y.Z`.
- Actions par SHA, outils par version ; `ci.sh` : « tout ignoré » ≠ vert ; `po` au tier `mid`.

## Alternatives rejetées
| Option | Pourquoi rejetée |
|---|---|
| Framework de test (bats, vitest) | Nouvelle dépendance pour ~200 lignes de tests shell |
| Profil lite sans board | `loop.mjs`, le graphe et les agents dépendent du board ; l'alléger suffit |
| Garde-fou plus malin (parseur shell) | Reste contournable ; la forge est la vraie barrière |
| Publier sur npm | Compte, jeton et process de publication en plus ; les tags GitHub suffisent |

## Conséquences
- Toute modification du socle passe `npm test` en CI avant merge.
- La forge ne distingue l'agent de l'humain que si l'agent a son propre jeton sans rôle admin.
- GitLab : `forge-protect` et `ci.sh` testés avec un faux `glab` seulement ; à valider sur un vrai projet GitLab.
- Le tag `v2.0.0` est posé par l'humain après le merge.
