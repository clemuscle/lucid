# Mini-harnais de test du socle, zéro dépendance. Sourcé par chaque tests/*.test.sh.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0 FAIL=0
BASE="$(mktemp -d "${TMPDIR:-/tmp}/lucid-test.XXXXXX")"; trap 'rm -rf "$BASE"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=/dev/null
eq(){ if [ "$1" = "$2" ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "  ✗ $3 : attendu « $1 », obtenu « $2 »"; fi; }
has(){ if [[ "$2" == *"$1"* ]]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "  ✗ $3 : « $1 » absent"; fi; }
hasnt(){ if [[ "$2" != *"$1"* ]]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "  ✗ $3 : « $1 » présent"; fi; }
tmp(){ mktemp -d "$BASE/XXXXXX"; }
repo(){ local d; d="$(tmp)"; git -C "$d" init -q -b main; echo "$d"; }   # dépôt git vide
finish(){ echo "  $PASS ok, $FAIL échec(s)"; [ "$FAIL" = 0 ]; }
