#!/usr/bin/env node
// Installe ou met à jour lucid dans le projet courant. Zéro dépendance.
//   npx --allow-git=root github:clemuscle/lucid#vX.Y.Z init     (projet neuf ou existant ; épingle une version taguée)
//   npx --allow-git=root github:clemuscle/lucid#vX.Y.Z update   (passer à une autre version de lucid)
//   ... --dry-run                            (affiche sans rien écrire)
// N'écrase jamais un fichier du projet : les fichiers de lucid sont à côté, ancrés par une ligne
// (justfile → lucid.just, lefthook.yml → lefthook-lucid.yml, AGENTS.md/.gitignore → bloc balisé).
// Un fichier de lucid modifié dans le projet est gardé : la version de lucid va dans .lucid-merge/ à fusionner.
// Dev du socle : `node scripts/install.mjs hashes [--check]` régénère scripts/known-hashes.json.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const SRC = path.join(path.dirname(fileURLToPath(import.meta.url)), "..");
const DEST = process.cwd();
const [cmd] = process.argv.slice(2).filter((a) => !a.startsWith("--"));
const DRY = process.argv.includes("--dry-run");
const VERSION = JSON.parse(fs.readFileSync(path.join(SRC, "package.json"), "utf8")).version;
const fail = (m) => { console.error(`✗ ${m}`); process.exit(1); };
const git = (...a) => execFileSync("git", a, { cwd: DEST, stdio: ["ignore", "pipe", "pipe"] }).toString().trim();

// Fichiers de lucid : remplacés à chaque init/update.
const OWNED = [
  "scripts/ai-sync.mjs", "scripts/board.mjs", "scripts/loop.mjs", "scripts/vision.mjs", "scripts/release.mjs", "scripts/ci.sh", "scripts/forge-protect.sh",
  "scripts/hooks/", "board/schema/", ".ai/agents/", ".ai/commands/", ".ai/skills/", ".ai/templates/", ".ai/harness/",
  ".ai/AGENTS.lucid.md", ".ai/gitignore.lucid", ".ai/NOTICE", "lucid.just", "lefthook-lucid.yml", ".github/workflows/lucid.yml", ".gitlab/lucid.gitlab-ci.yml",
  "docs/components/_template/", "docs/vision.template.md", "specs/_template/",
];
// Anciens fichiers de lucid, supprimés à l'update (renommés ou retirés).
const REMOVED = [".ai/skills/iac-conventions/"];
// Fichiers de départ : créés s'ils manquent, ensuite ils appartiennent au projet.
const SEED = [
  ".ai/config.json", ".ai/graph.json", "board/backlog.json", "board/board.json", "justfile", "lefthook.yml",
  ".github/dependabot.yml", "docs/README.md", "docs/architecture.md", "docs/adr/.gitkeep", "docs/vision-history/.gitkeep", "docs/lessons/", ".devcontainer/",
];

const files = (rel) => {
  const abs = path.join(SRC, rel);
  if (!fs.existsSync(abs)) return [];
  if (!fs.statSync(abs).isDirectory()) return [rel];
  return fs.readdirSync(abs, { withFileTypes: true }).flatMap((d) => files(path.join(rel, d.name) + (d.isDirectory() ? "/" : "")));
};
// Empreinte = id de blob git (sha1 de « blob <taille>\0<contenu> ») : calculable sans git, identique à git ls-tree.
const blob = (buf) => crypto.createHash("sha1").update(`blob ${buf.length}\0`).update(buf).digest("hex");
const KNOWN_FILE = path.join(SRC, "scripts/known-hashes.json");
const ownedPath = (p) => [...OWNED, ...REMOVED].some((o) => (o.endsWith("/") ? p.startsWith(o) : p === o));

