# 0003. L'update garde les adaptations du projet

| Statut | Date | Composant | Remplace | Remplacé par |
|---|---|---|---|---|
| Accepté | 2026-12-05 | transverse | — | — |

## Contexte
- `update` remplaçait tout fichier de lucid sans regarder s'il avait été modifié.
- Constaté sur un projet réel (v1.0.0 → v2.0.0) : 17 fichiers adaptés (runner et image de CI, garde, process, release)
  auraient été écrasés sans avertissement.

## Décision
- Intact = contenu posé par la dernière install (`.ai/lucid-manifest.json`, empreintes blob git) ou une version
  publiée de lucid (`scripts/known-hashes.json`, généré depuis l'historique : couvre les projets sans manifeste).
- Intact → remplacé. Modifié → gardé, version de lucid dans `.lucid-merge/` ; rien si lucid ne l'a pas changé depuis.
- `just check` (recette `merge-check`) échoue tant que `.lucid-merge/` existe : pas de fusion oubliée.
- Fichier retiré de lucid mais modifié : gardé et signalé.

## Alternatives écartées
- Fusion à trois voies automatique (`git merge-file`) : conflits dans des fichiers lus par les agents, résultat non relu.
- Points d'extension pour tout : couvre `lucid.yml` (`RUNNER`, `ci-setup`) mais pas les règles de garde ou de process.

## Conséquences
- Le socle régénère `scripts/known-hashes.json` à chaque changement d'un fichier de lucid (`node scripts/install.mjs hashes`),
  vérifié par `npm test`.
