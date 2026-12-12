#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d "${TMPDIR:-/tmp}/vorss-youdao.XXXXXX")"
trap 'rm -rf "$work"' EXIT
swiftc Sources/Vorssaint/Services/CommandBar/YouDaoTranslation{Support,Credentials,Service}.swift \
    Tools/ConfigureYouDaoTranslation.swift -o "$work/configure-youdao"
"$work/configure-youdao" "$@"
