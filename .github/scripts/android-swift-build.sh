#!/bin/bash
# Build with the Swift SDK for Android without FoundationNetworking and FoundationXML:
# the SDK ships libcurl and libxml2 without their headers.
set -euo pipefail
args=("$@"); triple=""
for ((i = 0; i < ${#args[@]}; i++)); do [[ "${args[i]}" == --triple ]] && triple="${args[i+1]}"; done
arch="${triple%%-*}"
res=$(find "$HOME" -maxdepth 6 -type d -path '*_android.artifactbundle/swift-android/swift-resources' | head -1)
export DISPATCH_INCLUDE_PATH="$res/usr/lib/swift-$arch"
export FOUNDATION_BUILD_NETWORKING=NO
export FOUNDATION_BUILD_XML=NO
exec swift build "$@"
