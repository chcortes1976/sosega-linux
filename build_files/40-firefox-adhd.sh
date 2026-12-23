#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

log_step "Validating Firefox ADHD policies.json"
for policy_path in \
    /usr/lib64/firefox/distribution/policies.json \
    /etc/firefox/policies/policies.json; do
    if [[ ! -f "${policy_path}" ]]; then
        echo "ERROR: Missing Firefox policy file ${policy_path}" >&2
        exit 1
    fi
    python3 -m json.tool "${policy_path}" >/dev/null
done

test -f /usr/share/sosega/firefox/startpage.html
echo "Firefox policies and calm startpage verified."
