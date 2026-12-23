#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== SOSEGA Linux 45 image build started ==="
for script in "${CTX_DIR}"/[0-9][0-9]-*.sh; do
    base_name="$(basename "${script}")"
    if [[ "${base_name}" == "00-common.sh" ]]; then
        continue
    fi
    echo ">>> Running stage: ${base_name}"
    bash "${script}"
done
echo "=== SOSEGA Linux 45 image build completed cleanly ==="
