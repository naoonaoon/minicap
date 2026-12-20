<h1 align="center">MiniCap</h1>

<p align="center">
  <img src="docs/media/paste-queue.gif" width="840" alt="Paste an email address and surname in order, then merge John and Doe with a space and paste the full name.">
</p>

<p align="center">
  <strong>A minimal clipboard manager for Mac.</strong><br>
  Paste items in order with <kbd>⌘ V</kbd>, or merge text and paste it all at once.
</p>

<p align="center">
  <a href="https://github.com/naoonaoon/minicap/releases"><img alt="Release" src="https://img.shields.io/github/v/release/naoonaoon/minicap?include_prereleases&amp;label=release&amp;color=orange&amp;style=plastic"></a>
  <a href="https://github.com/naoonaoon/minicap/actions/workflows/ci.yml?query=branch%3Amain"><img alt="CI on main" src="https://img.shields.io/github/actions/workflow/status/naoonaoon/minicap/ci.yml?branch=main&amp;label=CI&amp;logo=github&amp;style=plastic"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue?style=plastic"></a>
  <a href="#install-with-homebrew"><img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-555?logo=apple&amp;style=plastic"></a>
  <a href="https://github.com/naoonaoon/minicap/graphs/contributors"><img alt="Contributors" src="https://img.shields.io/github/contributors/naoonaoon/minicap?color=orange&amp;style=plastic"></a>
</p>

<p align="center">
  <a href="#install-with-homebrew">Install</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="README.ja.md">日本語</a>
</p>

## Install with Homebrew

**Apple Silicon · macOS 14 or later** · v0.4.2 pre-release

```sh
brew install naoonaoon/tap/minicap
open "$(brew --prefix minicap)/libexec/MiniCap.app"
```

Look for MiniCap in the menu bar. Press <kbd>⌘ ⇧ V</kbd> to open your history. Run one copy at a time.

To start MiniCap automatically when you sign in, right-click its menu bar icon and select **Launch at Login**. If the menu says **Approve Launch at Login…**, select it and allow MiniCap in System Settings.

<details>
<summary>Homebrew setup, trust prompts, and upgrades</summary>

