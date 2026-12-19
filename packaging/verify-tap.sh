#!/bin/bash
set -euo pipefail

assets=${1:?Supply the downloaded release directory}
cmp build/dist/checksums.txt "$assets/checksums.txt"
(cd "$assets" && shasum -a 256 -c checksums.txt)
grep -Fxq "  version \"$VERSION\"" "$assets/minicap.rb"

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1
name=naoonaoon/tap/minicap
if [[ -d "$(brew --cellar)/minicap" ]]; then
    echo "Expected a fresh runner without MiniCap" >&2
    exit 1
fi
brew tap naoonaoon/tap
tap=$(brew --repository naoonaoon/tap)
formula="$tap/Formula/minicap.rb"
[[ -z $(git -C "$tap" status --porcelain) ]] || { echo "Dirty tap checkout" >&2; exit 1; }
if ! cmp -s "$assets/minicap.rb" "$formula"; then
    ruby -rrubygems -e '
        current = File.read(ARGV[0])[/^  version "(\d+\.\d+\.\d+)"$/, 1]
        abort "Cannot determine tap version" unless current
        abort "Refusing to replace v#{current} with v#{ARGV[1]}" unless Gem::Version.new(current) < Gem::Version.new(ARGV[1])
    ' "$formula" "$VERSION"
    cp "$assets/minicap.rb" "$formula"
fi

if brew help trust >/dev/null 2>&1; then
    brew trust --formula "$name"
fi
brew install --build-from-source "$name"
brew test "$name"
plist="$(brew --prefix minicap)/libexec/MiniCap.app/Contents/Info.plist"
[[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$VERSION" ]]
