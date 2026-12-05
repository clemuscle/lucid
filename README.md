# lucid — démarrer un projet avec des agents IA, sans flou

**lucid** est un socle à installer dans n'importe quel projet, neuf ou existant. Il impose un ordre simple :
**une vision claire d'abord, puis des US, puis du code**, avec des agents qui tournent
sur Claude Code ou OpenCode et des garde-fous qu'aucun agent ne peut contourner.

```
/grill ──► vision approuvée ──► /spec ──► backlog validé ──► /build ⇄ /review ──► done ──► merge
 (toi + agent)   (toi seul)      (po + architect)  (toi)       (piloté, ou `just loop` en sandbox)   (toi)
```

## Installer dans un projet (neuf ou existant)
```bash
cd mon-projet                    # dossier vide, nouveau dépôt ou projet existant (arbre git propre)
npx --allow-git=root github:clemuscle/lucid#v2.0.0 init     # --dry-run pour voir sans écrire
npx --allow-git=root github:clemuscle/lucid#v2.1.0 update   # plus tard : passer à une autre version (CHANGELOG.md)
```
Épingle toujours une version taguée (`#vX.Y.Z`) : sans elle, `npx` prend l'état courant de `main`.
`--allow-git=root` : npm ≥ 12 refuse par défaut les paquets git (`EALLOWGIT`) ; l'option l'autorise pour cette commande seulement (sans effet sur npm < 12).
Prérequis : Node ≥ 20 et git. L'installeur liste ce qui manque, avec le lien d'installation, sans rien installer à ta place :

| Outil | Pourquoi | Où |
|---|---|---|
| `just` | commandes du socle | poste |
| `lefthook` + `gitleaks` | hooks locaux : fmt, lint, secrets, format des commits | poste |
| `gh` (GitHub) ou `glab` (GitLab), authentifié | les agents ouvrent les PR et suivent la CI | poste |
| trivy, build, tests | DoD (`just check`) | CI uniquement |

Ce que l'installeur fait seul :
- dossier sans git → `git init -b main` ; dépôt sans commit → lucid devient le commit initial ;
- sinon : branche `chore/integrate-lucid`, commit fait, à passer en PR vers `main` ;
- stack détectée (`package.json` + npm/pnpm/yarn/bun, `go.mod`, `Cargo.toml`) → recettes `ci-setup`, `fmt`, `lint`,
  `typecheck`, `test` remplies ; sinon elles restent « non configuré » (fail-closed : la CI reste rouge) ;
- remote GitLab ou `.gitlab-ci.yml` présent → `include` de `.gitlab/lucid.gitlab-ci.yml` ajouté ;
- branche d'une install précédente déjà mergée → supprimée ;
- fichier de lucid que le projet a modifié → jamais écrasé : la nouvelle version va dans `.lucid-merge/`, à fusionner
  (à la main ou « fusionne .lucid-merge/ » à un agent), puis le dossier est supprimé. `just check` échoue d'ici là ;
- CI sur un runner à toi : variable de dépôt `RUNNER` (ex. `self-hosted`) ; setup propre au projet : recette `ci-setup`.

Puis protège la forge (le vrai garde-fou, `guard.sh` n'est qu'un filet côté agent) :
```bash
just forge-protect --dry-run   # voir les appels
just forge-protect             # main via PR + CI verte, tags v* réservés, production avec approbation
```

Il **n'écrase aucun fichier du projet** :

| Si ton projet a déjà… | lucid |
|---|---|
| `justfile` | ajoute `import 'lucid.just'` ; ses recettes sont dans `lucid.just` |
| `lefthook.yml` | ajoute `extends: [lefthook-lucid.yml]` |
| `AGENTS.md`, `.gitignore` | ajoute un bloc balisé `lucid:start/end` en tête, ton contenu reste |
| `CLAUDE.md` | ajoute `@AGENTS.md` en tête |
| `.claude/settings.json`, `opencode.json` | fusionne ses garde-fous (permissions, hooks), tes réglages restent |
| `.gitlab-ci.yml` | ajoute l'`include` de lucid |
| CI, `docs/`, `scripts/` | ne touche à rien : CI dans `lucid.yml` / `.gitlab/lucid.gitlab-ci.yml`, docs créées seulement si absentes |

`update` remplace uniquement les fichiers de lucid (`scripts/` de lucid, `.ai/agents|commands|skills|templates|harness`,
`board/schema/`, CI de lucid, templates de docs) et le contenu des blocs balisés. Setup CI propre au projet : recette
`ci-setup` du `justfile`, jamais dans les fichiers de lucid. Pour adapter un skill de lucid, copie-le sous un autre nom.

Ensuite :
```bash
code .                      # → « Reopen in Container » (sandbox, optionnel)
claude                      # ou : opencode
```
1. **`/grill <ton idée>`** : l'agent t'interroge domaine par domaine (88 questions de base, plus les relances).
   Aucune supposition : une réponse floue est relancée, un « je ne sais pas » devient une décision,
   une hypothèse à tester ou une question non bloquante avec échéance. Le résultat : `docs/vision.md`.
2. **`just vision-approve`** dans ton terminal. Toi seul peux le faire : un agent est bloqué par le hook,
   et le script exige un terminal interactif. Si la vision change ensuite, elle doit être réapprouvée.
3. Vérifie les recettes du `justfile` (détectées ou à compléter) et authentifie `gh` / `glab` :
   les agents suivent et relancent la CI eux-mêmes.
4. **`/spec`** : po et architect transforment le périmètre MVP en specs et US, sans redemander ce que la vision tranche déjà.

