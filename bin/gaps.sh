#!/bin/bash
# Check for missing samples in raw/.
# cron runs collect.sh every 30 minutes, at :00 and :30 UTC (see SOURCE.md),
# so from the first automatic sample until now there should be a file for every
# half hour. Print the date and time of every missing file.

# The first automatic sample: the earliest .json.gz file saved at :00 or :30
FIRST=$(ls raw/*/*.json.gz 2>/dev/null | grep -E '/[0-9]{2}(00|30)\.json\.gz$' | sort | awk 'NR == 1')
if [ -z "$FIRST" ]; then
    echo "No automatic samples found in raw/"
    exit 0
fi

DAY=$(basename "$(dirname "$FIRST")")
HHMM=$(basename "$FIRST" | cut -c1-4)
START=$(date -u -d "$DAY ${HHMM:0:2}:${HHMM:2:2}" +%s)

# The last run that should already be saved: the last :00 or :30, at least 5 minutes ago
END=$(( ($(date -u +%s) - 300) / 1800 * 1800 ))

MISSING=0
T=$START
while [ "$T" -le "$END" ]; do
    DAY=$(date -u -d "@$T" +%Y-%m-%d)
    HHMM=$(date -u -d "@$T" +%H%M)
    if [ ! -e "raw/$DAY/$HHMM.json.gz" ] && [ ! -e "raw/$DAY/$HHMM.json" ]; then
        echo "Missing: $DAY ${HHMM:0:2}:${HHMM:2:2} UTC (raw/$DAY/$HHMM.json.gz)"
        MISSING=$((MISSING + 1))
    fi
    T=$((T + 1800))
done

echo "Checked from $(date -u -d "@$START" '+%Y-%m-%d %H:%M') to $(date -u -d "@$END" '+%Y-%m-%d %H:%M') UTC: $MISSING missing"
