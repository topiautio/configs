#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source_config=${XDG_CONFIG_HOME:-"$HOME/.config"}
snapshot_dir="$script_dir/snapshot"
manifest="$script_dir/manifest.txt"

mkdir -p -- "$snapshot_dir"

while IFS= read -r relative_path; do
    [[ -n "$relative_path" && "$relative_path" != \#* ]] || continue

    source_file="$source_config/$relative_path"
    destination_file="$snapshot_dir/$relative_path"

    if [[ ! -f "$source_file" ]]; then
        printf 'Missing required Plasma config: %s\n' "$source_file" >&2
        exit 1
    fi

    install -Dm600 -- "$source_file" "$destination_file"
done < "$manifest"

# Activity IDs are local database identifiers. An empty activity association is
# portable and keeps the desktop containment usable on a fresh Plasma profile.
sed -i -E 's/^activityId=.*/activityId=/' \
    "$snapshot_dir/plasma-org.kde.plasma.desktop-appletsrc"

# Do not publish or restore personal wallpaper paths. This leaves the panel and
# widget containment data intact and lets the destination use its own wallpaper.
sed -i -E '/^(Image|PreviewImage)=\//d' \
    "$snapshot_dir/plasma-org.kde.plasma.desktop-appletsrc"

# Plasma 6 native tiling groups contain desktop and output UUIDs. Krohnkite does
# not use these groups; its settings remain in [Script-krohnkite].
kwin_temp=$(mktemp)
awk '
    /^\[Tiling\]/ { skip = 1; next }
    /^\[/ { skip = 0 }
    !skip { print }
' "$snapshot_dir/kwinrc" > "$kwin_temp"
install -m600 -- "$kwin_temp" "$snapshot_dir/kwinrc"
rm -- "$kwin_temp"

if rg -n -i \
    '(/home/[^/[:space:]]+|connectionToken|api[_-]?key|password|passwd|secret|authorization)' \
    "$snapshot_dir"; then
    printf 'Refusing snapshot: review the possible private data above.\n' >&2
    exit 1
fi

printf 'Updated Plasma snapshot in %s\n' "$snapshot_dir"
