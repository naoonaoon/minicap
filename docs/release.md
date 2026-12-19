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

If the run fails before it creates a tag, fix the cause and start a new run. **Re-run jobs** cannot publish. If the tag or a draft already exists, inspect the run and the release before proceeding. Never replace a tag, release, or asset. Use a new version for a replacement build.

## Update the Homebrew tap

Use an empty `build/tap-update` directory. Replace `vX.Y.Z` with the published tag.

```sh
gh release download vX.Y.Z --dir build/tap-update
(cd build/tap-update && shasum -a 256 -c checksums.txt)
```

After all checks pass, review `minicap.rb` and copy it into `Formula/` in a checkout of `naoonaoon/homebrew-tap`. Commit and push the formula there. Test a fresh install with `brew install naoonaoon/tap/minicap`, then run `brew test naoonaoon/tap/minicap`.
