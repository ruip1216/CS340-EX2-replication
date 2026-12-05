#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")/.."

REPO="https://github.com/MatthiasJReisinger/PolyBenchC-4.2.1.git"
COMMIT="3e872547cef7e5c9909422ef1e6af03cf4e56072"

if [ -d polybench ]; then
    if [ -d polybench/.git ] &&
       [ "$(git -C polybench rev-parse HEAD)" = "$COMMIT" ] &&
       [ -z "$(git -C polybench status --porcelain)" ]; then
        echo "Pinned PolyBench/C already available."
        exit 0
    fi

    echo "Existing polybench directory preserved."
    echo "Use a clean directory for pinned-source verification."
    exit 1
fi

echo "Downloading pinned PolyBench/C..."

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

git clone "$REPO" "$TEMP_DIR/polybench"
git -C "$TEMP_DIR/polybench" checkout --detach "$COMMIT"

mv "$TEMP_DIR/polybench" polybench

echo "PolyBench/C setup completed."
echo "Commit: $(git -C polybench rev-parse HEAD)"