// Toutes les versions publiées de chaque fichier de lucid : un fichier du projet qui en est une est intact.
if (cmd === "hashes") {
  const sh = (...a) => execFileSync("git", a, { cwd: SRC, maxBuffer: 1 << 28 }).toString();
  const known = {};
  const add = (p, h) => { if (ownedPath(p)) (known[p] ??= new Set()).add(h); };
  for (const c of sh("log", "--format=%H", "HEAD").split("\n").filter(Boolean))
    for (const l of sh("ls-tree", "-r", c).split("\n").filter(Boolean)) { const [meta, p] = l.split("\t"); add(p, meta.split(" ")[2]); }
  for (const rel of OWNED.flatMap(files)) add(rel, blob(fs.readFileSync(path.join(SRC, rel))));
  const out = JSON.stringify(Object.fromEntries(Object.keys(known).sort().map((p) => [p, [...known[p]].sort()])), null, 0)
    .replace(/\],"/g, '],\n"') + "\n";
  if (process.argv.includes("--check")) {
    const cur = fs.existsSync(KNOWN_FILE) ? JSON.parse(fs.readFileSync(KNOWN_FILE, "utf8")) : {};
    const stale = OWNED.flatMap(files).filter((r) => !(cur[r] || []).includes(blob(fs.readFileSync(path.join(SRC, r)))));
    if (stale.length) fail(`known-hashes.json périmé (${stale.join(", ")}) : node scripts/install.mjs hashes`);
    process.exit(0);
  }
  fs.writeFileSync(KNOWN_FILE, out);
  console.log(`✓ scripts/known-hashes.json : ${Object.keys(known).length} fichiers`);
  process.exit(0);
}

if (!["init", "update"].includes(cmd)) fail("usage : npx --allow-git=root github:clemuscle/lucid#vX.Y.Z init | update [--dry-run]");
if (path.resolve(SRC) === path.resolve(DEST)) fail("lance-moi depuis ton projet, pas depuis lucid");
try { git("rev-parse", "--git-dir"); } catch {
  if (DRY) fail("pas un dépôt git : sans --dry-run, `init` lance `git init -b main`");
  git("init", "-q", "-b", "main"); console.log("✓ dépôt git créé (branche main)");
}
if (!DRY && git("status", "--porcelain"))
  fail("arbre git non propre : commit ou stash tes changements d'abord (git add -A && git commit -m \"chore: état initial\")");
const has = (b) => { try { git("rev-parse", "--verify", "--quiet", b); return true; } catch { return false; } };
const unborn = !has("HEAD"); // dépôt sans commit : lucid devient le commit initial, pas de branche de travail
const installed = fs.existsSync(path.join(DEST, ".lucid-version"));
const previous = installed ? fs.readFileSync(path.join(DEST, ".lucid-version"), "utf8").trim() : "";
if (cmd === "init" && installed) fail("lucid déjà installé : utilise `update`");
if (cmd === "update" && !installed) fail("lucid absent : utilise `init`");

// Intact = contenu posé par la dernière install (manifeste) ou une version publiée de lucid (known-hashes).
const MANIFEST = ".ai/lucid-manifest.json", MERGE = ".lucid-merge";
const readJson = (f) => { try { return JSON.parse(fs.readFileSync(f, "utf8")); } catch { return {}; } };
const manifest = readJson(path.join(DEST, MANIFEST)), known = readJson(KNOWN_FILE), nextManifest = {};
const pristine = (rel, h) => manifest[rel] === h || (known[rel] || []).includes(h);

const done = { remplacés: [], créés: [], conservés: [], ancrés: [], "à fusionner": [] };
function copy(rel, { overwrite }) {
  const to = path.join(DEST, rel), from = fs.readFileSync(path.join(SRC, rel));
  const exists = fs.existsSync(to);
  if (overwrite) nextManifest[rel] = blob(from);
  if (exists && fs.readFileSync(to).equals(from)) return;
  if (exists && !overwrite) return done.conservés.push(rel);
  if (exists && !pristine(rel, blob(fs.readFileSync(to)))) {
    // Modifié dans le projet : gardé. Version de lucid à fusionner, sauf si lucid ne l'a pas changée depuis la dernière install.
    if (manifest[rel] === nextManifest[rel]) return done.conservés.push(rel);
    done["à fusionner"].push(rel);
    if (DRY) return;
    const m = path.join(DEST, MERGE, rel);
    fs.mkdirSync(path.dirname(m), { recursive: true });
    return fs.writeFileSync(m, from);
  }
  (exists ? done.remplacés : done.créés).push(rel);
  if (DRY) return;
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.writeFileSync(to, from);
  if (rel.endsWith(".sh") || rel.endsWith(".mjs")) fs.chmodSync(to, 0o755);
}
// Ajoute une ligne d'ancrage dans un fichier existant du projet (idempotent).
function anchor(rel, test, insert) {
  const to = path.join(DEST, rel);
  if (!fs.existsSync(to)) return;
  const cur = fs.readFileSync(to, "utf8");
  if (test.test(cur)) return;
  done.ancrés.push(rel);
  if (!DRY) fs.writeFileSync(to, insert(cur));
}

