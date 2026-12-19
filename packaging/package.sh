#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source packaging/odin.sh
version=$(plutil -extract CFBundleShortVersionString raw app/Info.plist)
tag="v$version"
if ! [[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "Expected MAJOR.MINOR.PATCH in Info.plist." >&2
    exit 1
fi
if [[ ${1:-} == --check-version ]]; then
    if [[ ${2:-} != "$version" ]]; then
        echo "Confirm the version in Info.plist ($version)." >&2
        exit 1
    fi
    exit 0
fi

app=build/MiniCap.app
plist="$app/Contents/Info.plist"
[[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$version" ]]
[[ $(plutil -extract CFBundleVersion raw "$plist") == "$version" ]]
[[ $(plutil -extract CFBundleIdentifier raw "$plist") == local.naon.minicap ]]
codesign --verify --strict "$app"
codesign -dv "$app" 2>&1 | grep -Fx 'Signature=adhoc'
if ! git diff --quiet HEAD --; then
    echo "Commit release inputs before packaging the source archive." >&2
    exit 1
fi
out=build/dist
mkdir -p "$out"
zip="MiniCap-$tag-macos-arm64.zip"
src="MiniCap-$tag-source.tar.gz"
ditto -c -k --norsrc --keepParent "$app" "$out/$zip"
git archive --prefix="MiniCap-$version/" HEAD | gzip -n > "$out/$src"
sed -e "s/@VERSION@/$version/g" -e "s/@SOURCE_SHA@/$(shasum -a 256 "$out/$src" | cut -d' ' -f1)/g" \
    -e "s|@ODIN_URL@|$odin_url|g" -e "s/@ODIN_SHA@/$odin_sha/g" \
    packaging/minicap.rb.in > "$out/minicap.rb"
cd "$out"
ruby -c minicap.rb
shasum -a 256 "$zip" "$src" minicap.rb > checksums.txt
shasum -a 256 -c checksums.txt
