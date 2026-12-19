<h1 align="center">Contribute to MiniCap</h1>

<p align="center">
  <a href="README.md">MiniCap</a> ·
  <a href="#report-a-bug-or-propose-a-change">Issues</a> ·
  <a href="#build-and-test-a-change">Build and test</a> ·
  <a href="#submit-a-pull-request">Pull requests</a> ·
  <a href="CONTRIBUTING.ja.md">日本語</a>
</p>

> [!IMPORTANT]
> Use fictional data such as `alpha` or `mina@example.com` in reports, examples, and tests. Never upload your clipboard history. Redact private details in screenshots before sharing them.

## Report a bug or propose a change

[Search open and closed issues](https://github.com/naoonaoon/minicap/issues?q=is%3Aissue) for the action and symptom, such as `paste queue` and `loses focus`. If you find a match, add new details there. If the problem persists after a fix, include the version where you still see it.

If you find no match, choose a form.

| Form | What to include |
| --- | --- |
| [Bug report](https://github.com/naoonaoon/minicap/issues/new?template=bug_report.yml) | MiniCap and macOS versions, installation method, apps, shortcuts, and steps to reproduce. Include the expected result, actual result, and frequency. |
| [Feature request](https://github.com/naoonaoon/minicap/issues/new?template=feature_request.yml) | Describe your workflow, the step that slows you down, and what you want MiniCap to do. |

## Build and test a change

Use an Apple Silicon Mac with macOS 14 or later. If needed, install Xcode Command Line Tools with `xcode-select --install`. The [first build](AGENTS.md#build-and-run) downloads and verifies Odin.

Fork [MiniCap](https://github.com/naoonaoon/minicap) on GitHub. Replace `YOUR-USERNAME` with your GitHub username and choose a branch name for your change.

```sh
git clone https://github.com/YOUR-USERNAME/minicap.git
cd minicap
git switch -c fix-paste-queue main
make build
```

The build creates `build/MiniCap.app`. Use the [project layout](AGENTS.md#project-structure) to find the code to change. Follow the [coding style](AGENTS.md#coding-style).

Run the checks that match your change from the repository root.

| Change | What to check |
| --- | --- |
| Documentation only | Preview the Markdown and check links. You can skip local app tests. |
| Model | Run `make test`. |
| App or macOS bindings | Run `make test`, then `make smoke` in a macOS desktop session. |

See the [testing guide](AGENTS.md#testing) for regression tests and [manual desktop checks](AGENTS.md#manual-desktop-checks).

## Submit a pull request

1. [Commit your change](AGENTS.md#commits-and-pull-requests) and push it to your fork with `git push -u origin HEAD`.
2. Open a pull request against `main` in `naoonaoon/minicap`. Use the [template](.github/pull_request_template.md) to explain why the change helps and link related issues.
3. Under **Testing**, list the checks you ran and their results. Explain any skipped checks. For visible changes, attach a screenshot or demo with fictional data.

<details>
<summary>For maintainers · Triage a new issue</summary>

1. Check for duplicates. If the same issue already exists, link to the original, apply `duplicate`, and close the new issue.
2. Check the label. Use `bug` for unexpected behavior, `enhancement` for a feature request, and `documentation` for a correction to the docs.
3. For a bug, try the steps with fictional data. Record the MiniCap version, macOS version, installation method, and result. For a feature request, identify the step the requester wants to improve.
4. If details are missing, ask a specific question and apply `question`. Remove the label once you have the answer.

</details>
