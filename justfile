# Point d'entrée UNIQUE pour humains, agents, hooks et CI.
# Ce fichier appartient au PROJET. Les recettes de lucid sont dans lucid.just (ne pas éditer).
set shell := ["bash", "-euo", "pipefail", "-c"]
import 'lucid.just'

default:
    @just --list

# Préparation de la CI avant `just check` (dépendances : npm ci, uv sync…). Rien à faire → laisse `@true`.
ci-setup:
    @true

# --- À configurer pour ta stack (supprime le `exit 1`). FAIL-CLOSED : `just check` échoue d'ici là ---
fmt:
    @echo "✗ just fmt non configuré (ex. gofmt -w . | pnpm prettier -w . | tofu fmt -recursive)"; exit 1
lint:
    @echo "✗ just lint non configuré (ex. golangci-lint run | pnpm eslint . | tflint --recursive)"; exit 1
typecheck:
    @echo "✗ just typecheck non configuré (ex. go vet ./... | pnpm tsc --noEmit)"; exit 1
test:
    @echo "✗ just test non configuré (ex. go test ./... | pnpm vitest run)"; exit 1
