# Repository Guidelines

## Project Structure

MiniCap is a local clipboard manager for Apple Silicon Macs running macOS 14 or later.

- `model/` owns history, search, selection, paste queues, merging, and persistence. Keep it independent of AppKit. Model tests live beside the code they cover.
- `app/controller/` is the main package. `main.odin` registers AppKit classes, `lifecycle.odin` starts and stops the app, and `actions.odin` connects menus and panel callbacks.
- `app/cocoa/` calls the Objective-C runtime with fixed arm64 signatures. Match argument and return types to the macOS SDK.
- `app/clipboard/` checks privacy exclusions and reads text, URLs, and images. In the controller, `capture.odin` records accepted changes and `copy.odin` marks MiniCap’s own writes as seen.
- `app/panel/` defines controls, row drawing, and key codes. In the controller, `panel_*.odin` handles layout, cells, keys, and merge previews. `history.odin` maps rows to model entries. Views borrow strings until the next model mutation.
- `app/storage/` owns pending images and write jobs. `app/controller/store.odin` sends the serial writer a history snapshot and the image names retained by history and the queue. Failed images stay available for paste and retry.
- `app/delivery/` binds Carbon and Application Services. In the controller, `hotkeys.odin` handles shortcuts, `paste_queue.odin` manages temporary keys, and `paste.odin` advances the queue after delayed Cmd+V delivery.
- `app/Info.plist` defines bundle metadata. Generated binaries and bundles belong in `build/`.

All app and test source is Odin. AppKit provides native text composition, panels, menus and the pasteboard through the macOS Objective-C runtime. Carbon registers global shortcuts. Accessibility and Core Graphics authorize and deliver key events to the original process. ImageIO decodes thumbnails. Dispatch runs the serial writer and returns UI updates to the main queue.

## Build and Run

Install Xcode Command Line Tools. The build verifies and caches the pinned Odin compiler under `build/toolchain/`. Run commands from the repository root.

- `./build.sh` compiles the Odin app, then signs and verifies the bundle.
- `open build/MiniCap.app` launches the menu bar app. Press Cmd+Shift+V to open history.

Use `make debug` for a debug bundle. The default signature is ad hoc. Set `MINICAP_SIGN_IDENTITY` to a consistent signing identity to reduce permission issues across rebuilds.

## Coding Style

Keep each Odin file within 80 physical lines, including comments and blank lines. Split files by behavior. Use four spaces for indentation. Follow Odin’s existing `snake_case` procedures and capitalized types. Use lowerCamelCase for AppKit selectors. Initialize the Odin context in callbacks from macOS before calling Odin procedures. Keep UI state on the main thread and pass owned snapshots to the serial writer.

## Testing

Run `make test` to check the 80-line limit and run Odin’s `core:testing` suite in each package with `*_test.odin` files under `model/` or `app/`. Add behavior-focused `@(test)` procedures to `model/*_test.odin`, following names such as `snapshot_roundtrip`.

For changes to the app or macOS bindings, run the GUI checks in `app/controller/*_smoke.odin` from a desktop session.

```sh
make smoke
```

CI runs `make release`, which includes `make test`, then `make smoke` on pull requests, main and release tags. The smoke app uses temporary storage and a private pasteboard. It simulates permission checks, loss of focus and key delivery. Never log clipboard contents.

Run `make smoke SMOKE_BATCHES=100` for a longer storage test. Each batch queues an image save and thumbnail, deletes the image from history, then records 16 copies while the writer is suspended. After both queues drain, the test checks the restored order, file removal and release of the thumbnail view.

Keep `model/testdata/legacy/` unchanged. Its synthetic history comes from the writer at `19d7976`. The model test checks the original records and a round trip. The GUI test verifies that the PNG still copies with the same bytes.

### Manual desktop checks

Use the regular app in a test account. Copy `alpha` and `日本語` separately, waiting for each to appear in history. Open a blank TextEdit document.

- [ ] Press Cmd+Shift+V, then /, and compose `日本語` with the Japanese IME. Use Space to convert and Return to confirm. The panel should stay open and show the matching item. Press Esc twice to leave search and close the panel.
- [ ] With Accessibility denied, reopen history. Use the arrow keys to move and `s` to select each item. Press Enter. Verify that MiniCap shows a permission message and leaves TextEdit empty. Reopen history with no selections, highlight `alpha`, and press Enter. Verify that Cmd+V in TextEdit pastes `alpha` once.
- [ ] Grant Accessibility and relaunch MiniCap if needed. Place the caret in TextEdit. Open history, select `日本語` then `alpha` with `s`, and press Enter. Press Cmd+V twice, waiting for the queue to advance. Verify that TextEdit keeps focus and receives `日本語alpha` at the caret without another click.

## Commits and Pull Requests

Use short, imperative subjects such as `Preserve selection after merge preview`. Describe the behavior change, link relevant issues, and list tests run. Include a screenshot with synthetic data for visible UI changes.

## Releases

Use SemVer. Keep the initial prototype at v0.1.0, use v0.1.x for fixes, v0.2.0 and later minors for features, and v1.0.0 for stability.

1. Change `CFBundleShortVersionString` in `app/Info.plist`. Add optional notes at `.github/releases/vX.Y.Z.md`. Update versioned README links. Commit, run `make release`, and merge to main after CI passes.
2. From the verified main commit, run `git tag vX.Y.Z` and `git push origin vX.Y.Z`. The workflow marks v0 releases as pre-releases. Never replace a published tag or asset.
3. Download the release assets with `gh release download vX.Y.Z --dir build/tap-update` into an empty directory. Run `(cd build/tap-update && shasum -a 256 -c checksums.txt)`. Review and copy `minicap.rb` into `Formula/` in a checkout of `naoonaoon/homebrew-tap`, then commit and push there. Test a fresh install and `brew test naoonaoon/tap/minicap`.
