# NAOME Homebrew tap

Install the NAOME Protocol archive CLI on macOS or Linux.

```sh
brew install naome-core/tap/naome-protocol
nao --version
```

Homebrew builds the command from the published Cargo source package. See the [NAOME Protocol quickstart](https://github.com/naome-core/naome-protocol) for local archives and the Rust library.

## Release updates

The [release sync workflow](https://github.com/naome-core/homebrew-tap/actions/workflows/sync-releases.yml) reads the latest stable and immutable NAOME Protocol release. It verifies the source asset and SHA-256, then tests the candidate on Apple Silicon and Linux before updating the formula. Run the workflow from the Actions tab to retry a sync.

Use `brew update` and `brew upgrade naome-protocol` to install the updated formula.
