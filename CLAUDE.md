# CLAUDE.md

Colimate — a native macOS **menu-bar app for Colima**, written in Swift/SwiftUI.
Shows whether the `default` Colima profile is running (plus CPUs, memory, disk),
starts / stops / restarts it with live progress, lists running containers
(open published ports, restart, stop) and opens `colima.yaml` for editing.
It replaced Docker Desktop, which can't be used commercially without a licence.

## Build & run

- **No Xcode project** — a Swift Package (Command Line Tools + SwiftPM), same
  layout and dev/release split as prtscn and insert.
- `./build.sh` — build the **dev** app, `build/Colimate Dev.app`
  (`…colimate.dev`, llama menu-bar icon with a warning triangle).
- `./build.sh run` — build the dev app + (re)launch it.
- `./build.sh install` — build the **release** app (`Colimate.app`,
  `com.alejandrolacasa.colimate`) and install/relaunch it in `/Applications`.
- `swift test --disable-sandbox` — parsing tests (Swift Testing).
- Local builds are ad-hoc signed. Releases are signed in CI with the
  self-signed "Colimate Release" certificate (secrets `COLIMATE_CERT_P12` and
  `COLIMATE_CERT_PASSWORD`), so upgrades keep the same signer.

## How it talks to Colima

Everything goes through the CLIs in `/opt/homebrew/bin` (`Shell.swift`), never
the Docker socket directly:

- `colima list --json` every 5 s for state and resources (`Running` / `Stopped`
  / anything else = broken).
- `docker ps --format '{{json .}}'` while running, for the containers section.
- `colima start|stop|restart` with output streamed; the `msg="…"` of each logrus
  line becomes the progress text and, on failure, the alert's details.

## Layout

```
Package.swift                 SwiftPM manifest (executable target, macOS 26)
Resources/Info.plist          bundle metadata; LSUIElement = menu-bar app
Resources/MenuBarIcon.svg     llama menu-bar glyph (tinted + badged in code)
Resources/AppIcon.icon/       generated Icon Composer document (macOS 26)
Resources/AppIcon.icns        generated flat app icon (fallback without actool)
tools/IconGenerator.swift     draws both app icons (pixel-art llama)
build.sh                      build + bundle + sign
dmg.sh                        packages build/Colimate.app into a DMG
.github/workflows/release.yml tag push → DMG release + Homebrew tap bump
assets/AppIcon.png            generated README image
Sources/Colimate/
  ColimateApp.swift           @main App: MenuBarExtra + llama icon with state dot
  MenuContent.swift           the menu-bar dropdown
  Colima.swift                @Observable state, polling, actions, log parsing
  Profile.swift               `colima list` / `docker ps` JSON-lines models
  Shell.swift                 runs a Homebrew CLI, streams its output lines
  LoginItem.swift             launch at login (SMAppService)
  Alert.swift                 failure alert
  BuildVariant.swift          dev vs release, from the bundle id
Tests/ColimateTests/          Swift Testing suite
```

## App icon

Pixel art, drawn by `tools/IconGenerator.swift` from one character grid. After
changing it, run `swift tools/IconGenerator.swift` (rewrites both committed
icons and `assets/AppIcon.png`, the README image), then `./build.sh`.

## Releasing

Push a tag `vX.Y.Z`. `.github/workflows/release.yml` builds the release app,
packages it with `dmg.sh`, publishes a GitHub Release and bumps
`Casks/colimate.rb` in `nx-alejandrolacasa/homebrew-tap` (needs the
`TAP_GITHUB_TOKEN` secret; without it, bump the cask by hand).

## Not built (on purpose)

Ideas seen in colima-ui (Flutter) and colima-gui (Tauri), left out to keep this
a menu-bar utility: image/volume management, logs and stats views, a CPU/memory
form (Edit Configuration covers it), `colima delete`/`prune`, multiple profiles,
and update checking. Add one when it's actually missed.
