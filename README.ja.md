# MiniCap

![メールアドレスと姓を順番に貼り付け、次に Mina と Rivera をスペースで結合して氏名欄に貼り付けるデモ](docs/media/paste-queue.gif)

[![リリース](https://img.shields.io/github/v/release/naoonaoon/minicap?include_prereleases&label=release&color=orange&style=plastic)](https://github.com/naoonaoon/minicap/releases)
[![メインブランチのビルド](https://img.shields.io/github/actions/workflow/status/naoonaoon/minicap/ci.yml?branch=main&label=CI&logo=github&style=plastic)](https://github.com/naoonaoon/minicap/actions/workflows/ci.yml?query=branch%3Amain)
[![MIT ライセンス](https://img.shields.io/badge/license-MIT-blue?style=plastic)](LICENSE)
[![macOS 14 以降](https://img.shields.io/badge/macOS-14%2B-555?logo=apple&style=plastic)](#homebrew-でインストール)
[![貢献者数](https://img.shields.io/github/contributors/naoonaoon/minicap?color=orange&style=plastic)](https://github.com/naoonaoon/minicap/graphs/contributors)

[English](README.md) · 日本語

**Mac のためのミニマルクリップボード。**

まとめてコピーして、`Cmd+V` で1件ずつ貼り付け。選んだテキストを `m` で結合して、一度に貼り付けることもできます。テキスト、URL、画像の履歴は Mac の中だけに保存します。

## Homebrew でインストール

**Apple シリコン搭載の Mac と macOS 14 以降**が必要です。v0.2.0 はプレリリース版です。Xcode Command Line Tools が未導入の場合は、先に `xcode-select --install` を実行します。

```sh
brew install naoonaoon/tap/minicap
open "$(brew --prefix minicap)/libexec/MiniCap.app"
```

起動するとメニューバーに MiniCap のアイコンが表示されます。複数の MiniCap を同時に起動しないでください。

[Homebrew のインストール定義](https://github.com/naoonaoon/homebrew-tap)は、一時的に取得した Odin コンパイラでアプリをビルドします。Homebrew が信頼の確認を求めたら、`brew tap naoonaoon/tap` を実行し、定義の内容を確認してください。信頼できる場合は `brew trust --formula naoonaoon/tap/minicap` を実行し、インストールをやり直します。

[配布版のダウンロードとソースからのビルド](#その他のインストール方法)も選べます。

## 貼り付けキューを試す

次の架空のデータを上から1行ずつ、1秒ほど間隔を空けてコピーします。macOS がクリップボードへのアクセスを求めたら許可してください。

```text
Mina
Rivera
mina@example.com
```

**アクセシビリティを許可せずに試す場合**は、`Cmd+Shift+V` で履歴を開きます。`j` を2回押して **Mina** に移動し、`s` を押さずに `Enter` を押します。空の書類で `Cmd+V` を押すと **Mina** が貼り付けられます。

**キューを使う場合**は、先に[アクセシビリティを許可](#権限の設定)します。

1. フォームのメールアドレス欄をクリックし、`Cmd+Shift+V` で履歴を開きます。
2. **mina@example.com** で `s` を押します。`j` で **Rivera** に移動し、もう一度 `s` を押します。
3. `Enter` を押すとキューが始まり、**2 left**（残り2件）と表示されます。
4. `Cmd+V` で **mina@example.com** を貼り付けます。**1 left** に変わったら姓の欄に移動し、もう一度 `Cmd+V` を押すと **Rivera** が入ります。

最後の項目を貼り付けると、通常の貼り付けに戻ります。途中で別のものをコピーしても、キューの順番は変わりません。

## 氏名を結合して貼り付ける

動画の後半では、先ほどの履歴から氏名を作ります。アクセシビリティの許可が必要です。

1. 氏名欄にカーソルを置き、`Cmd+Shift+V` で履歴を開きます。
2. `j` を2回押して **Mina** に移動し、`s` で選択します。`k` で **Rivera** に戻り、`s` を押します。
3. `m` で結合プレビューを開き、`3`（**Space**）を押します。
4. **Mina Rivera** と表示されたら、`Enter` で氏名欄に貼り付けます。

## その他のインストール方法

### Homebrew 版の再起動と更新

Finder で `Cmd+Shift+G` を押し、`brew --prefix minicap` の実行結果を入力します。**libexec** を開き、**MiniCap.app** を起動します。

更新するには MiniCap を終了し、`brew upgrade naoonaoon/tap/minicap` を実行してから再度起動します。

### 配布版

[v0.2.0 のリリースページ](https://github.com/naoonaoon/minicap/releases/tag/v0.2.0)から `MiniCap-v0.2.0-macos-arm64.zip` と `checksums.txt` をダウンロードします。保存先で次のコマンドを実行し、結果が `checksums.txt` の該当行と一致することを確認します。

```sh
shasum -a 256 MiniCap-v0.2.0-macos-arm64.zip
```

一致したら ZIP を展開し、**MiniCap.app** を **アプリケーション** に移して起動します。配布版はアドホック署名済みで、Apple の公証は受けていません。初回起動時に警告が出ることがあります。macOS が起動をブロックした場合は、次の手順でソースからビルドしてください。

### ソースからビルド

Xcode Command Line Tools をインストールします。ビルド時に Odin `dev-2026-12` を取得し、SHA-256 を照合します。

```sh
git clone https://github.com/naoonaoon/minicap.git
cd minicap
git checkout v0.2.0
make test
make build
```

Finder で `build/MiniCap.app` を **アプリケーション** にコピーし、そこから起動します。

開発時は `make debug` でデバッグ版をビルドし、`make run` でローカルビルドを起動できます。デスクトップ環境での GUI テストには `make smoke`、コミット済みのソースのパッケージ化には `make release`、ビルド成果物の削除には `make clean` を使います。

## 権限の設定

- 履歴を記録するため、macOS がクリップボードへのアクセスを求めたら許可します。
- キュー、ダブルクリック、結合後の貼り付けでは、MiniCap がキー入力を送信します。**システム設定 > プライバシーとセキュリティ > アクセシビリティ** で MiniCap を許可してください。macOS 27.2 の英語表記は **Device Control and Data Access** です。
- 許可しない場合も、履歴で `s` を使わずに1件にカーソルを合わせて `Enter` でコピーし、貼り付け先で `Cmd+V` を押せます。
- 更新や移動の後は再度許可を求められる場合があります。以前の登録が有効なままなら、一覧から MiniCap だけを削除し、現在のアプリを追加してください。

## キーボードショートカット

| 操作 | 履歴 | 検索中 |
| --- | --- | --- |
| 履歴を開く・閉じる | Cmd+Shift+V | Cmd+Shift+V |
| 下・上に移動 | j・k | Ctrl+J・Ctrl+K |
| 検索 | / | 入力して絞り込み |
| 選択・解除 | s | Ctrl+S |
| 結合結果をプレビュー | m | Ctrl+M |
| カーソル位置の項目をコピー、または選択順にキューを開始 | Enter | Enter |
| ピン留め・解除 | p | |
| 削除 | d | |
| 戻る | Esc で履歴を閉じる | Esc で検索結果を残して履歴に戻る |
| すべて・テキスト・URL・画像・ピン留めで絞り込み | Cmd+1 から Cmd+5 | 同左 |
| 設定を開く | Cmd+, | 同左 |

キューの実行中は `Cmd+V` で次の項目を貼り付け、`Esc` で中止します。

結合プレビューでは区切り文字を選べます。`1` は改行、`2` はカンマ、`3` はスペース、`4` はタブ、`5` は区切りなしです。`Enter` で貼り付け、`Esc` で戻ります。

## プライバシー

履歴は `~/Library/Application Support/MiniCap/` に暗号化せずに保存します。テキストとコピー元の識別子は `history.json` に、画像は個別のファイルに保存します。MiniCap は利用状況を送信せず、ネットワーク通信も行いません。

メニューバーのアイコンを右クリックすると、**Pause recording**（記録を一時停止）、**Skip next copy**（次のコピーを記録しない）、**Clear history**（履歴を消去）を選べます。履歴を消去するとピン留めとキューも消えます。システムのクリップボードには内容が残ります。

**Settings** で、記録対象から外すアプリをバンドル ID で指定できます。ピン留めを除く履歴の上限も変更できます。初期設定は500件です。

## 既知の制限

- 0.4秒ごとにクリップボードを確認するため、短時間に続けてコピーすると記録が抜ける場合があります。
- 機密情報や一時データを示す既知の印がある項目は記録しません。アプリによっては印が付かず、アプリの切り替えでコピー元の判定がずれることもあります。機密情報をコピーする前に記録を一時停止してください。
- キューの実行中は MiniCap が `Cmd+V` と `Esc` を占有します。結合できるのはテキストと URL です。

## アンインストール

メニューバーのアイコンを右クリックし、**Quit MiniCap** を選びます。Homebrew 版は `brew uninstall naoonaoon/tap/minicap` を実行します。手動でインストールした場合は **MiniCap.app** をゴミ箱に移します。履歴も削除する場合は `~/Library/Application Support/MiniCap/` もゴミ箱に移してください。

## 開発に参加する

不具合の報告、変更の提案、プルリクエストのテストと提出については、[コントリビューターガイド](CONTRIBUTING.ja.md)をご覧ください。

## ライセンス

[MIT](LICENSE) で公開しています。開発言語は [Odin](https://github.com/odin-lang/Odin) です。
