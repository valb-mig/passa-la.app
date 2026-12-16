#!/usr/bin/env bash
set -euo pipefail

repo=valb-mig/passa-la.app
feed="${FEED:-https://www.granderecife.pe.gov.br/gtfs/gtfs.zip}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/passa-la"
zip="$state/gtfs.zip"

mkdir -p "$state"
rm -f "$zip"
curl -fsSL --retry 3 --max-time 600 --etag-compare "$state/etag" --etag-save "$state/etag.new" -o "$zip" "$feed"

if [ ! -s "$zip" ]; then
  echo "feed sem mudança"
  exit 0
fi

unzip -tqq "$zip"
version="$(unzip -p "$zip" feed_info.txt | grep -oE 'v[0-9]{4}\.[0-9]{2}\.[0-9]{2}' | head -1)"
gh release upload data "$zip" --clobber --repo "$repo"
gh workflow run data.yml --repo "$repo"
mv "$state/etag.new" "$state/etag"
rm -f "$zip"
echo "feed $version publicado"
