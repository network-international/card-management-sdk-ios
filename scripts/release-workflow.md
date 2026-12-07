# Release workflow

The GitHub release workflow uses the release tag name as the XCFramework version.
It builds with Xcode 27.

To publish a new version:

1. Validate the SDK and sample, build the release XCFramework, and merge the
   reviewed release branch into `main`. Verify the Git author and committer
   identity and the GitHub account before creating the release.
2. On the validated merge commit, create and push only the release tag:

```bash
git tag -a 9.9.9 -m "Release 9.9.9"
git push origin 9.9.9
```

3. Build the XCFramework from that commit and create a draft release with the
   resulting archive:

```bash
VERSION=9.9.9 ./scripts/build-xcframework.sh
gh release create 9.9.9 release/NICardManagementSDK-9.9.9.zip \
  --verify-tag --draft --title "9.9.9" --notes "Release NICardManagementSDK 9.9.9"
```

4. Download the draft asset and compare its SHA-256 checksum with the local
   archive. Publish the draft only after they match:

```bash
gh release edit 9.9.9 --draft=false
```

5. Verify the published release and GitHub Actions run. The workflow builds
   the XCFramework again and uploads it only if the release does not already
   contain the expected asset.
