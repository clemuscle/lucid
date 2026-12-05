# Changelog

Format : une section par version taguée `vX.Y.Z` (SemVer). Installer une version : `npx --allow-git=root github:clemuscle/lucid#vX.Y.Z init`.

## v2.1.1 — 2026-12-05

### Corrections
- `guard.sh` : bloque aussi `git push --follow-tags`, un tag entre guillemets, et la création de tag par l'API
  (`gh api … ref=refs/tags/…`, `glab api … tag_name=…`). Remontés d'un projet installé.
- `just wt` : part de `origin/main` à jour (après un fetch), plus d'un `main` local en retard.

## v2.1.0 — 2026-12-05

### Fonctionnalités
- `update` n'écrase plus un fichier de lucid modifié dans le projet : il est gardé, la version de lucid va dans
  `.lucid-merge/` à fusionner (`just check` échoue tant que le dossier existe). Intact = contenu posé par la dernière
  install (`.ai/lucid-manifest.json`) ou une version publiée de lucid (`scripts/known-hashes.json`, qui couvre aussi
  les projets installés avant ce manifeste).
- Fichier retiré de lucid mais modifié dans le projet : gardé et signalé, plus supprimé.
- `lucid.yml` : runner réglable par la variable de dépôt `RUNNER` (ex. `self-hosted`), sinon `ubuntu-latest`.

## v2.0.0 — 2026-12-05

### Ruptures
- Trunk-based : branches courtes depuis `main`, tag `vX.Y.Z` = prod. Plus de branches `dev`, `release/*`, `hotfix/*`
  (la branche `dev` d'un projet existant est à supprimer à la main).
- DoD = `just check` vert en CI sur le commit (`scripts/ci.sh`, gh/glab). En local : `just quick` (fmt + lint) seulement.
- Skill `iac-conventions` remplacé par `delivery` (supprimé à l'update).
- Setup CI propre au projet : recette `ci-setup` du `justfile` (`lucid.yml` est remplacé à chaque update).

### Fonctionnalités
- Skill `engineering` : posture « lazy senior dev » inspirée de ponytail (MIT).
- Autonomie des agents : push, PR, suivi et relance CI ; merge et tag réglables (`.ai/config.json` `autonomy`).
- `just forge-protect` : main via PR + CI verte, tags `v*` réservés, production avec approbation (GitHub, GitLab).
- Profil `lite` (`.ai/config.json` `profile`) : vision en 12 sections, process allégé.
- Installeur : `git init` si besoin, recettes détectées (node, go, rust), outils manquants listés, `include` GitLab ancré,
  branche d'install déjà mergée nettoyée, version précédente affichée.
- CI : gabarit GitLab, scan CVE quotidien, Dependabot, actions épinglées par SHA, versions d'outils épinglées.

### Corrections
- `guard.sh` : règles git limitées à une commande simple (faux positif `git push` + `--base main`), push forcé détecté partout.
- `ci.sh` : un run entièrement ignoré n'est plus compté vert ; abandon rapide si aucun run.
- `ai-sync` : purge des fichiers générés obsolètes et des règles retirées (`Write(...)` inopérant).
- Noms de branche avec des points acceptés (`chore/update-lucid-2.0.0`).
- `po` passe au tier `mid`.

### Socle
- Tests du socle (`npm test`, 158 cas) et CI `socle.yml`.
