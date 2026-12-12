#!/bin/bash
# Collect one sample of Waze jams (layer 892) and alerts (layer 891)
# from the Tel Aviv Municipality GIS service, and save it as
# raw/YYYY-mm-dd/HHMM.json.gz (UTC), as described in SOURCE.md.
set -euo pipefail

DAY=$(date -u +%Y-%m-%d)
TIME=$(date -u +%H%M)
OUT="raw/$DAY/$TIME.json.gz"

JAMS_URL="https://gisn.tel-aviv.gov.il/arcgis/rest/services/IView2/MapServer/892/query?where=1%3D1&outFields=*&returnGeometry=true&outSR=4326&geometryPrecision=5&f=json"
ALERTS_URL="https://gisn.tel-aviv.gov.il/arcgis/rest/services/IView2/MapServer/891/query?where=1%3D1&outFields=*&returnGeometry=true&outSR=4326&geometryPrecision=5&f=json"
USER_AGENT="IT-Project-TLV-Traffic/1.0 (Noa Amar & Roni Natanson; noa.amar03@post.runi.ac.il; +https://github.com/Noa165/IT-Project) curl"

# Never overwrite an existing sample (raw/ is append-only)
if [ -e "$OUT" ]; then
    echo "ERROR: $OUT already exists" >&2
    exit 1
fi

# Work in a temporary folder outside raw/; it is deleted when the script ends
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Download a URL to a file, and stop if the response code is not 200
download() {
    local code
    code=$(curl -s --retry 3 --retry-delay 10 --max-time 60 \
        --user-agent "$USER_AGENT" \
        -o "$2" -w "%{http_code}" "$1") || code="000"
    if [ "$code" != "200" ]; then
        echo "ERROR: HTTP $code from $1" >&2
        exit 1
    fi
}

# Check that a file is not empty and is valid JSON with a features list
check() {
    if [ ! -s "$1" ] || ! jq -e '(.features | type == "array") and (has("error") | not)' "$1" > /dev/null; then
        echo "ERROR: invalid response in $1" >&2
        exit 1
    fi
}

download "$JAMS_URL" "$TMP/jams.json"
download "$ALERTS_URL" "$TMP/alerts.json"
check "$TMP/jams.json"
check "$TMP/alerts.json"

# Combine both layers into one compact JSON and compress it
jq -c -n --slurpfile jams "$TMP/jams.json" --slurpfile alerts "$TMP/alerts.json" \
    '{jams: $jams[0], alerts: $alerts[0]}' > "$TMP/sample.json"
gzip -c "$TMP/sample.json" > "$TMP/sample.json.gz"

# Only after all checks passed, move the file into raw/
mkdir -p "raw/$DAY"
mv "$TMP/sample.json.gz" "$OUT"
echo "Saved $OUT"
