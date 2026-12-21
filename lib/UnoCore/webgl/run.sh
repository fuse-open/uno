#!/bin/sh
# @(MSG_ORIGIN)
# @(MSG_EDIT_WARNING)
set -e
cd "$(dirname "$0")"

if ! command -v emrun >/dev/null 2>&1; then
    echo "Emscripten is required: activate its environment before running." >&2
    exit 1
fi

exec emrun --hostname localhost @(product:quoteSpace) "$@"
