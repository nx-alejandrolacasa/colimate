<div align="center">

<img src="assets/AppIcon.png" width="160" alt="Colimate icon">

# Colimate

**A menu-bar app for [Colima](https://github.com/abiosoft/colima).**
See whether Docker is up, start and stop it, and reach your containers
without opening a terminal.

![Platform](https://img.shields.io/badge/platform-macOS%2026%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)
![License](https://img.shields.io/badge/license-Apache%202.0-blue)

</div>

---

Docker Desktop needs a paid licence for commercial use. Colima doesn't, but it
only has a command line. Colimate puts a llama in the menu bar that tells you
what Colima is doing and gives you the commands you'd otherwise type.

## What it does

- The llama carries a status dot: green when Colima is running, yellow while
  it starts or stops, red when it is stopped or broken.
- The menu shows the state of the `default` profile with its CPUs, memory and
  disk.
- Start, Stop and Restart show Colima's own progress messages as they arrive.
  If a command fails, an alert shows what Colima printed.
- Running containers are listed with their published ports. Open
  `localhost:PORT` in the browser, or restart or stop a container.
- Edit Configuration opens `colima.yaml` in your plain-text editor.
- Launch at Login is one click.
- Quit stops Colima first, so no VM keeps running in the background.

Colimate only runs the `colima` and `docker` CLIs. It never talks to the Docker
socket and has no dependencies beyond the system frameworks.

## Install

With [Homebrew](https://brew.sh):

```sh
brew install nx-alejandrolacasa/tap/colimate
```

The cask installs `colima` and `docker` too if you don't have them.

Or download the DMG from the
[Releases page](https://github.com/nx-alejandrolacasa/colimate/releases/latest)
and drag Colimate to Applications. Apple hasn't notarized the build, so
Gatekeeper blocks the first launch. The Homebrew cask handles that for you.
After a manual install, run this once:

```sh
xattr -cr /Applications/Colimate.app
```

### Requirements

- macOS 26 on Apple Silicon
- `colima` and `docker` from Homebrew, in `/opt/homebrew/bin`

## Build from source

You need the Swift 6 toolchain, from Xcode or the Command Line Tools
(`xcode-select --install`). There is no Xcode project.

```sh
./build.sh            # dev app: build/Colimate Dev.app
./build.sh run        # build the dev app and launch it
./build.sh install    # release app, installed into /Applications
swift test --disable-sandbox
```

The dev app has its own bundle id and a warning triangle on its menu-bar icon,
so it runs next to the installed release.

The app icon is pixel art drawn by `tools/IconGenerator.swift`. To change it,
edit the character grid and run `swift tools/IconGenerator.swift`.

[`CLAUDE.md`](CLAUDE.md) has the file-by-file layout and the list of features
left out on purpose.

## Releasing

Push a version tag:

```sh
git tag v0.2.0 && git push origin v0.2.0
```

GitHub Actions builds the app, packages a DMG, publishes a GitHub Release and
updates the cask in
[homebrew-tap](https://github.com/nx-alejandrolacasa/homebrew-tap). The tap
update needs a `TAP_GITHUB_TOKEN` repository secret with write access to the
tap.

## License

[Apache License 2.0](LICENSE). © 2026 Alejandro G. Lacasa.
