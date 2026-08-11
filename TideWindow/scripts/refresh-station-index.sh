#!/bin/bash
# refresh-station-index.sh — regenerate the bundled CO-OPS station snapshot.
#
# PRD §24.2 tracks the bundled station index as a BUILD-TIME ARTIFACT refreshed
# monthly. This is that script. The snapshot is what makes E01-F01 AC2 possible:
# station binding completes with NO network call, because the index is local.
#
# Source: the documented CO-OPS metadata API, no key, no registration.
#   https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json?type=tidepredictions
#
# CO-OPS asks clients to identify themselves and to space out load, so this
# sends an identifying User-Agent and runs at most monthly — never per launch.
#
# Usage:  bash scripts/refresh-station-index.sh
# Output: TideWindow/Resources/StationIndex.json
set -euo pipefail

OUT="TideWindow/Resources/StationIndex.json"
URL="https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json?type=tidepredictions"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

echo "▶ Fetching CO-OPS tide-prediction stations…"
curl -sS --fail --max-time 60 \
  -A "TideWindow/1.0 (build-time station index refresh; contact: support@tidewindow.app)" \
  "$URL" -o "$TMP"

python3 - "$TMP" "$OUT" <<'PY'
import json, sys, datetime

raw_path, out_path = sys.argv[1], sys.argv[2]
stations = json.load(open(raw_path))["stations"]

# CO-OPS `type`: R = Reference (harmonic, supports interval=6 continuous
# predictions), S = Subordinate (high/low extremes only). R-1.2.1 degrades
# capability on subordinate stations, so this field is load-bearing, not
# decorative.
KIND = {"R": "harmonic", "S": "subordinate"}

out = []
skipped = 0
for s in stations:
    sid, name = s.get("id"), s.get("name")
    lat, lng = s.get("lat"), s.get("lng")
    kind = KIND.get(s.get("type"))
    # A station without a usable coordinate cannot be distance-ranked, and a
    # guessed coordinate would silently mis-bind a spot — which corrupts every
    # prediction that follows. Drop it instead.
    if not sid or not name or lat is None or lng is None or kind is None:
        skipped += 1
        continue
    out.append({
        "id": str(sid),
        "name": name,
        "lat": round(float(lat), 5),
        "lng": round(float(lng), 5),
        "kind": kind,
        "state": s.get("state") or "",
        # UTC offset in hours. NOT an IANA identifier — the metadata list does
        # not carry one. See the note in BundledStationIndex.swift: the real
        # identifier is resolved from the per-station metadata endpoint when a
        # spot binds, and this offset is the offline fallback.
        "utcOffsetHours": s.get("timezonecorr"),
    })

out.sort(key=lambda x: x["id"])
payload = {
    "generatedAt": datetime.datetime.utcnow().strftime("%Y-%m-%dT%H:%M:%SZ"),
    "source": "NOAA CO-OPS mdapi stations.json?type=tidepredictions",
    "count": len(out),
    "stations": out,
}
with open(out_path, "w") as f:
    json.dump(payload, f, separators=(",", ":"))
    f.write("\n")
print(f"✅ wrote {out_path}: {len(out)} stations ({skipped} skipped for missing fields)")
PY

echo "▶ Refreshed. Commit the regenerated snapshot."
