#!/bin/sh
# @(MSG_ORIGIN)
# @(MSG_EDIT_WARNING)
set -e
cd "$(dirname "$0")"

if ! command -v emrun >/dev/null 2>&1; then
    echo "Emscripten is required: activate its environment before running." >&2
    exit 1
fi

BROWSER=""
for arg do
    shift

    case "$arg" in
        --device=*) BROWSER="${arg#--device=}" ;;
        *) set -- "$@" "$arg" ;;
    esac
done

if [ -n "$BROWSER" ]; then
    exec emrun --hostname localhost --browser "$BROWSER" @(product:quoteSpace) "$@"
fi

exec emrun --hostname localhost @(product:quoteSpace) "$@"
