# comfyui-model-gallery — task runner. Run `just` (or `just --list`) for recipes.

set positional-arguments

# Show available recipes.
default:
    @just --list

##########
# Assets
##########

# Requires rsvg-convert (librsvg): `brew install librsvg` / `apt-get install librsvg2-bin`.
# pyproject [tool.comfy] Icon/Banner point at the raw GitHub PNG URLs, so the
# registry shows a broken image until you rasterize and commit the PNGs.
#
# Rasterize icon.svg + banner.svg to the PNGs the registry serves (commit them).
[group: "assets"]
assets:
    # Placeholder gate: the scaffold ships a letter-initial glyph so the SVGs are
    # valid from commit one, but no pack may PUBLISH it — pyproject already points
    # Icon/Banner at the PNGs this recipe writes, so a forgotten placeholder ships
    # a generic letter tile to registry.comfy.org (nearly happened on
    # comfyui-output-swap). Draw the bespoke pictogram, delete the marker comment.
    grep -q 'PLACEHOLDER-GLYPH' icon.svg banner.svg && { echo "icon.svg/banner.svg still carry the PLACEHOLDER-GLYPH marker — replace the letter glyph with a bespoke pictogram (family spec: #ffb02e line-art on the dark tile) and delete the marker comment before rasterizing."; exit 1; } || true
    rsvg-convert -w 400 -h 400 icon.svg -o icon.png
    rsvg-convert -w 1344 -h 576 banner.svg -o banner.png
    # Consistency gate: the family tile must trim to 346x346+27+27 on a 400x400
    # canvas. A mismatch means the icon drifted off the family spec (wrong
    # canvas size or a full-bleed tile) — see comfy-registry-lifecycle. Skipped
    # when ImageMagick's `identify` is absent (rsvg-convert is the only hard dep).
    command -v identify >/dev/null 2>&1 && { test "$(identify -format '%wx%h/%@' icon.png)" = "400x400/346x346+27+27" || { echo "icon.png off family spec (want 400x400/346x346+27+27)"; exit 1; }; } || true

# Remove caches, installed packages and coverage output (web/dist is committed and stays).
[group: "build"]
clean:
    rm -rf node_modules coverage .pytest_cache .ruff_cache .venv

##########
# Quality
##########

# Lint Python + TS/JSON (no changes).
[group: "quality"]
lint:
    uv run ruff check .
    uv run ruff format --check .
    bunx --no-install biome check .

# Auto-format Python + TS/JSON.
[group: "quality"]
format:
    uv run ruff format .
    uv run ruff check --fix .
    bunx --no-install biome check --write .

# Typecheck the TypeScript source (tsc --noEmit).
[group: "quality"]
typecheck:
    bun run typecheck

# Compile src/ -> web/dist/ via bun build (+ copy corpus).
[group: "quality"]
build:
    bun run build

# Dead-code / unused-dependency check.
[group: "quality"]
knip:
    bun run knip

# Run the full test suite (pytest + Vitest) — part of the local CI gate.
[group: "quality"]
test:
    uv run pytest -v
    bun run test:coverage

# Vitest with the coverage thresholds from vitest.config.js, as CI runs it.
[group: "quality"]
coverage:
    bun run test:coverage

# Lint + typecheck + build + knip + test in one shot — the local CI gate.
[group: "quality"]
check: lint typecheck build knip test

##########
# Documentation artifacts
##########

# Regenerate docs/picker.png via the containerized screenshot generator.
[group: "docs"]
screenshots:
    docker build -f screenshots/Dockerfile -t comfyui-model-gallery-screenshots .
    docker run --rm -v "$(pwd)/docs:/out" comfyui-model-gallery-screenshots
