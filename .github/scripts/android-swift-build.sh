#!/bin/bash
# Build with the Swift SDK for Android without FoundationNetworking and FoundationXML:
# the SDK ships libcurl and libxml2 without their headers.
set -euo pipefail
args=("$@"); sdk=""; triple=""
for ((i = 0; i < ${#args[@]} - 1; i++)); do
    case "${args[i]}" in
        --swift-sdk) sdk="${args[i+1]}" ;;
        --triple) triple="${args[i+1]}" ;;
    esac
done
# Block.h is in the SDK's Swift resources, which aren't on the C include path.
resources=$(swift sdk configure --show-configuration "$sdk" "$triple" | sed -n 's/^swiftResourcesPath: //p')
export DISPATCH_INCLUDE_PATH="$resources"
export FOUNDATION_BUILD_NETWORKING=NO
export FOUNDATION_BUILD_XML=NO
exec swift build "$@"
