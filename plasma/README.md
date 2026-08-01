# KDE Plasma desktop snapshot

This directory preserves the portable parts of the Plasma desktop:

- panel position, size, launchers, widgets and system tray layout;
- Plasma appearance and shell settings;
- locale and splash-screen preferences;
- virtual desktops, KWin behavior and window rules;
- global shortcuts, including Krohnkite shortcuts;
- Krohnkite settings; and
- power-management preferences.

Krohnkite itself is installed from the upstream `0.9.9.2` release. The restore
script verifies the downloaded package with a pinned SHA-256 checksum before
installing it.

The snapshot intentionally excludes monitor EDIDs and output geometry,
activity identifiers, session state, caches, credentials and wallpaper files.
Absolute wallpaper paths are removed during export. Native KWin tiling records
are also omitted because they are tied to display and desktop UUIDs; Krohnkite
settings are preserved separately.

The current configuration uses the locally installed
[Nordic](https://github.com/EliverLara/Nordic) window decoration and
[Nordic KDE](https://github.com/EliverLara/Nordic-kde) Plasma theme. Those
third-party theme assets are not vendored here. The CachyOS Nord splash screen
comes from the `cachyos-nord-kde-theme-git` package.

## Update the snapshot

Run this from the repository:

```bash
./plasma/export.sh
```

Review `git diff` before committing. The exporter refuses to finish if the
snapshot contains an absolute home path or a common credential marker.

## Restore on another installation

Install KDE Plasma first, clone this repository, then log out of Plasma. From a
TTY or another desktop session, run:

```bash
./plasma/restore.sh --apply
```

The restore script:

1. validates the snapshot;
2. downloads and checksum-verifies the pinned Krohnkite package if necessary;
3. backs up every destination file under
   `${XDG_STATE_HOME:-$HOME/.local/state}/configs-plasma-backups/`; and
4. installs the saved configuration.

Log back into Plasma after it completes. Applications referenced by the panel,
such as Zed, btop, virt-manager, Ente Auth and Proton Pass, must be installed
separately for their launchers to work.

Run `./plasma/restore.sh --check` at any time to validate the snapshot without
changing the system.
