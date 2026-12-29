image := "lazyjust-build"

# Check, lint, test and build
default: check check-features lint test build

# Download the packages in package.lock; the first time takes a while
fetch:
    blood pkg fetch

# Type and ownership errors
check: fetch
    blood check

lint: fetch
    blood lint

# Write the tests for features/*.feature; run it after changing one, or its steps
features *flags:
    mkdir -p dist
    cd tools/features && blood pkg fetch && blood build features.main -o ../../dist/features
    ./dist/features {{flags}}

# Fail when the tests for features/*.feature are out of date
check-features: (features "--check")

# Every *_tests.blood file at once; some run real shells, the features run the built program
test: build
    #!/usr/bin/env bash
    set -uo pipefail
    logs=$(mktemp -d); trap 'rm -rf "$logs"' EXIT
    blood check || exit 1
    export LAZYJUST_BIN="$PWD/dist/lazyjust"
    pids=()
    files=$(grep -rl --include='*_tests.blood' '^test ' src | sort)   # steps_tests.blood has none of its own
    for f in $files; do
        blood test "$f" > "$logs/$(basename "$f")" 2>&1 & pids+=($!)
    done
    failed=0; i=0
    for f in $files; do
        if wait "${pids[$i]}"; then echo "ok    $f"; else failed=1; echo "FAIL  $f"; cat "$logs/$(basename "$f")"; fi
        i=$((i + 1))
    done
    exit $failed

# The binary, in dist/
build: fetch
    mkdir -p dist
    blood build lazyjust.main -o dist/lazyjust

# Put the binary in ~/.local/bin
install: build
    install -Dm755 dist/lazyjust ~/.local/bin/lazyjust

# Regenerate the embedded themes and config template from assets/
embed:
    python3 tools/embed_assets.py

# Run a recipe in a Debian container, for systems such as NixOS that keep C headers elsewhere
container recipe="default":
    #!/usr/bin/env bash
    set -euo pipefail
    blood=$(mise which blood 2>/dev/null || readlink -f "$(command -v blood)")
    # Files written to the project should be yours. Rootless Docker maps its root to you already.
    user=(--user "$(id -u):$(id -g)")
    if docker info -f '{{{{.SecurityOptions}}' | grep -q rootless; then user=(); fi
    docker build -q -t {{image}} -f tools/Containerfile tools
    mkdir -p ~/.cache/blood
    docker run --rm --init "${user[@]}" -e HOME=/tmp/home -e BLOOD_CC=/usr/bin/clang \
        -e PATH=/opt/blood:/usr/local/bin:/usr/bin:/bin \
        -v "$(dirname "$blood"):/opt/blood:ro" \
        -v ~/.cache/blood:/tmp/home/.cache/blood -v "{{justfile_directory()}}:/work" -w /work \
        {{image}} just {{recipe}}
