# Build and test

Use an Apple silicon Mac with a recent Xcode Command Line Tools installation (Swift, macOS SDK, signing and packaging tools). The integration fixture invokes /usr/bin/python3. The optional portable test requires Python 3.11+. Run from a fresh repository checkout.

## Stage the runtime

Run `/bin/zsh prepare-runtime.sh` to download the pinned [OpenAI arm64 release](https://github.com/openai/codex/releases/tag/rust-v0.178.0). For an offline build pass the path to the downloaded codex-package-aarch64-apple-darwin.tar.gz as its sole argument. The script checks the archive and executable hashes, checks the upstream signature and stages only bin/codex. The binary is excluded from Git.

## Compile, test and package

```sh
./build.sh
/bin/zsh Tests/integration.sh
/bin/zsh package.sh
```

build.sh runs the core tests and assembles an ad hoc signed app. The integration test uses a synthetic account. package.sh uses the default dist output, checks the extracted payload and asks macOS Installer to parse both installation domains. It builds a local unsigned PKG without installing it. A rebuild may have a different checksum. The published checksum applies only to the released PKG.

Optional runtime smoke test before interactive login

```sh
python3 Tests/portable.py "dist/PersonalAI Credit Monitor.app"
```

This starts the real bundled server with a temporary profile, initiates and cancels login without opening a browser, then verifies that no account is present. It can require network access. Never capture the raw response. For an interactive test use a separate macOS test user and confirm sign-in, refresh, quit and relaunch.

Build artifacts and extracted payloads may show up in macOS app search. Keep build and dist out of version control. Review the pinned helper, its license, protocol compatibility and both hashes in the scripts and Swift runtime before any dependency upgrade.
