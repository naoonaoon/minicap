# MiniCap に貢献するには

[English](CONTRIBUTING.md)

報告や使用例、テスト、スクリーンショットには、`alpha` や `mina@example.com` などの架空のデータを使ってください。実際のクリップボード履歴はアップロードしないでください。スクリーンショットを添付する前に、個人情報や機密情報を塗りつぶしてください。

## 不具合を報告する・変更を提案する

1. 操作や症状をキーワードに、[終了済みのものも含めて Issue を検索](https://github.com/naoonaoon/minicap/issues?q=is%3Aissue)します。たとえば、貼り付けキューの使用中にフォーカスが外れる場合は、`paste queue` や `loses focus` で検索します。
2. 同じ内容の Issue があれば、新たにわかった再現手順や使い方をコメントで補足します。修正版のリリース後も問題が起きる場合は、再現したバージョンを明記してください。
3. 該当する Issue がなければ、[不具合報告または機能要望を作成](https://github.com/naoonaoon/minicap/issues/new/choose)します。

不具合報告には、MiniCap と macOS のバージョン、MiniCap のインストール方法を記載してください。使ったアプリやショートカットを含めて再現手順を説明し、期待した動作、実際の動作、発生頻度を添えてください。

機能要望では、普段の作業を順に説明してください。どの手順で困っているのか、MiniCap で何ができると助かるのかも書いてください。

## ビルドして変更をテストする

macOS 14 以降を搭載した Apple シリコンの Mac が必要です。Xcode Command Line Tools が未導入の場合は、`xcode-select --install` でインストールします。[初回ビルド](AGENTS.md#build-and-run)時に、ビルドスクリプトが Odin をダウンロードして検証します。

GitHub で [MiniCap](https://github.com/naoonaoon/minicap) をフォークします。以下の `YOUR-USERNAME` は自分の GitHub ユーザー名に、`fix-paste-queue` は変更内容に合ったブランチ名に置き換えてください。

```sh
git clone https://github.com/YOUR-USERNAME/minicap.git
cd minicap
git switch -c fix-paste-queue main
make build
```

ビルドに成功すると `build/MiniCap.app` ができます。[プロジェクト構成](AGENTS.md#project-structure)で変更するファイルを確認し、[コーディング規約](AGENTS.md#coding-style)に沿って編集します。

- コードを変更したら、リポジトリのルートで `make test` を実行し、モデルの動作を確認します。
- アプリ本体や macOS のバインディングを変更した場合は、Mac のデスクトップにログインした状態で `make smoke` も実行します。

回帰テストの追加方法やデスクトップでの手動確認の手順は、[テストガイド](AGENTS.md#testing)を参照してください。

## プルリクエストを送る

1. [変更をコミット](AGENTS.md#commits-and-pull-requests)し、`git push -u origin HEAD` で自分のフォークにブランチをプッシュします。
2. `naoonaoon/minicap` の `main` ブランチ宛てにプルリクエストを作成します。[テンプレート](.github/pull_request_template.md)に沿って、変更内容、関連する Issue へのリンク、テスト結果を記載します。
3. 画面の表示を変更した場合は、架空のデータを使ったスクリーンショットを添付します。ドキュメントだけの変更なら、ローカルでのアプリのテストは省略できます。省略した場合は、その旨を **Testing** 欄に記載してください。

## 新しい Issue を整理する

1. 重複がないか確認します。同じ内容の Issue があれば、新しい Issue に元の Issue へのリンクを貼り、`duplicate` ラベルを付けて閉じます。
2. ラベルを確認します。不具合には `bug`、機能要望には `enhancement`、ドキュメントの修正には `documentation` を使います。
3. 不具合の場合は、架空のデータで再現手順を試し、MiniCap と macOS のバージョン、インストール方法、結果を記録します。機能要望の場合は、どの手順を改善したいのかを確認します。
4. 情報が足りない場合は、具体的に質問して `question` ラベルを付けます。回答が得られたらラベルを外します。