// Trunk-based : une branche de travail depuis la branche courante, PR vers main, pour relire avant merge.
const branch = cmd === "init" ? "chore/integrate-lucid" : `chore/update-lucid-${VERSION}`;
const start = DRY ? "" : git("branch", "--show-current");
if (!DRY && !unborn) {
  // Branche d'une install précédente déjà mergée : supprimée (git branch -d refuse si elle ne l'est pas).
  if (has(branch)) try { git("branch", "-d", branch); } catch {
    fail(`la branche ${branch} existe et n'est pas mergée : merge-la vers main ou supprime-la (git branch -D ${branch})`);
  }
  git("switch", "-q", "-c", branch);
}

// Anciens fichiers de lucid : supprimés s'ils sont intacts, gardés (et signalés) s'ils ont été modifiés.
const destFiles = (rel) => {
  const abs = path.join(DEST, rel);
  if (!fs.existsSync(abs)) return [];
  if (!fs.statSync(abs).isDirectory()) return [rel];
  return fs.readdirSync(abs, { withFileTypes: true }).flatMap((d) => destFiles(path.join(rel, d.name) + (d.isDirectory() ? "/" : "")));
};
for (const rel of REMOVED.flatMap(destFiles)) {
  if (!pristine(rel, blob(fs.readFileSync(path.join(DEST, rel))))) { done["à fusionner"].push(`${rel} (retiré de lucid, modifié ici : à supprimer ou garder)`); continue; }
  done.remplacés.push(`${rel} (supprimé)`);
  if (!DRY) fs.rmSync(path.join(DEST, rel));
}
if (!DRY) for (const d of REMOVED.filter((r) => r.endsWith("/"))) {
  const abs = path.join(DEST, d);
  if (fs.existsSync(abs) && !destFiles(d).length) fs.rmSync(abs, { recursive: true });
}

