# Shared by the local build and the generated Homebrew resource.
odin_version=dev-2026-12
odin_sha=bb143e9cfcab34212fe431d40d8b728d75e6d1fd6491d7c0fa91cf97e07ec1fe
odin_url="https://github.com/odin-lang/Odin/releases/download/$odin_version/odin-macos-arm64-$odin_version.tar.gz"

install_odin() {
    local dest="build/toolchain/$odin_version"
    if [[ ! -x "$dest/odin" ]]; then
        mkdir -p build/toolchain
        local tmp
        tmp=$(mktemp -d build/toolchain/download.XXXXXX)
        curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 "$odin_url" -o "$tmp/odin.tgz"
        echo "$odin_sha  $tmp/odin.tgz" | shasum -a 256 -c -
        mkdir "$tmp/sdk"
        tar -xzf "$tmp/odin.tgz" --strip-components=1 -C "$tmp/sdk"
        mv "$tmp/sdk" "$dest"
        rm "$tmp/odin.tgz"
        rmdir "$tmp"
    fi
    ODIN="$PWD/$dest/odin"
}
