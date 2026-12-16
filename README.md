# adbwinapi

This repository is to provide the shared libraries required for the [android-tools](https://packages.msys2.org/base/mingw-w64-android-tools) package in MINGW-packages.

## Development

### Checking for upstream updates

Run command below to check the latest [nmeum/android-tools](https://github.com/nmeum/android-tools) release. It will update the pinned version and Android ref in `build.cmd`.

```sh
bash update-upstream.sh
```

Use `bash update-upstream.sh --check` to check without editing.

To have GitHub open or update a pull request, run **Update upstream** from the Actions tab while targeting `main`. Pull-request checks may need to be started manually because workflows triggered with `GITHUB_TOKEN` do not normally trigger other workflows.

### Releasing a new version

Push a version tag when a maintainer decides an update is needed.
The GitHub Actions workflow builds all supported architectures and creates a draft GitHub Release containing `adbwinapi.zip`, `adbwinapi_sources.zip`, `BUILDINFO.txt`, and `SHA256SUMS`.
The build info records the upstream source revision, repository commit, and workflow run.

For example:

```sh
git tag -a 37.0.1 -m "37.0.1"
git push origin 37.0.1
```

After the tagged build succeeds, a maintainer should review the draft release and publish it when it is ready.
Ordinary pushes and pull requests continue to run the build workflow without creating a release.

## License

This repository is licensed with the same [Apache-2.0 license](LICENSE) used in AOSP [platform/development](https://android.googlesource.com/platform/development.git) repository.
