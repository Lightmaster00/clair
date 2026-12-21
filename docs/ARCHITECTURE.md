# How Clair is built

Clair is one Swift package (`Package.swift`): an executable target in `Sources/Clair`
and its tests in `Tests/ClairTests`. `build.sh` turns the executable into a signed
`Clair.app` with `Resources/Info.plist`.

## Source files

| File | Lines | Role |
|------|------:|------|
| `App.swift` | 78 | Entry point. |
| `Apps.swift` | 224 | Installed apps, the uninstaller and `Leftovers`: the files an app keeps in `~/Library`, matched by bundle ID and name. |
| `Junk.swift` | 178 | Kinds of junk (app caches, logs, developer caches, Mail attachments, iOS backups…), where they live and how to measure them. |
| `Localization+Updates.swift` | 22 | Strings of the update prompts. |
| `Localization.swift` | 154 | Interface strings in English, French, Spanish, German and Japanese, picked from the system language. |
| `Models.swift` | 161 | State of each screen; every removal goes through `recycle` (to the Trash) unless caches may be deleted directly. |
| `Optimize.swift` | 216 | Launch agents and daemons (turn yours off and on), top CPU and memory, maintenance tasks. |
| `Prefs.swift` | 21 | Settings. |
| `Updater.swift` | 313 | In-app updates: reads the latest GitHub release, downloads the `.zip`, checks that the new app satisfies the running app's code-signing requirement, then swaps it in and relaunches. |
| `Util.swift` | 131 | Sizes, Finder helpers and non-activating panels. |
| `Views.swift` | 650 | All screens (Smart Scan, Cleanup, Large & Old Files, Space Lens, Uninstaller, Leftovers, Updates, Optimization, Maintenance) and the menu bar view. |

## Tests

`swift test` runs `ClairTests.swift`. They cover the logic that runs without the
interface; screens are checked by hand.

## Continuous integration

- `.github/workflows/ci.yml`: on every push and pull request, builds the app and runs the tests on a Mac.
- `.github/workflows/release.yml`: on a push to `main` whose `CFBundleShortVersionString` has no
  release yet, tests, builds, signs and publishes `Clair.dmg` (downloads) and `Clair.zip`
  (in-app updates). Without the signing secrets it stops with a notice.

## Updates

`Updater.swift` reads the latest release of this repository, downloads the `.zip`, checks with
`codesign` that the new app satisfies the running app's designated requirement (same certificate),
then replaces the app and relaunches it.
