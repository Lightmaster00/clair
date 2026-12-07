# Clair

**Keep your Mac clean, light and up to date.**
Cleanup, large & old files, Space Lens, a real uninstaller, leftovers of deleted apps, app updates,
startup items, heavy processes and maintenance — with a menu bar view of disk, memory and CPU.
For macOS 14+. Native (Swift, SwiftUI), **free and open source** (MIT).

**[Download Clair](https://github.com/Lightmaster00/clair/releases/latest/download/Clair.dmg)** · [All releases](https://github.com/Lightmaster00/clair/releases)

![Icon](Branding/icon-256.png)

## Safe by default

- Everything Clair removes goes to the **Trash**, so you can get it back. Only emptying the Trash is final
  (and asks first). You can let caches and logs be deleted directly in Settings.
- Apple's own caches, hidden files and anything outside known junk folders are never touched.
- Nothing is removed without you: scans only select; you click *Clean*.

## Features

| Screen | What it does |
|--------|--------------|
| Smart Scan | One scan: junk to clean, app updates, leftovers, protection status (with [Bastion](https://github.com/Lightmaster00/bastion)) |
| Cleanup | App caches, logs, Xcode/npm/Gradle/Cargo/Go caches, Mail attachments, saved window states, iOS backups, Trash |
| Large & Old Files | Files over 50 MB–1 GB, or not opened for a year, by kind |
| Space Lens | Folder sizes, drill down, show in Finder or trash |
| Uninstaller | Apps with their size; removes the app and its files in `~/Library` |
| Leftovers | Files of apps you already deleted |
| Updates | Sparkle and App Store apps with a newer version |
| Optimization | Launch agents (turn yours off/on), top CPU and memory |
| Maintenance | Free RAM, flush DNS, reindex Spotlight, thin Time Machine snapshots, rebuild “Open With” |

Some folders (Mail, Safari) need *Full Disk Access*; maintenance tasks ask for the administrator password.

## Development

```bash
./build.sh install   # build, install /Applications/Clair.app and relaunch
./build.sh test      # automated tests
./build.sh setup-signing   # once: lets GitHub sign and publish releases by itself
```

## License

MIT