The [Homebrew formula](https://github.com/naoonaoon/homebrew-tap) builds MiniCap locally with a temporary Odin compiler. If you need Xcode Command Line Tools, run `xcode-select --install`.

If Homebrew requires explicit trust, run `brew tap naoonaoon/tap`, review the formula, then run `brew trust --formula naoonaoon/tap/minicap` and retry installation.

In Finder, press `Cmd+Shift+G` and enter the path printed by `brew --prefix minicap`. Open **libexec**, then **MiniCap.app**. Quit MiniCap before running `brew upgrade naoonaoon/tap/minicap`, then open it again.

</details>

<details>
<summary>Prebuilt app</summary>

Download `MiniCap-v0.4.2-macos-arm64.zip` and `checksums.txt` from the [v0.4.2 pre-release](https://github.com/naoonaoon/minicap/releases/tag/v0.4.2). Run this command in the download directory and compare the digest with the corresponding line in `checksums.txt`.

```sh
shasum -a 256 MiniCap-v0.4.2-macos-arm64.zip
```

If the digest matches, unzip the archive and move **MiniCap.app** to **Applications** before opening it. The app has an ad hoc signature. Apple has not notarized it. macOS may warn or block the first launch. If blocked, use the source build below.

</details>

<details>
<summary>Build from source</summary>

Install Xcode Command Line Tools. The build fetches Odin `dev-2026-12` and verifies its SHA-256 digest.

```sh
git clone https://github.com/naoonaoon/minicap.git
cd minicap
git checkout v0.4.2
make test
make build
```

To install, copy `build/MiniCap.app` to **Applications** in Finder and open it there. For development, `make debug` builds a debug bundle and `make run` launches the local build. Use `make smoke` for GUI tests in a desktop session, `make release` to package a committed checkout, and `make clean` to remove build outputs.

</details>

## Try the demo

MiniCap keeps text, links, and images on your Mac. Copy these fictional values one line at a time. Wait about a second between copies. Allow clipboard access if macOS asks.

```text
John
Doe
john@example.com
```

> **Copy only** · No Accessibility permission needed<br>
> Press `Cmd+Shift+V`, then `j` twice to highlight **John**. Press `Enter` without pressing `s`. In a blank document, press `Cmd+V` to paste **John**.

### Try a paste queue

To start a queue, grant [Accessibility access](#permissions).

1. Click the email field in a form. Press `Cmd+Shift+V`.
2. Press `s` on `john@example.com`. Press `j` to move to **Doe**, then `s` to select it.
3. Press `Enter`. The queue shows **2 left**.
4. Press `Cmd+V` to paste `john@example.com`. When the queue shows **1 left**, move to the surname field and press `Cmd+V` to paste **Doe**.

Normal paste resumes when the queue is empty. New copies leave the queue intact.

### Merge a first and last name

The second half of the demo uses the same history and requires Accessibility access.

1. Click the full name field and press `Cmd+Shift+V`.
2. Press `j` twice to reach **John**, then `s` to select it. Press `k` to move up to **Doe**, then `s` again.
3. Press `m` to preview the merge. Press `Cmd+3` to insert a space.
4. When the preview shows **John Doe**, press `Enter` to paste the full name.

## Keyboard shortcuts

Press `?` in history or click the `?` button beside the search field to see shortcuts. Click a tab or use the left and right arrow keys to switch between History, Search, Merge and Queue. Press `Esc` to return.

Hover over a row and click the checkbox to select it. The footer shows available actions as you select items.

| Action | History | Search |
| --- | --- | --- |
| Open or close history | <kbd>Cmd+Shift+V</kbd> | <kbd>Cmd+Shift+V</kbd> |
| Move down or up | <kbd>j</kbd> or <kbd>k</kbd> | <kbd>Ctrl+J</kbd> or <kbd>Ctrl+K</kbd> |
| Search | <kbd>/</kbd> | Type to filter |
| Select or deselect | <kbd>s</kbd> | <kbd>Ctrl+S</kbd> |
| Preview a merge | <kbd>m</kbd> | <kbd>Ctrl+M</kbd> |
| Copy the highlighted item or start a queue in selection order | <kbd>Enter</kbd> | <kbd>Enter</kbd> |
| Pin or unpin | <kbd>p</kbd> |  |
| Delete | <kbd>d</kbd> |  |
| Go back | <kbd>Esc</kbd> closes history | <kbd>Esc</kbd> keeps the results |
| Filter by All, Text, URL, Images, or Pinned | <kbd>Cmd+1</kbd> through <kbd>Cmd+5</kbd> | Same |
| Open settings | <kbd>Cmd+,</kbd> | Same |

In the queue, press `Cmd+V` to paste the next item or `Esc` to cancel. In a merge preview, choose `Cmd+1` newline, `Cmd+2` comma, `Cmd+3` space, `Cmd+4` tab, or `Cmd+5` no separator. Press `Enter` to paste or `Esc` to go back.

## Permissions

- Allow clipboard access if macOS asks. MiniCap reads copied items to record history.
- For queues, double-click paste, and merged paste, allow MiniCap to send keystrokes under **System Settings > Privacy & Security > Accessibility**. macOS 27.2 calls this **Device Control and Data Access**. Without permission, use `Enter` on a single highlighted item, then paste with `Cmd+V`.
- After an upgrade or move, macOS may require approval again. If the old entry is still enabled, remove just MiniCap from the permission list and add the current app.

## Privacy

MiniCap stores **unencrypted history** in `~/Library/Application Support/MiniCap/`. It saves text and source identifiers in `history.json` and images in separate files. The app sends no telemetry and makes no network requests.

Right-click the menu bar icon and choose **Pause** to stop recording or **Resume** to start again. MiniCap still honors app exclusions saved in earlier versions.

Open **Settings…** to choose English or Japanese, change the history shortcut, or adjust the limit of 500 unpinned items. The language changes when you save. **Clear history…** asks for confirmation before removing all history, including pins and the paste queue. The system clipboard keeps its contents.

## Known limitations

- Polling every 0.4 seconds can miss rapid copies.
- MiniCap skips recognized confidential and temporary clipboard markers. Apps can omit markers, and switching apps can affect source detection. Pause recording before copying secrets.
- Queues need exclusive access to Cmd+V and Esc while active. Merging supports only text and URLs.

## Uninstall

Right-click the menu bar icon and choose **Quit**. Run `brew uninstall naoonaoon/tap/minicap` for Homebrew installations. For manual installations, move **MiniCap.app** to the Trash. To erase saved history, also move `~/Library/Application Support/MiniCap/` to the Trash.

## Contributing

See the [contributor guide](CONTRIBUTING.md) or [日本語版ガイド](CONTRIBUTING.ja.md) to report bugs and submit changes.

## License

[MIT](LICENSE) · Built with [Odin](https://github.com/odin-lang/Odin).
