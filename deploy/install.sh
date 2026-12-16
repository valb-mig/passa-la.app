#!/usr/bin/env bash
set -euo pipefail

dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

for c in curl unzip gh systemctl; do
  command -v "$c" >/dev/null || { echo "$c is required" >&2; exit 1; }
done
gh auth status >/dev/null

install -Dm755 "$dir/feed.sh" "$HOME/.local/share/passa-la/feed.sh"
install -Dm644 -t "$units" "$dir/passa-la-feed.service" "$dir/passa-la-feed.timer"
systemctl --user daemon-reload
systemctl --user enable --now passa-la-feed.timer
systemctl --user list-timers passa-la-feed --no-pager
