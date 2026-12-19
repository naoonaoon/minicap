# MiniCap

![Paste an email address and surname in order, then merge Mina and Rivera with a space and paste the full name.](docs/media/paste-queue.gif)

[![Release](https://img.shields.io/github/v/release/naoonaoon/minicap?include_prereleases&label=release&color=orange&style=plastic)](https://github.com/naoonaoon/minicap/releases)
[![CI on main](https://img.shields.io/github/actions/workflow/status/naoonaoon/minicap/ci.yml?branch=main&label=CI&logo=github&style=plastic)](https://github.com/naoonaoon/minicap/actions/workflows/ci.yml?query=branch%3Amain)
[![MIT license](https://img.shields.io/badge/license-MIT-blue?style=plastic)](LICENSE)
[![macOS 14 or later](https://img.shields.io/badge/macOS-14%2B-555?logo=apple&style=plastic)](#install-with-homebrew)
[![Contributors](https://img.shields.io/github/contributors/naoonaoon/minicap?color=orange&style=plastic)](https://github.com/naoonaoon/minicap/graphs/contributors)

English · [日本語](README.ja.md)

**A minimal clipboard manager for Mac.**

Copy a few items, then press `Cmd+V` to paste them one by one. To combine text, select the items and press `m` to preview the result. Your text, links, and images stay on your Mac.

## Install with Homebrew

You need an **Apple Silicon Mac running macOS 14 or later**. MiniCap v0.2.0 is a pre-release. Install Xcode Command Line Tools with `xcode-select --install` if needed.

```sh
brew install naoonaoon/tap/minicap
open "$(brew --prefix minicap)/libexec/MiniCap.app"
```

Look for MiniCap in the menu bar. Run one copy at a time. The [Homebrew formula](https://github.com/naoonaoon/homebrew-tap) builds locally with a temporary Odin compiler.

If Homebrew requires explicit trust, run `brew tap naoonaoon/tap`, review the formula, then run `brew trust --formula naoonaoon/tap/minicap` and retry installation.

[Download the app or build from source](#other-installation-options).

## Try a paste queue

Copy these fictional values one line at a time. Wait about a second between copies. Allow clipboard access if macOS asks.

```text
Mina
Rivera
mina@example.com
```

**Try copy-only mode without Accessibility access.** Press `Cmd+Shift+V`. Press `j` twice to highlight **Mina**. Press `Enter` without pressing `s`. In a blank document, press `Cmd+V` to paste **Mina**.

**To paste a queue**, grant [Accessibility access](#permissions).

1. Click the email field in a form. Press `Cmd+Shift+V`.
2. Press `s` on **mina@example.com**. Press `j` to move to **Rivera**, then `s` to select it.
3. Press `Enter`. The queue shows **2 left**.
4. Press `Cmd+V` to paste **mina@example.com**. When the queue shows **1 left**, move to the surname field and press `Cmd+V` to paste **Rivera**.

Normal paste resumes when the queue is empty. New copies leave the queue intact.

## Merge a first and last name

The second half of the demo uses the same history and requires Accessibility access.

1. Click the full name field and press `Cmd+Shift+V`.
2. Press `j` twice to reach **Mina**, then `s` to select it. Press `k` to move up to **Rivera**, then `s` again.
3. Press `m` to preview the merge. Press `3` for **Space**.
4. When the preview shows **Mina Rivera**, press `Enter` to paste the full name.

## Other installation options

### Reopen or upgrade a Homebrew installation

In Finder, press `Cmd+Shift+G` and enter the path printed by `brew --prefix minicap`. Open **libexec**, then **MiniCap.app**. Quit MiniCap before running `brew upgrade naoonaoon/tap/minicap`, then open it again.

### Prebuilt app

Download `MiniCap-v0.2.0-macos-arm64.zip` and `checksums.txt` from the [v0.2.0 pre-release](https://github.com/naoonaoon/minicap/releases/tag/v0.2.0). Run this command in the download directory and compare the digest with the corresponding line in `checksums.txt`.

```sh
shasum -a 256 MiniCap-v0.2.0-macos-arm64.zip
```

If the digest matches, unzip the archive and move **MiniCap.app** to **Applications** before opening it. The app has an ad hoc signature. Apple has not notarized it. macOS may warn or block the first launch. If blocked, use the source build below.

### Build from source

Install Xcode Command Line Tools. The build fetches Odin `dev-2026-12` and verifies its SHA-256 digest.

```sh
git clone https://github.com/naoonaoon/minicap.git
cd minicap
git checkout v0.2.0
make test
make build
```

To install, copy `build/MiniCap.app` to **Applications** in Finder and open it there. For development, `make debug` builds a debug bundle and `make run` launches the local build. Use `make smoke` for GUI tests in a desktop session, `make release` to package a committed checkout, and `make clean` to remove build outputs.

## Permissions

- Allow clipboard access if macOS asks. MiniCap reads copied items to record history.
- For queues, double-click paste, and merged paste, allow MiniCap to send keystrokes under **System Settings > Privacy & Security > Accessibility**. macOS 27.2 calls this **Device Control and Data Access**. Without permission, use `Enter` on a single highlighted item, then paste with `Cmd+V`. Queues require permission.
- After an upgrade or move, macOS may require approval again. If the old entry is still enabled, remove just MiniCap from the permission list and add the current app.

## Keyboard shortcuts

| Action | History | Search |
| --- | --- | --- |
| Open or close history | Cmd+Shift+V | Cmd+Shift+V |
| Move down or up | j or k | Ctrl+J or Ctrl+K |
| Search | / | Type to filter |
| Select or deselect | s | Ctrl+S |
| Preview a merge | m | Ctrl+M |
| Copy the highlighted item or start a queue in selection order | Enter | Enter |
| Pin or unpin | p | |
| Delete | d | |
| Go back | Esc closes history | Esc keeps the results |
| Filter by All, Text, URL, Images, or Pinned | Cmd+1 through Cmd+5 | Same |
| Open settings | Cmd+, | Same |

In the queue, press `Cmd+V` to paste the next item or `Esc` to cancel. In a merge preview, choose `1` newline, `2` comma, `3` space, `4` tab, or `5` no separator. Press `Enter` to paste or `Esc` to go back.

## Privacy

MiniCap stores unencrypted history in `~/Library/Application Support/MiniCap/`. It saves text and source identifiers in `history.json` and images in separate files. The app sends no telemetry and makes no network requests.

Right-click the menu bar icon to **Pause recording**, **Skip next copy**, or **Clear history**. Clearing history includes pins and the queue. The system clipboard retains its contents. In **Settings**, exclude apps by bundle ID or change the default limit of 500 unpinned items.

## Known limitations

- Polling every 0.4 seconds can miss rapid copies.
- MiniCap skips recognized confidential and temporary clipboard markers. Apps can omit markers, and switching apps can affect source detection. Pause recording before copying secrets.
- Queues need exclusive access to Cmd+V and Esc while active. Merging supports only text and URLs.

## Uninstall

Right-click the menu bar icon and choose **Quit MiniCap**. Run `brew uninstall naoonaoon/tap/minicap` for Homebrew installations. For manual installations, move **MiniCap.app** to the Trash. To erase saved history, also move `~/Library/Application Support/MiniCap/` to the Trash.

## Contributing

[日本語版のコントリビューターガイド](CONTRIBUTING.ja.md)

See the [contributor guide](CONTRIBUTING.md) to report a bug, propose a change, or test and submit a pull request.

## License

[MIT](LICENSE). Built with [Odin](https://github.com/odin-lang/Odin).
