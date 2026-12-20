<h1 align="center">MiniCap</h1>

<p align="center">
  <img src="docs/media/paste-queue.gif" width="840" alt="メールアドレスと姓を順番に貼り付け、次に John と Doe をスペースで結合して氏名欄に貼り付けるデモ">
</p>

<p align="center">
  <strong>Mac のためのミニマルクリップボード。</strong><br>
  まとめてコピーして、<kbd>⌘ V</kbd> で順番に貼り付け。テキストは結合して一度に貼り付けられます。
</p>

<p align="center">
  <a href="https://github.com/naoonaoon/minicap/releases"><img alt="リリース" src="https://img.shields.io/github/v/release/naoonaoon/minicap?include_prereleases&amp;label=release&amp;color=orange&amp;style=plastic"></a>
  <a href="https://github.com/naoonaoon/minicap/actions/workflows/ci.yml?query=branch%3Amain"><img alt="メインブランチのビルド" src="https://img.shields.io/github/actions/workflow/status/naoonaoon/minicap/ci.yml?branch=main&amp;label=CI&amp;logo=github&amp;style=plastic"></a>
  <a href="LICENSE"><img alt="MIT ライセンス" src="https://img.shields.io/badge/license-MIT-blue?style=plastic"></a>
  <a href="#homebrew-でインストール"><img alt="macOS 14 以降" src="https://img.shields.io/badge/macOS-14%2B-555?logo=apple&amp;style=plastic"></a>
  <a href="https://github.com/naoonaoon/minicap/graphs/contributors"><img alt="貢献者数" src="https://img.shields.io/github/contributors/naoonaoon/minicap?color=orange&amp;style=plastic"></a>
</p>

<p align="center">
  <a href="#homebrew-でインストール">インストール</a> ·
  <a href="#キーボードショートカット">キー操作</a> ·
  <a href="#プライバシー">プライバシー</a> ·
  <a href="README.md">English</a>
</p>

## Homebrew でインストール

**Apple シリコン搭載 Mac · macOS 14 以降** · v0.4.2 プレリリース版

```sh
brew install naoonaoon/tap/minicap
open "$(brew --prefix minicap)/libexec/MiniCap.app"
```

メニューバーに MiniCap が表示されたら、<kbd>⌘ ⇧ V</kbd> で履歴を開けます。複数の MiniCap を同時に起動しないでください。

次回からログイン時に MiniCap を自動で起動するには、メニューバーのアイコンを右クリックして **ログイン時に起動** を選びます。**ログイン時の起動を許可…** と表示されたら、選択してシステム設定で MiniCap を許可してください。

<details>
<summary>Homebrew の事前準備・信頼の確認・更新</summary>