## Ensuite, au quotidien
| Commande | Rôle |
|---|---|
| `/grill` | démarrer, ou reprendre/corriger la vision |
| `/spec [besoin]` | spec + US (exige une vision approuvée), porte : validation du backlog |
| `/build [US-n]` | une US, PR vers `main`, CI verte (DoD), passage en review |
| `/review [US-n]` | qa + security en parallèle, done ou retour en in_progress |
| `/status` | reprise de session : vision, board, portes ouvertes, blocages |
| `/retro` | apprentissages → diffs proposés sur AGENTS.md et les skills |
| `/ship` | push, PR/MR vers `main` (template, traçabilité), suivi de la CI jusqu'au vert |
| `/release` | semver + changelog (`just release-notes`) ; le tag `vX.Y.Z` déclenche la prod |
| `just loop` | boucle autonome (devcontainer) : un agent neuf par itération |
| `just loop-dry` / `just loop-stop` | prévisualiser / arrêter proprement la boucle |
| `just quick` / `just ci` / `just ci-wait` | fmt + lint local / statut CI du commit / attente de la CI |
| `just forge-protect` | protections de la forge (GitHub rulesets / GitLab protected branches, tags, environnement) |
| `just board` | board HTML |

## Les 4 mécanismes
1. **Porte vision** — `scripts/vision.mjs` vérifie la vision : 23 sections obligatoires, aucun marqueur
   (`TODO`, `à définir`…), critères de succès et exigences chiffrés, au moins 3 non-objectifs,
   aucune question bloquante ouverte, hypothèses « à tester » avec leur méthode. Les formulations
   vagues (« rapide », « peut-être », « etc. »…) sont signalées et doivent être assumées explicitement à l'approbation.
   L'approbation enregistre l'empreinte SHA-256 de la vision : aucune US ne peut être créée sans elle.
2. **Graphe** — `.ai/graph.json` déclare les états, leurs responsables, les transitions et les portes.
   `board.mjs` l'applique (transitions, WIP), `loop.mjs` l'exécute, `docs/graph.md` l'affiche.
3. **Boucle** — `scripts/loop.mjs` : un nouveau processus d'agent par itération (contexte neuf, mémoire = fichiers).
   Finit ce qui est commencé avant de commencer autre chose, met une US en `blocked` avec preuve après
   2 échecs, s'arrête après 3 itérations sans progrès, au budget, ou à une porte humaine.
4. **Garde-fous** — DoD = `just check` vert en CI sur le commit (hook agent `dod-gate.sh`) ; lefthook en local
   (secrets, fmt, lint, commits) ; `guard.sh` bloque `--no-verify`, push forcé, push sur `main`, `apply/destroy/delete`
   infra, écriture directe du board, approbation de la vision, et merge/tag si `.ai/config.json` `autonomy` ne l'autorise pas.

## Git, doc, apprentissage
- **Trunk-based** : `<type>/[US-n-]slug` (courte) → PR → `main` → non-prod ; tag `vX.Y.Z` → prod (approbation).
  Environnements : `prod` + un non-prod minimum, config par surcharges. Skills `git-workflow`, `delivery`.
- **Pipelines, jamais en local** : build, tests, scans, déploiement en CI ; Dependabot + scan CVE quotidien.
- **Posture** : agents ingénieurs seniors, mode « lazy senior dev » (skill `engineering`, inspiré de ponytail).
- **Autonomie** : push, PR, suivi et relance CI par les agents ; merge et tag réglables par projet (`.ai/config.json` `autonomy`).
- **Doc reprenable** : `docs/README.md` → par composant une DEX (exploitation), des FEX (incidents pas à pas) et ses ADR.
  La vision est archivée à chaque approbation (`docs/vision-history/`) ; la changer exige un ADR.
- **Leçons** : chaque erreur d'agent → `docs/lessons/<catégorie>/`, lue avant les tâches suivantes.

## Profils
`.ai/config.json` → `profile`, choisi au `/grill` :
| Profil | Pour | Vision | Process |
|---|---|---|---|
| `full` (défaut) | produit, plusieurs utilisateurs, prod critique | 23 sections, 88 questions | complet |
| `lite` | petit outil, projet perso | 12 sections, questions ★ | spec facultative, plan si > 3 fichiers, review qa seule hors zones sensibles |

Les garde-fous (vision approuvée, CI, review, sécurité) sont les mêmes dans les deux profils.

## Personnaliser
Dans un projet : `AGENTS.md` (sous le bloc de lucid), `justfile`, `.ai/config.json`, `.ai/graph.json`, et de NOUVEAUX
agents/commandes/skills dans `.ai/` (un nom différent de ceux de lucid, sinon `update` les remplace), puis `just ai-sync`.
`.claude/`, `.opencode/`, `opencode.json`, `docs/graph.md` et les templates de PR/MR (`.github/`, `.gitlab/`) sont générés.

## Développer lucid
`npm test` lance les tests du socle (`tests/*.test.sh` : garde-fou, conventions, `ci.sh`, `forge-protect`, installeur, vision),
aussi exécutés par la CI `socle.yml`. Le gabarit `lucid.yml` ne tourne pas sur ce dépôt. Fichier de lucid modifié → `node scripts/install.mjs hashes` (vérifié par les tests). Release : `CHANGELOG.md`, puis tag `vX.Y.Z`.

## Crédits
Board agile, contrats JSON entre agents, rôles et portes humaines inspirés de
[clemuscle/agile-agents-socle](https://github.com/clemuscle/agile-agents-socle). Posture « lazy senior dev » inspirée de
[DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) (MIT). Voir `.ai/NOTICE`.
