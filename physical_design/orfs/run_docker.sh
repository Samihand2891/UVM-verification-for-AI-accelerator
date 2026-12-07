#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ORFS_IMAGE="openroad/orfs@sha256:256680c3b7e7fb37492392cec904c85ea53224dbbd64c2e9b504abd8620e6253"

if (($# == 0)); then
    set -- finish drc lvs
fi

docker run --rm \
    --user "$(id -u):$(id -g)" \
    --volume "$PROJECT_ROOT:/workspace" \
    --workdir /workspace \
    "$ORFS_IMAGE" \
    bash -lc 'source /OpenROAD-flow-scripts/env.sh && exec "$@"' orfs \
    make --file=/OpenROAD-flow-scripts/flow/Makefile \
        DESIGN_CONFIG=/workspace/physical_design/orfs/config.mk \
        "$@"
