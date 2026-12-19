#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source packaging/odin.sh
[[ $(uname -m) == arm64 && $(uname -s) == Darwin ]] || { echo "Use Apple Silicon macOS." >&2; exit 1; }
export MACOSX_DEPLOYMENT_TARGET=14.0
unset ODIN_ROOT
mkdir -p build
if [[ -z ${ODIN:-} ]]; then install_odin; fi
compiler=$("$ODIN" version)
echo "$compiler"
[[ "$compiler" == *"version $odin_version-"* ]] || { echo "Expected Odin $odin_version" >&2; exit 1; }

mode=${1:-release}
bundle=build/MiniCap.app
flags=(-o:speed -source-code-locations:filename "-path-prefix-map:$PWD=." "-path-prefix-map:$(dirname "$ODIN")=odin")
vet=(-vet-semicolon -vet-nil-deref -vet-uninitialized)
case "$mode" in
    lint)
        "$ODIN" check app/controller -define:SMOKE=true -vet "${vet[@]}"
        # Release omits the imports inside smoke-only code.
        "$ODIN" check app/controller -vet-unused-variables -vet-shadowing -vet-when-shadowing \
            -vet-cast -vet-using-stmt "${vet[@]}"
        exit 0
        ;;
    test)
        find app model -name '*_test.odin' -exec dirname {} \; | sort -u |
        while IFS= read -r package; do
            "$ODIN" test "$package" -vet "${vet[@]}" -out:build/tests
        done
        exit 0
        ;;
    debug) bundle=build/MiniCapDebug.app; flags=(-debug -o:none) ;;
    smoke)
        bundle=build/MiniCapSmoke.app
        flags+=(-define:SMOKE=true)
        if [[ -n ${SMOKE_CYCLES:-} ]]; then flags+=("-define:SMOKE_CYCLES=$SMOKE_CYCLES"); fi
        if [[ -n ${SMOKE_BATCHES:-} ]]; then flags+=("-define:SMOKE_BATCHES=$SMOKE_BATCHES"); fi
        ;;
    release) ;;
    *) echo "Usage: ./build.sh [lint|test|debug|smoke|release]" >&2; exit 2 ;;
esac

plist="$bundle/Contents/Info.plist"
exe="$bundle/Contents/MacOS/MiniCap"
# Recreate only the selected output so stale files cannot enter a signed release.
rm -rf "$bundle"
mkdir -p "$bundle/Contents/"{MacOS,Resources}
cp app/Info.plist "$plist"
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
plutil -replace CFBundleVersion -string "$version" "$plist"
if [[ $mode == smoke ]]; then
    plutil -replace CFBundleIdentifier -string local.naon.minicap.smoke "$plist"
fi
cp LICENSE "$bundle/Contents/Resources/LICENSE"
cp app/Resources/MiniCap.icns "$bundle/Contents/Resources/"
cp app/Resources/MiniCapTemplate{,@2x}.png "$bundle/Contents/Resources/"
"$ODIN" build app/controller -minimum-os-version:14.0 "${flags[@]}" -out:"$exe"
codesign --force --sign "${MINICAP_SIGN_IDENTITY:--}" "$bundle"
codesign --verify --strict "$bundle"
plutil -lint "$plist"
[[ $(lipo -archs "$exe") == arm64 ]]
if [[ $mode == release ]]; then
    if LC_ALL=C grep -aEq '/Users/|/private/var/folders/' "$exe"; then
        echo "Local build path found in executable." >&2
        exit 1
    fi
fi
