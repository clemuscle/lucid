#!/usr/bin/env bash
# Tests du socle : `npm test` ou `bash tests/run.sh [motif]`. Chaque tests/*.test.sh sort en 0 si tout passe.
cd "$(dirname "$0")/.." || exit 1
rc=0
for t in tests/*${1:-}*.test.sh; do echo "▶ $t"; bash "$t" || rc=1; done
[ $rc = 0 ] && echo "✓ tests du socle : tout passe" || echo "✗ tests du socle : échecs ci-dessus"
exit $rc
