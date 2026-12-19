# Verify a change

Use an Apple Silicon Mac with Xcode Command Line Tools. Run commands from the repository root. Keep clipboard data out of test output, PRs and screenshots.

| Failure | Reproduce locally |
| --- | --- |
| File length | Run `make check-lines`. Line 81 fails even when blank or a comment. Split by responsibility. Only `.git` and the root `build/` are excluded. |
| Static analysis | Run `make lint`. Fix the first compiler diagnostic in the file it names. |
| PR evidence script | Run `bash packaging/check-coverage-test.sh` for the offline regression tests. |
| Package tests | Run `make test`. This also vets each test package. |
| Release | Commit the inputs and run `make release`. For version edits, run the temporary-copy step from `.github/workflows/ci.yml`. |
| AppKit | Run `make smoke` in a desktop session. The app uses temporary storage and a private pasteboard. |

The pinned compiler checks casts, shadowing, unused variables, using statements, redundant semicolons, nil dereferences and uninitialized reads. Full `-vet` also checks imports in smoke and package tests. Release excludes the bodies of `when SMOKE` blocks, so full vet there reports imports used only by those blocks. We run the other checks separately for release. The compiler's tab style conflicts with this project's four spaces. The line check covers a constraint that vet misses.

## Reproduce the PR check

Fetch the PR head and base. Run these commands with the PR number in place of 123. An exception also needs an authenticated GitHub CLI.

```sh
export GITHUB_REPOSITORY=naoonaoon/minicap
mkdir -p build
export GITHUB_EVENT_PATH=build/event.json
gh api "repos/$GITHUB_REPOSITORY/pulls/123" --jq '{pull_request: .}' > "$GITHUB_EVENT_PATH"
git fetch origin main
git fetch origin refs/pull/123/head
ruby packaging/check-coverage.rb origin/main FETCH_HEAD
```

For app or model code, fill in the template outside the HTML comment. Name a changed test file and describe the expected effect. For example, use `Test: model/save_retry_test.odin - the previous snapshot survives a failed write`. Include `Change: fix`, `Before:` and `After:` for bug fixes. Use `Change: feature` or `Change: refactor` for other changes.

The script looks for added assertions. Reviewers must check that the test runs, exercises the new behavior and fails if it breaks. A changed assertion alone cannot prove this. For existing coverage or a change without behavior impact, document the exception and request approval from another maintainer on the current head. Rerun the failed job after approval. If no independent reviewer is available, add a test.

## Merge rules

The repository ruleset **Require MiniCap verification** requires a PR, an up-to-date branch, resolved conversations and the GitHub Actions check `verification` on main. It has no bypass actors. The separate owner-only rules still restrict who can update branches and publish tags. The release workflow uses a PR too.

The final job runs even when a dependency fails or skips. It requires successful coverage, release and smoke steps on PRs. If a run is missing or cancelled, check Actions and rerun the full workflow or push a correction. Inspect changes to the workflow and checks before merging. Someone who can change the workflow can also change what its check name represents.
