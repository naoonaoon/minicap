# Publish MiniCap

## Protect publication before the first run

1. Keep @naoonaoon as the only account with write or admin access. Review installed apps and other workflows for write access too. A writer can [create a release directly](https://docs.github.com/en/rest/releases/releases#create-a-release) or change a workflow on another branch. The workflow checks alone cannot prevent this.
2. Keep the owner-only rulesets active. Restrict updates and deletions on all branches, including `main`. Restrict tag creation, updates, and deletions to @naoonaoon. Keep the owner as the sole bypass for both rulesets.
3. Under **Settings** > **Environments**, create `release`. Under **Deployment branches and tags**, select **Selected branches and tags**. Add only the branch `main`. Set @naoonaoon as the sole required reviewer. Allow self-review so the owner can approve the run. Disable administrator bypass for this environment.
4. As @naoonaoon, create a fine-grained personal access token for `naoonaoon/minicap` with **Contents** set to **Read and write**. Save it as the environment secret `RELEASE_TOKEN`. Keep it out of repository secrets. The default workflow token cannot bypass the tag rules.

## Run Release

1. Merge the version change after CI passes. Check `CFBundleShortVersionString` in `app/Info.plist` on `main`. For custom notes, include `.github/releases/vX.Y.Z.md` in the merge. Otherwise GitHub generates the notes.
2. As @naoonaoon, open **Actions** > **Release** > **Run workflow**. Select `main`, enter the exact version without the `v` prefix, and click **Run workflow**.
3. Open the run. Check the commit and workflow before you approve the `release` deployment under **Review deployments**. Approve only a new Release run you started on `main`.
4. Check the version and commit SHA in the run summary. Follow **Published release** to verify the assets. Versions below 1.0.0 are pre-releases.

Release runs `make release` and `make smoke` on the selected commit. It checks that `main` still points to that commit before it creates the tag. Runs for the same version share a concurrency group. Tag pushes do not start a release.

## Recover from a failed release

Wait for the run to finish. Record the version and commit SHA from its summary. As @naoonaoon, check the remote tag and any draft or published release from the repository root. Replace `vX.Y.Z` in both commands.

```sh
git ls-remote origin refs/tags/vX.Y.Z
gh api --paginate repos/naoonaoon/minicap/releases --jq '.[] | select(.tag_name == "vX.Y.Z") | {draft,assets: [.assets[].name]}'
```

If either command fails, a public release has no tag, or the tag SHA differs from the summary, stop and investigate. **Re-run jobs** cannot publish. Never delete, move, or replace a tag, release, or asset to retry.

- **Both commands return no output.** Fix the failure in the run log and start a new **Run workflow** for the same version if it still matches `main`.
- **The tag exists without a release, or the release is a draft.** Leave the tag and any partial uploads in place. Keep the draft unpublished. Follow the patch release steps below.
- **The release is public.** Check for `MiniCap-vX.Y.Z-macos-arm64.zip`, `MiniCap-vX.Y.Z-source.tar.gz`, `minicap.rb`, and `checksums.txt`. If all four exist, [download and verify them](#update-the-homebrew-tap). If verification passes, continue with the tap update. If an asset is missing or a checksum fails, skip the tap update and publish a patch release.

For a patch release, fix the cause of the failure and choose the next unused patch version. Update `app/Info.plist`, the README links, and any versioned release notes. Merge the changes after CI passes, then [run Release](#run-release) with the new version.

## Update the Homebrew tap

Use an empty `build/tap-update` directory. Replace `vX.Y.Z` with the published tag.

```sh
gh release download vX.Y.Z --dir build/tap-update
(cd build/tap-update && shasum -a 256 -c checksums.txt)
```

After all checks pass, review `minicap.rb` and copy it into `Formula/` in a checkout of `naoonaoon/homebrew-tap`. Commit and push the formula there. Test a fresh install with `brew install naoonaoon/tap/minicap`, then run `brew test naoonaoon/tap/minicap`.
