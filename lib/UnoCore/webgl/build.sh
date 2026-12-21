#!/bin/sh
# @(MSG_ORIGIN)
# @(MSG_EDIT_WARNING)
set -e
cd "$(dirname "$0")"

if ! command -v emcmake >/dev/null 2>&1; then
    echo "Emscripten is required: activate its environment before building." >&2
    exit 1
fi

emcmake cmake -S . -B build -DCMAKE_BUILD_TYPE=@(native.configuration) "$@"
cmake --build build
