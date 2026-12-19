# Publish MiniCap

## Protect publication before the first run

1. Keep @naoonaoon as the only account with write or admin access. Review installed apps and other workflows for write access too. A writer can [create a release directly](https://docs.github.com/en/rest/releases/releases#create-a-release) or change a workflow on another branch. The workflow checks alone cannot prevent this.
2. Keep the owner-only rulesets active. Restrict updates and deletions on all branches, including `main`. Restrict tag creation, updates, and deletions to @naoonaoon. Keep the owner as the sole bypass for both rulesets.
3. Under **Settings** > **Environments**, create `release`. Under **Deployment branches and tags**, select **Selected branches and tags**. Add only the branch `main`. Set @naoonaoon as the sole required reviewer. Allow self-review so the owner can approve the run. Disable administrator bypass for this environment.
4. As @naoonaoon, create a fine-grained personal access token for `naoonaoon/minicap` with **Contents** set to **Read and write**. Save it as the environment secret `RELEASE_TOKEN`. Keep it out of repository secrets. The default workflow token cannot bypass the tag rules.

## Run Release

1. Check that `main` contains the changes you want to ship and that **Build** passed. For custom notes, merge `.github/releases/vX.Y.Z.md` first. Otherwise GitHub generates the notes.
2. As @naoonaoon, open [Actions → Release](https://github.com/naoonaoon/minicap/actions/workflows/release.yml) and click **Run workflow**. Select `main` and enter a new version, such as `0.3.0` or `v0.3.0`. It must be higher than `CFBundleShortVersionString` on `main`. Leave the version and README edits to Actions.
3. Open the new run. Verify the starting commit and workflow, then approve the `release` deployment under **Review deployments**. Approval authorizes both the push to `main` and publication.
4. In the run summary, check the version and release commit. Follow **Published release** to verify the assets. Versions below 1.0.0 are pre-releases.

Actions creates a local commit that updates `app/Info.plist`, `README.md`, and `README.ja.md`. It runs `make release` and `make smoke` on that commit before pushing anything. If `main` advances, start a fresh run after checking the new changes.

The workflow pushes `main` and the tag together, then publishes the assets. A publication failure can leave the version commit and tag on GitHub. Follow the recovery steps below before retrying. Only one release runs at a time. Tag pushes do not start a release.

## Recover from a failed release

Wait for the run to finish. Record the requested version and the release commit SHA from the summary if available. The starting commit is the parent of the release commit. As @naoonaoon, check the remote tag and any draft or published release from the repository root. Replace `vX.Y.Z` in both commands.

```sh
git ls-remote origin refs/tags/vX.Y.Z
gh api --paginate repos/naoonaoon/minicap/releases --jq '.[] | select(.tag_name == "vX.Y.Z") | {draft,assets: [.assets[].name]}'
```

If either command fails, a public release has no tag, or the tag SHA differs from the release commit, stop and investigate. **Re-run jobs** cannot publish. Never delete, move, or replace a tag, release, or asset to retry.

- **Both commands return no output.** Fix the failure in the run log and start a new **Run workflow** for the same version if it is still higher than the version on `main`.
- **The tag exists without a release, or the release is a draft.** Leave the tag and any partial uploads in place. Keep the draft unpublished. Follow the patch release steps below.
- **The release is public.** Check for `MiniCap-vX.Y.Z-macos-arm64.zip`, `MiniCap-vX.Y.Z-source.tar.gz`, `minicap.rb`, and `checksums.txt`. If all four exist, [download and verify them](#update-the-homebrew-tap). If verification passes, continue with the tap update. If an asset is missing or a checksum fails, skip the tap update and publish a patch release.

For a patch release, fix the cause of the failure and choose the next unused patch version. Merge any fixes and optional release notes after CI passes, then [run Release](#run-release) with the new version.

## Update the Homebrew tap

Use an empty `build/tap-update` directory. Replace `vX.Y.Z` with the published tag.

```sh
gh release download vX.Y.Z --dir build/tap-update
(cd build/tap-update && shasum -a 256 -c checksums.txt)
```

After all checks pass, review `minicap.rb` and copy it into `Formula/` in a checkout of `naoonaoon/homebrew-tap`. Commit and push the formula there. Test a fresh install with `brew install naoonaoon/tap/minicap`, then run `brew test naoonaoon/tap/minicap`.
