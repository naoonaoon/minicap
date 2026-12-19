<h1 align="center">MiniCap に貢献するには</h1>

<p align="center">
  <a href="README.ja.md">MiniCap</a> ·
  <a href="#不具合報告と機能要望">報告・提案</a> ·
  <a href="#ビルドして変更をテストする">ビルドとテスト</a> ·
  <a href="#プルリクエストを送る">PR の提出</a> ·
  <a href="CONTRIBUTING.md">English</a>
</p>

> [!IMPORTANT]
> 報告や使用例、テストには `alpha` や `mina@example.com` などの架空のデータを使ってください。実際のクリップボード履歴は共有せず、スクリーンショットに写った個人情報や機密情報は塗りつぶしてください。

## 不具合報告と機能要望

まず、操作や症状をキーワードに[終了済みの Issue も含めて検索](https://github.com/naoonaoon/minicap/issues?q=is%3Aissue)します。たとえば、貼り付け中にフォーカスが外れる場合は `paste queue` や `loses focus` を試してください。同じ Issue があれば、再現手順や新たにわかったことをコメントします。修正後も問題が起きる場合は、再現したバージョンを添えてください。

該当する Issue がなければ、次のフォームから投稿できます。

| フォーム | 記入する内容 |
| --- | --- |
| [不具合報告](https://github.com/naoonaoon/minicap/issues/new?template=bug_report.yml) | MiniCap と macOS のバージョン、インストール方法、使ったアプリやキー操作を含む再現手順、期待した動作、実際の動作、発生頻度 |
| [機能要望](https://github.com/naoonaoon/minicap/issues/new?template=feature_request.yml) | 普段の作業の流れ、困っている手順、MiniCap でできるようにしたいこと |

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

変更した箇所に合わせて確認します。コマンドはリポジトリのルートで実行してください。

| 変更箇所 | 確認方法 |
| --- | --- |
| ドキュメントのみ | Markdown の表示とリンクを確認します。ローカルでのアプリのテストは省略できます。 |
| モデル | `make test` を実行します。 |
| アプリ本体・macOS バインディング | `make test` を実行し、Mac のデスクトップにログインした状態で `make smoke` を実行します。 |

[テストガイド](AGENTS.md#testing)には、回帰テストの追加方法と[デスクトップでの手動確認手順](AGENTS.md#manual-desktop-checks)があります。

## プルリクエストを送る

1. [変更をコミット](AGENTS.md#commits-and-pull-requests)し、`git push -u origin HEAD` で自分のフォークにプッシュします。
2. `naoonaoon/minicap` の `main` 宛てにプルリクエストを作成します。[テンプレート](.github/pull_request_template.md)に沿って、変更の理由と内容、関連する Issue へのリンクを記載します。
3. **Testing** 欄に確認した内容と結果を書きます。省略したテストがあれば理由を添えます。画面を変更した場合は、架空のデータを使ったスクリーンショットかデモを添付してください。

<details>
<summary>メンテナー向け · 新しい Issue を整理する</summary>

1. 重複がないか確認します。同じ内容の Issue があれば、新しい Issue に元の Issue へのリンクを貼り、`duplicate` ラベルを付けて閉じます。
2. ラベルを確認します。不具合には `bug`、機能要望には `enhancement`、ドキュメントの修正には `documentation` を使います。
3. 不具合の場合は、架空のデータで再現手順を試し、MiniCap と macOS のバージョン、インストール方法、結果を記録します。機能要望の場合は、どの手順を改善したいのかを確認します。
4. 情報が足りない場合は、具体的に質問して `question` ラベルを付けます。回答が得られたらラベルを外します。

</details>