[Homebrew のインストール定義](https://github.com/naoonaoon/homebrew-tap)に従って、一時的に取得した Odin コンパイラでビルドします。Xcode Command Line Tools が未導入の場合は `xcode-select --install` を実行してください。

Homebrew が信頼の確認を求めたら、`brew tap naoonaoon/tap` を実行し、定義の内容を確認してください。信頼できる場合は `brew trust --formula naoonaoon/tap/minicap` を実行し、インストールをやり直します。

Finder で `Cmd+Shift+G` を押し、`brew --prefix minicap` の実行結果を入力します。**libexec** を開き、**MiniCap.app** を起動します。

更新するには MiniCap を終了し、`brew upgrade naoonaoon/tap/minicap` を実行してから再度起動します。

</details>

<details>
<summary>配布版</summary>

[v0.4.2 のリリースページ](https://github.com/naoonaoon/minicap/releases/tag/v0.4.2)から `MiniCap-v0.4.2-macos-arm64.zip` と `checksums.txt` をダウンロードします。保存先で次のコマンドを実行し、結果が `checksums.txt` の該当行と一致することを確認します。

```sh
shasum -a 256 MiniCap-v0.4.2-macos-arm64.zip
```

一致したら ZIP を展開し、**MiniCap.app** を **アプリケーション** に移して起動します。配布版はアドホック署名済みで、Apple の公証は受けていません。初回起動時に警告が出ることがあります。macOS が起動をブロックした場合は、次の手順でソースからビルドしてください。

</details>

<details>
<summary>ソースからビルド</summary>

Xcode Command Line Tools をインストールします。ビルド時に Odin `dev-2026-12` を取得し、SHA-256 を照合します。

```sh
git clone https://github.com/naoonaoon/minicap.git
cd minicap
git checkout v0.4.2
make test
make build
```

Finder で `build/MiniCap.app` を **アプリケーション** にコピーし、そこから起動します。

開発時は `make debug` でデバッグ版をビルドし、`make run` でローカルビルドを起動できます。デスクトップ環境での GUI テストには `make smoke`、コミット済みのソースのパッケージ化には `make release`、ビルド成果物の削除には `make clean` を使います。

</details>

## デモを試す

テキスト、URL、画像の履歴は Mac 内に保存されます。次の架空のデータを上から1行ずつ、1秒ほど間隔を空けてコピーします。macOS がクリップボードへのアクセスを求めたら許可してください。

```text
John
Doe
john@example.com
```

> **コピーだけ試す** · アクセシビリティの許可は不要です<br>
> `Cmd+Shift+V` で履歴を開きます。`j` を2回押して **John** に移動し、`s` を押さずに `Enter` を押します。空の書類で `Cmd+V` を押すと **John** が貼り付けられます。

### 貼り付けキューを試す

**キューを使う場合**は、先に[アクセシビリティを許可](#権限の設定)します。

1. フォームのメールアドレス欄をクリックし、`Cmd+Shift+V` で履歴を開きます。
2. `john@example.com` で `s` を押します。`j` で **Doe** に移動し、もう一度 `s` を押します。
3. `Enter` を押すとキューが始まり、**2 left**（残り2件）と表示されます。
4. `Cmd+V` で `john@example.com` を貼り付けます。**1 left** に変わったら姓の欄に移動し、もう一度 `Cmd+V` を押すと **Doe** が入ります。

最後の項目を貼り付けると、通常の貼り付けに戻ります。途中で別のものをコピーしても、キューの順番は変わりません。

### 氏名を結合して貼り付ける

動画の後半では、先ほどの履歴から氏名を作ります。アクセシビリティの許可が必要です。

1. 氏名欄にカーソルを置き、`Cmd+Shift+V` で履歴を開きます。
2. `j` を2回押して **John** に移動し、`s` で選択します。`k` で **Doe** に戻り、`s` を押します。
3. `m` で結合プレビューを開き、`Cmd+3` でスペースを選びます。
4. **John Doe** と表示されたら、`Enter` で氏名欄に貼り付けます。

## キーボードショートカット

履歴で `?` を押すか、検索欄の横の `?` をクリックすると、ショートカット一覧が開きます。タブをクリックするか左右の矢印キーを押すと、履歴・検索中・結合・キューの操作を切り替えて確認できます。`Esc` で元の画面に戻ります。

行にポインタを合わせると、選択用のチェックボックスが表示されます。選択した件数に応じて、パネル下部に使える操作が表示されます。

| 操作 | 履歴 | 検索中 |
| --- | --- | --- |
| 履歴を開く・閉じる | <kbd>Cmd+Shift+V</kbd> | <kbd>Cmd+Shift+V</kbd> |
| 下・上に移動 | <kbd>j</kbd>・<kbd>k</kbd> | <kbd>Ctrl+J</kbd>・<kbd>Ctrl+K</kbd> |
| 検索 | <kbd>/</kbd> | 入力して絞り込み |
| 選択・解除 | <kbd>s</kbd> | <kbd>Ctrl+S</kbd> |
| 結合結果をプレビュー | <kbd>m</kbd> | <kbd>Ctrl+M</kbd> |
| カーソル位置の項目をコピー、または選択順にキューを開始 | <kbd>Enter</kbd> | <kbd>Enter</kbd> |
| ピン留め・解除 | <kbd>p</kbd> |  |
| 削除 | <kbd>d</kbd> |  |
| 戻る | <kbd>Esc</kbd> で履歴を閉じる | <kbd>Esc</kbd> で検索結果を残して履歴に戻る |
| すべて・テキスト・URL・画像・ピン留めで絞り込み | <kbd>Cmd+1</kbd> から <kbd>Cmd+5</kbd> | 同左 |
| 設定を開く | <kbd>Cmd+,</kbd> | 同左 |

キューの実行中は `Cmd+V` で次の項目を貼り付け、`Esc` で中止します。

結合プレビューでは区切り文字を選べます。`Cmd+1` は改行、`Cmd+2` はカンマ、`Cmd+3` はスペース、`Cmd+4` はタブ、`Cmd+5` は区切りなしです。`Enter` で貼り付け、`Esc` で戻ります。

## 権限の設定

- 履歴を記録するため、macOS がクリップボードへのアクセスを求めたら許可します。
- キュー、ダブルクリック、結合後の貼り付けでは、MiniCap がキー入力を送信します。**システム設定 > プライバシーとセキュリティ > アクセシビリティ** で MiniCap を許可してください。macOS 27.2 の英語表記は **Device Control and Data Access** です。
- 許可しない場合も、履歴で `s` を使わずに1件にカーソルを合わせて `Enter` でコピーし、貼り付け先で `Cmd+V` を押せます。
- 更新や移動の後は再度許可を求められる場合があります。以前の登録が有効なままなら、一覧から MiniCap だけを削除し、現在のアプリを追加してください。

## プライバシー

履歴は `~/Library/Application Support/MiniCap/` に**暗号化せずに保存**します。テキストとコピー元の識別子は `history.json` に、画像は個別のファイルに保存します。MiniCap は利用状況を送信せず、ネットワーク通信も行いません。

メニューバーのアイコンを右クリックし、**Pause** で記録を一時停止、**Resume** で再開します。以前のバージョンで除外したアプリは引き続き記録対象から外れます。

**Settings…** で **Language** を **Japanese** にして **Save** を押すと、日本語に切り替わります。**設定…** では履歴を開くショートカットと、ピン留めを除く履歴の上限（初期値500件）も変更できます。**履歴を消去…** を選んで消去を確定すると、ピン留めと貼り付けキューを含むすべての履歴が消えます。システムのクリップボードには内容が残ります。

## 既知の制限

- 0.4秒ごとにクリップボードを確認するため、短時間に続けてコピーすると記録が抜ける場合があります。
- 機密情報や一時データを示す既知の印がある項目は記録しません。アプリによっては印が付かず、アプリの切り替えでコピー元の判定がずれることもあります。機密情報をコピーする前に記録を一時停止してください。
- キューの実行中は MiniCap が `Cmd+V` と `Esc` を占有します。結合できるのはテキストと URL です。

## アンインストール

メニューバーのアイコンを右クリックし、**Quit** を選びます。Homebrew 版は `brew uninstall naoonaoon/tap/minicap` を実行します。手動でインストールした場合は **MiniCap.app** をゴミ箱に移します。履歴も削除する場合は `~/Library/Application Support/MiniCap/` もゴミ箱に移してください。

## 開発に参加する

不具合の報告、変更の提案、プルリクエストのテストと提出については、[コントリビューターガイド](CONTRIBUTING.ja.md)をご覧ください。

## ライセンス

[MIT ライセンス](LICENSE) · 開発言語は [Odin](https://github.com/odin-lang/Odin) です。
