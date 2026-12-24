# Work Distribution – Noa Amar & Roni Natanson

## Homework 1 – Project setup and source proposals
- **Noa** created the public GitHub repository, connected it to the project folder, and wrote
  `README.md`.
- **Noa and Roni** chose the project topic together. **We** wrote the two source proposals in
  `SOURCE.md` together, and **Noa** uploaded them from her GitHub account.

## Homework 3 – Manual samples and schema
- **Noa** collected the 4 manual samples (16–19 November 2026, at different hours: morning, noon
  and evening) with `curl` and `jq`, and uploaded `raw/` from her GitHub account.
- **Roni** analysed the fields of the samples (which fields are constant and which change,
  units, missing fields), wrote the data schema in `SOURCE.md` based on this analysis, and
  uploaded it from her GitHub account.
- **Noa** reviewed `SOURCE.md` before it was uploaded.
- Each of us went over the other's part: Noa learned the schema and the reasons for each column,
  and Roni learned how the samples are collected.

## Homework 4 – Automatic collection script
- **Noa** wrote `bin/collect.sh`, ran it to check that it saves a correct sample
  (`raw/YYYY-mm-dd/HHMM.json.gz`), and uploaded it from her GitHub account.
- **Roni** downloaded the script, ran it on her own machine to check that it works there too,
  and wrote this file (`PAIR.md`) and uploaded it from her GitHub account.

## Homework 5 – Automatic collection on the course server
- **Roni** copied the project to her home folder on the course server with `rsync`, connected with `ssh`, set up the `cron` line that runs `bin/collect.sh` every 30 minutes, and checked that new samples are saved.
- **Noa** tested the login to the course server with her own user, wrote the "What broke and how we handled it" section in `README.md`, and added this section to `PAIR.md`.

## Homework 6 - Robust collect.sh
- Noa updated bin/collect.sh: curl now uses --retry, --retry-delay, --max-time and a --user-agent with our project details. The script checks for HTTP 200 and valid JSON in a temp folder, and only then moves the file into raw/.
- Roni pulled the new version on the course server, tested it, and checked collect.log to confirm cron still saves a sample every 30 minutes.
- We reviewed the changes together.

## Homework 7 - normalise.sh and gaps.sh
- Noa wrote bin/normalise.sh: it merges all samples in raw/ (.json and .json.gz) into data/dataset.csv using jq and sort, with the header line and the columns from SOURCE.md. Running it twice gives the same file (checked with md5sum).
- Roni wrote bin/gaps.sh: it checks that there is a sample for every 30 minutes since the first automatic sample, and prints the missing ones.
- Roni ran both scripts on the course server: dataset.csv has 178,159 rows (35 MB), and gaps.sh found 6 missing samples out of about 720.

## Homework 8 - analyse.sh
- Noa wrote bin/analyse.sh: it reads data/dataset.csv with jq and saves our findings in data/findings.json (jams by hour and by day, the most congested streets, alerts by type, and jams with an alert on the same street).
- Roni's home folder on the course server became read-only on 2026-12-20. Roni found the cause with df and mount, we reported it to the course staff, and Noa moved collection to her account until it was fixed. Roni then copied the samples back and ran gaps.sh, normalise.sh and analyse.sh on the server.
- Main findings (838 samples, 2026-11-16 to 2026-12-24): the busiest hour is 16:00 Israel time (177 jams on average) and the longest delays are at 17:00 (247 seconds). La Guardia and Arlozorov have a jam in more than half of the samples. When there is an accident or a hazard on the same street, the average delay is about twice as long (about 400 seconds instead of 189). Most jams (93%) happen with no alert on the street.
- Open question: there are fewer jams at 07:00 (30) than at 06:00 (69). We will check if this comes from missing samples at that hour.
- We reviewed the findings together.

# AI assistance
We used Claude to help prepare the collection commands and `collect.sh`, to analyse the fields of
our samples, and to structure and check `SOURCE.md`. We ran all commands ourselves and checked the
outputs. Each commit message also notes when we used Claude.

