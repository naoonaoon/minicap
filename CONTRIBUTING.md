# Contribute to MiniCap

[日本語](CONTRIBUTING.ja.md)

Use fictional clipboard items such as `alpha` and `mina@example.com` in reports, examples, tests, and screenshots. Never upload your clipboard history. Redact private details in screenshots before you attach them.

## Report a bug or propose a change

1. [Search open and closed issues](https://github.com/naoonaoon/minicap/issues?q=is%3Aissue) for the action and symptom. For example, try `paste queue` and `loses focus`.
2. If an issue matches, add any new steps or workflow details there. If a fix has shipped, include the version where you still see the problem.
3. If you find no match, [open a bug report or feature request](https://github.com/naoonaoon/minicap/issues/new/choose).

For a bug, include your MiniCap version, macOS version, and installation method. List the apps and shortcuts needed to reproduce the bug. Describe what you expected, what happened, and how often it happens.

For a feature request, walk through your current workflow. Explain where you get stuck and what you want MiniCap to do.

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

- After a code change, run `make test` from the repository root to check the core model.
- If you change the app or macOS bindings, also run `make smoke` in a macOS desktop session.

See the [testing guide](AGENTS.md#testing) for how to add a regression test and check desktop behavior manually.

## Submit a pull request

1. [Commit your change](AGENTS.md#commits-and-pull-requests) and push your branch to your fork with `git push -u origin HEAD`.
2. Open a pull request against `naoonaoon/minicap` on `main`. Use the [pull request template](.github/pull_request_template.md) to explain the change, link related issues, and list your test results.
3. For visible changes, attach a screenshot with fictional data. If you changed only documentation, you can skip local app tests and note that in **Testing**.

## Triage a new issue

1. Check for duplicates. If the same issue already exists, link to the original, apply `duplicate`, and close the new issue.
2. Check the label. Use `bug` for unexpected behavior, `enhancement` for a feature request, and `documentation` for a correction to the docs.
3. For a bug, try the steps with fictional data. Record the MiniCap version, macOS version, installation method, and result. For a feature request, identify the step the requester wants to improve.
4. If details are missing, ask a specific question and apply `question`. Remove the label once you have the answer.
