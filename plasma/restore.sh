#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
snapshot_dir="$script_dir/snapshot"
manifest="$script_dir/manifest.txt"
destination_config=${XDG_CONFIG_HOME:-"$HOME/.config"}
state_home=${XDG_STATE_HOME:-"$HOME/.local/state"}

krohnkite_version=0.9.9.2
krohnkite_asset=krohnkite-0.9.9.2_1d7fd74.kwinscript
krohnkite_url="https://github.com/anametologin/krohnkite/releases/download/$krohnkite_version/$krohnkite_asset"
krohnkite_sha256=42f7f66531d366c74b5fc860381da3517ccb4cdccd1f80c122fcab6e9a8fcf7e

usage() {
    printf 'Usage: %s --check | --apply\n' "${0##*/}"
}

validate_snapshot() {
    local relative_path

    while IFS= read -r relative_path; do
        [[ -n "$relative_path" && "$relative_path" != \#* ]] || continue
        if [[ ! -f "$snapshot_dir/$relative_path" ]]; then
            printf 'Snapshot file is missing: %s\n' "$snapshot_dir/$relative_path" >&2
            return 1
        fi
    done < "$manifest"

    if rg -n -i \
        '(/home/[^/[:space:]]+|connectionToken|api[_-]?key|password|passwd|secret|authorization)' \
        "$snapshot_dir"; then
        printf 'Snapshot contains possible private data; refusing to restore.\n' >&2
        return 1
    fi
}

install_krohnkite() {
    local installed_version package_file package_dir

    installed_version=
    if [[ -f "$HOME/.local/share/kwin/scripts/krohnkite/metadata.json" ]]; then
        installed_version=$(sed -n -E 's/^[[:space:]]*"Version":[[:space:]]*"([^"]+)".*/\1/p' \
            "$HOME/.local/share/kwin/scripts/krohnkite/metadata.json")
    fi

    if [[ "$installed_version" == "$krohnkite_version" ]]; then
        printf 'Krohnkite %s is already installed.\n' "$krohnkite_version"
        return
    fi

    command -v curl >/dev/null || {
        printf 'curl is required to install Krohnkite.\n' >&2
        return 1
    }
    command -v kpackagetool6 >/dev/null || {
        printf 'kpackagetool6 is required to install Krohnkite.\n' >&2
        return 1
    }

    package_dir=$(mktemp -d)
    package_file="$package_dir/$krohnkite_asset"
    trap 'rm -r -- "$package_dir"' RETURN

    printf 'Downloading Krohnkite %s...\n' "$krohnkite_version"
    curl -fL --proto '=https' --tlsv1.2 -- "$krohnkite_url" -o "$package_file"
    printf '%s  %s\n' "$krohnkite_sha256" "$package_file" | sha256sum --check --status

    if [[ -n "$installed_version" ]]; then
        kpackagetool6 --type KWin/Script --upgrade "$package_file"
    else
        kpackagetool6 --type KWin/Script --install "$package_file"
    fi

    rm -r -- "$package_dir"
    trap - RETURN
}

check_theme_assets() {
    local data_home
    data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}

    if [[ ! -d "$data_home/aurorae/themes/Nordic" ]]; then
        printf 'Warning: install the Nordic window decoration from https://github.com/EliverLara/Nordic\n' >&2
    fi
    if [[ ! -d "$data_home/plasma/desktoptheme/Nordic" ]]; then
        printf 'Warning: install the Nordic Plasma theme from https://github.com/EliverLara/Nordic-kde\n' >&2
    fi
    if [[ ! -d /usr/share/plasma/look-and-feel/CachyOS-Nord ]]; then
        printf 'Warning: the CachyOS Nord splash theme is not installed.\n' >&2
    fi
}

case ${1:-} in
    --check)
        validate_snapshot
        printf 'Plasma snapshot is complete and contains no obvious private data.\n'
        exit 0
        ;;
    --apply)
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac

validate_snapshot

if pgrep -x plasmashell >/dev/null; then
    printf 'Plasma is running. Log out and run this script from a TTY or another desktop.\n' >&2
    exit 1
fi

install_krohnkite
check_theme_assets

backup_root="$state_home/configs-plasma-backups"
mkdir -p -- "$backup_root"
backup_dir=$(mktemp -d "$backup_root/$(date +%Y%m%dT%H%M%S).XXXXXX")

while IFS= read -r relative_path; do
    [[ -n "$relative_path" && "$relative_path" != \#* ]] || continue

    destination_file="$destination_config/$relative_path"
    if [[ -f "$destination_file" ]]; then
        install -Dm600 -- "$destination_file" "$backup_dir/$relative_path"
    fi

    install -Dm600 -- "$snapshot_dir/$relative_path" "$destination_file"
done < "$manifest"

printf 'Restored the Plasma snapshot. Previous files are in %s\n' "$backup_dir"
printf 'Log into Plasma to load the restored panel and Krohnkite layout.\n'
