#!/bin/bash
# Combine all samples in raw/ into one table, data/dataset.csv,
# using the schema in SOURCE.md (one row per jam or alert, per sample).
# Running it again on the same raw/ files gives the same result.
set -euo pipefail

OUT="data/dataset.csv"

# (a) Delete the old dataset, if it exists
rm -f "$OUT"
mkdir -p data

# Rows are collected here first, then sorted into the dataset
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT

# jq filter: turns one sample into CSV rows, in the column order of SOURCE.md
FILTER='
def utc: if . == null or . == "" then null else (tonumber / 1000 | floor | todate) end;
def israel_to_utc: if . == null or . == "" then null else ((tonumber / 1000 | floor) - 7200 | todate) end;
(.jams.features[]? | .attributes as $a | .geometry.paths as $p |
  [$t, "jam", $a.uuid, null, null, $a.city, $a.street, $a.endNode, $a.roadType,
   $a.level, $a.speedKMH, $a.length, $a.delay, null, null, null, null,
   $p[0][0][1], $p[0][0][0], $p[-1][-1][1], $p[-1][-1][0],
   ($a.pubMillis | utc), ($a.updateDate | israel_to_utc)]),
(.alerts.features[]? | .attributes as $a |
  [$t, "alert", $a.uuid, $a.type, $a.subtype, $a.city, $a.street, null, $a.roadType,
   null, null, null, null, $a.reliability, $a.confidence, $a.reportRating, $a.magvar,
   .geometry.y, .geometry.x, null, null,
   ($a.pubMillis | utc), ($a.updateDate | israel_to_utc)])
| @csv'

# (b) Read every sample: raw/YYYY-mm-dd/HHMM.json or raw/YYYY-mm-dd/HHMM.json.gz
for f in raw/*/*.json raw/*/*.json.gz; do
    [ -e "$f" ] || continue
    DAY=$(basename "$(dirname "$f")")
    HHMM=$(basename "$f" | cut -c1-4)
    TIME="${DAY}T${HHMM:0:2}:${HHMM:2:2}:00Z"
    # zcat -f reads both compressed and uncompressed files
    zcat -f "$f" | jq -r --arg t "$TIME" "$FILTER" >> "$TMP"
done

# Write the header line (column names), then all rows sorted by sample time
{
    echo "sample_time_utc,record_type,waze_id,alert_type,alert_subtype,city,street,end_street,road_type,jam_level,speed_kmh,length_m,delay_sec,reliability,confidence,report_rating,direction_deg,lat,lon,end_lat,end_lon,first_reported_utc,updated_utc"
    LC_ALL=C sort "$TMP"
} > "$OUT"

echo "Saved $OUT ($(( $(wc -l < "$OUT") - 1 )) rows)"
