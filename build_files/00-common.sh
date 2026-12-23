#!/usr/bin/env bash
# Shared helper functions for SOSEGA Linux build scripts.

log_step() {
    printf '\n[%s] %s\n' "$(date -u +'%H:%M:%S')" "$*"
}

retry_curl() {
    local url="$1"
    local dest="$2"
    local attempt=1
    local max_attempts=5

    while (( attempt <= max_attempts )); do
        if curl -fsSL --retry 2 --connect-timeout 20 -o "${dest}" "${url}"; then
            return 0
        fi
        echo "WARN: curl attempt ${attempt}/${max_attempts} failed for ${url}" >&2
        sleep $(( attempt * 5 ))
        attempt=$(( attempt + 1 ))
    done
    return 1
}