for (const rel of OWNED.flatMap(files)) copy(rel, { overwrite: true });
for (const rel of SEED.flatMap(files)) copy(rel, { overwrite: false });
anchor("justfile", /^import\s+['"]lucid\.just['"]/m, (s) => s.replace(/^(set [^\n]*\n)*/, (m) => `${m}import 'lucid.just'\n`));
anchor("lefthook.yml", /lefthook-lucid\.yml/, (s) => /^extends:\s*$/m.test(s)
  ? s.replace(/^extends:\s*$/m, "extends:\n  - lefthook-lucid.yml") : `extends:\n  - lefthook-lucid.yml\n${s}`);

// Forge d'après le remote. shortcut: tout remote non github.com est traité comme GitLab (auto-hébergé compris).
const remote = (() => { try { return git("remote", "get-url", "origin"); } catch { return ""; } })();
const forge = /github\.com/.test(remote) ? "github" : remote ? "gitlab" : "";
const GL = ".gitlab/lucid.gitlab-ci.yml", glci = path.join(DEST, ".gitlab-ci.yml");
if (forge === "gitlab" && !fs.existsSync(glci)) {
  done.créés.push(".gitlab-ci.yml");
  if (!DRY) fs.writeFileSync(glci, `include:\n  - local: ${GL}\n`);
} else anchor(".gitlab-ci.yml", /lucid\.gitlab-ci\.yml/, (s) => /^include:\s*$/m.test(s)
  ? s.replace(/^include:\s*$/m, `include:\n  - local: ${GL}`) : `include:\n  - local: ${GL}\n${s}`);

// Recettes déduites de la stack, seulement dans un justfile que lucid vient de créer. Non détecté → reste fail-closed.
function stackRecipes() {
  const ex = (f) => fs.existsSync(path.join(DEST, f));
  if (ex("go.mod")) return { fmt: "gofmt -w .", lint: "go vet ./...", typecheck: "go build ./...", test: "go test ./..." };
  if (ex("Cargo.toml")) return { fmt: "cargo fmt", lint: "cargo clippy --all-targets -- -D warnings",
    typecheck: "cargo check --all-targets", test: "cargo test" };
  if (!ex("package.json")) return {};
  const s = JSON.parse(fs.readFileSync(path.join(DEST, "package.json"), "utf8")).scripts || {};
  const pm = ex("pnpm-lock.yaml") ? "pnpm" : ex("yarn.lock") ? "yarn" : ex("bun.lock") || ex("bun.lockb") ? "bun" : "npm";
  const run = (...n) => { const k = n.find((x) => s[x]); return k && `${pm} run ${k}`; };
  const install = { npm: ex("package-lock.json") ? "npm ci" : "npm install", pnpm: "corepack enable && pnpm install --frozen-lockfile",
    yarn: "corepack enable && yarn install --immutable", bun: "bun install --frozen-lockfile" }[pm];
  return { "ci-setup": install, fmt: run("format", "fmt"), lint: run("lint"),
    typecheck: run("typecheck", "type-check", "check-types"), test: run("test") };
}
const detected = [];
if (done.créés.includes("justfile")) {
  let jf = fs.readFileSync(path.join(SRC, "justfile"), "utf8"); // copie tout juste créée (lisible aussi en dry-run)
  for (const [r, c] of Object.entries(stackRecipes())) {
    if (!c) continue;
    const re = new RegExp(`^${r}:\\n    [^\\n]*\\n`, "m");
    if (re.test(jf)) { jf = jf.replace(re, `${r}:\n    ${c}\n`); detected.push(`${r} → ${c}`); }
  }
  if (!DRY && detected.length) fs.writeFileSync(path.join(DEST, "justfile"), jf);
}

// Outils attendus sur le poste (le reste tourne en CI). Rien n'est installé à ta place.
const onPath = (t) => { try { execFileSync("sh", ["-c", `command -v ${t}`], { stdio: "ignore" }); return true; } catch { return false; } };
const missing = [
  ["just", "commandes du socle", "https://just.systems/man/en/packages.html"],
  ["lefthook", "hooks git locaux (fmt, lint, secrets, commits)", "https://lefthook.dev/installation/"],
  ["gitleaks", "secrets bloqués avant commit", "https://github.com/gitleaks/gitleaks#installing"],
  ...(forge === "github" ? [["gh", "les agents ouvrent les PR et suivent la CI (puis `gh auth login`)", "https://cli.github.com"]] : []),
  ...(forge === "gitlab" ? [["glab", "les agents ouvrent les MR et suivent la CI (puis `glab auth login`)", "https://gitlab.com/gitlab-org/cli#installation"]] : []),
].filter(([t]) => !onPath(t));
function report() {
  if (detected.length) console.log(`  recettes détectées : ${detected.join(" · ")}`);
  for (const [t, why, url] of missing) console.log(`  ⚠ ${t} absent : ${why} → ${url}`);
  if (!forge) console.log("  ⚠ aucun remote origin : la DoD est la CI, ajoute un dépôt GitHub ou GitLab (git remote add origin …)");
}

if (DRY) {
  for (const [k, v] of Object.entries(done)) if (v.length) console.log(`${k} (${v.length}) :\n  ${v.join("\n  ")}`);
  report();
  console.log("dry-run : rien n'a été écrit (ai-sync non lancé)");
  process.exit(0);
}
fs.writeFileSync(path.join(DEST, ".lucid-version"), VERSION + "\n");
fs.writeFileSync(path.join(DEST, MANIFEST), JSON.stringify(nextManifest, Object.keys(nextManifest).sort(), 1) + "\n");
const node = (...a) => execFileSync("node", a, { cwd: DEST, stdio: ["ignore", "pipe", "inherit"] });
node("scripts/ai-sync.mjs"); node("scripts/board.mjs", "graph");

// Avertissements utiles : recettes du projet manquantes ou en doublon avec lucid.
const recipes = (f) => fs.existsSync(f) ? [...fs.readFileSync(f, "utf8").matchAll(/^([a-z][\w-]*)[^\n:]*:(?!=)/gm)].map((m) => m[1]) : [];
const mine = recipes(path.join(DEST, "justfile")), ours = new Set(recipes(path.join(DEST, "lucid.just")));
const warn = [
  ...mine.filter((r) => ours.has(r)).map((r) => `recette « ${r} » définie dans justfile ET lucid.just : renomme la tienne`),
  ...["fmt", "lint", "typecheck", "test"].filter((r) => !mine.includes(r)).map((r) => `recette « ${r} » absente de justfile : \`just check\` échouera`),
];

const subject = `chore: ${cmd === "init" ? "intègre" : "met à jour"} lucid v${VERSION}`;
git("add", "-A");
if (!unborn && !git("status", "--porcelain")) {
  git("switch", "-q", start);
  git("branch", "-D", branch);
  console.log(`✓ lucid v${VERSION} déjà à jour, rien à faire`);
  process.exit(0);
}
try {
  git("commit", "-q", "-m", subject, "-m",
    `- ${done.créés.length} créés, ${done.remplacés.length} remplacés, ${done.ancrés.length} ancrés, ${done.conservés.length} conservés`
    + (done["à fusionner"].length ? `\n- ${done["à fusionner"].length} à fusionner (${MERGE}/)` : ""));
} catch (e) {
  fail(`commit refusé par tes hooks git (changements prêts et indexés) :\n${e.stderr || e.message}\n→ corrige puis : git commit -m "${subject}"`);
}
let hooks = "";
try { execFileSync("lefthook", ["install"], { cwd: DEST, stdio: "ignore" }); hooks = "hooks git installés"; } catch {}

const where = unborn ? `en commit initial sur ${start || "la branche courante"}` : `sur la branche ${branch} (commit fait)`;
console.log(`✓ lucid ${previous && previous !== VERSION ? `v${previous} → ` : ""}v${VERSION} ${cmd === "init" ? "installé" : "mis à jour"} ${where}`);
if (cmd === "update") console.log("  changements : https://github.com/clemuscle/lucid/blob/main/CHANGELOG.md");
console.log(`  ${done.créés.length} créés · ${done.remplacés.length} remplacés · ${done.ancrés.length} ancrés${done.ancrés.length ? ` (${done.ancrés.join(", ")})` : ""} · ${done.conservés.length} fichiers du projet conservés`);
const toMerge = done["à fusionner"];
if (toMerge.length) {
  console.log(`  ⚠ ${toMerge.length} fichiers de lucid modifiés dans ce projet : gardés tels quels, la version de lucid est dans ${MERGE}/`);
  for (const f of toMerge) console.log(`    - ${f}`);
  console.log(`    → fusionne chaque fichier (garde tes adaptations, prends les apports de lucid), puis supprime ${MERGE}/ ;`);
  console.log("      `just check` échoue tant qu'il existe. Un agent peut le faire : « fusionne .lucid-merge/ »");
}
if (hooks) console.log(`  ${hooks}`);
report();
for (const w of warn) console.log(`  ⚠ ${w}`);
if (forge) console.log("  → protège la forge (main, tags v*, production) : just forge-protect --dry-run, puis sans --dry-run");
const pr = unborn ? "pousse la branche" : "ouvre une PR de la branche vers main";
const todo = /non configuré/.test(fs.readFileSync(path.join(DEST, "justfile"), "utf8")) ? "complète les recettes « non configuré » du justfile, " : "";
console.log(cmd === "init"
  ? `→ ensuite : ${todo}${pr}, lance ton agent puis /grill.`
  : `→ ensuite : ${toMerge.length ? `fusionne ${MERGE}/, ` : ""}relis le diff (git show), puis ${pr}.`);
