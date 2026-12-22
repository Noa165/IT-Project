#!/bin/bash
# Analyse data/dataset.csv and save the findings in data/findings.json.
# Research questions: which streets are the most congested, at what hours and days,
# and why - do jams happen more when there is an accident, hazard or closure on the same street?
set -euo pipefail

IN="data/dataset.csv"
OUT="data/findings.json"

if [ ! -s "$IN" ]; then
    echo "ERROR: $IN not found. Run ./bin/normalise.sh first" >&2
    exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Step 1: turn each CSV row into a small JSON object with only the columns we need.
# (A field in quotes may contain a comma, so we split with scan and not with split.)
tail -n +2 "$IN" | jq -R -c '
  [scan("(?:^|,)(\"[^\"]*\"|[^,]*)") | .[0] | ltrimstr("\"") | rtrimstr("\"")]
  | {time: .[0], type: .[1], alert: .[3], street: .[6], delay: .[12]}
' > "$TMP/rows.json"

# Step 2: calculate the findings from all rows
jq -s '
  # Israel time = UTC + 2 hours (see SOURCE.md)
  def israel(fmt): fromdate + 7200 | strftime(fmt);
  def round1: . * 10 | round / 10;

  (map(.time) | unique | length) as $samples
  | map(select(.type == "jam" and .delay != "-1")) as $jams
  | map(select(.type == "alert")) as $alerts
  | map(select(.type == "jam" and .delay == "-1")) as $closures

  # Streets that have an accident, hazard or road closure, in each sample
  | ($alerts | map(select(.street != "" and (.alert == "ACCIDENT" or .alert == "HAZARD" or .alert == "ROAD_CLOSED")))
             | map({key: (.time + "|" + .street), value: .alert}) | from_entries) as $alert_on

  | {
      summary: {
        samples: $samples,
        first_sample_utc: (map(.time) | min),
        last_sample_utc: (map(.time) | max),
        avg_jams_per_sample: ($jams | length / $samples | round1),
        avg_alerts_per_sample: ($alerts | length / $samples | round1),
        avg_closures_per_sample: ($closures | length / $samples | round1)
      },

      jams_by_hour_israel: ($jams | group_by(.time | israel("%H")) | map({
        hour: (.[0].time | israel("%H")),
        avg_jams: (length / (map(.time) | unique | length) | round1),
        avg_delay_sec: (map(.delay | tonumber) | add / length | round1)
      })),

      jams_by_weekday_israel: ($jams | group_by(.time | israel("%w")) | map({
        day: (.[0].time | israel("%A")),
        avg_jams: (length / (map(.time) | unique | length) | round1),
        avg_delay_sec: (map(.delay | tonumber) | add / length | round1)
      })),

      top_streets: ($jams | map(select(.street != "")) | group_by(.street) | map({
        street: .[0].street,
        pct_of_samples: ((map(.time) | unique | length) / $samples * 100 | round1),
        avg_delay_sec: (map(.delay | tonumber) | add / length | round1)
      }) | sort_by(-.pct_of_samples) | .[0:10]),

      alerts_by_type: ($alerts | group_by(.alert) | map({
        type: .[0].alert,
        avg_per_sample: (length / $samples | round1)
      })),

      jams_by_alert_on_same_street: ($jams | map(. + {cause: ($alert_on[.time + "|" + .street] // "NONE")})
        | group_by(.cause) | map({
          alert_on_street: .[0].cause,
          pct_of_jams: (length / ($jams | length) * 100 | round1),
          avg_delay_sec: (map(.delay | tonumber) | add / length | round1)
        }))
    }
' "$TMP/rows.json" > "$TMP/findings.json"

mkdir -p data
mv "$TMP/findings.json" "$OUT"
echo "Saved $OUT"
