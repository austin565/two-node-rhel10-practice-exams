#!/usr/bin/env bash
# Runs one exam setup script with strict error handling. Called by: lab _setup
set -euo pipefail
LAB_ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
. "$LAB_ROOT/lib/common.sh"
. "$LAB_ROOT/lib/setup.sh"
EXAM_DIR=$(dirname "$1")
export EXAM_DIR
echo "== $(date -u +%FT%TZ) setup $1"
# shellcheck disable=SC1090
. "$1"
echo "== setup finished"
