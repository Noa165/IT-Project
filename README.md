Noa Amar, Roni Natanson
https://github.com/Noa165/IT-Project
## What broke and how we handled it

- **Time zones:** `pubMillis` is real UTC, but `updateDate` is Israel time written as if it were UTC (about 2 hours ahead). We found it by comparing it with the time we collected each sample, and we will convert it to UTC in `normalise.sh`.
- **Road closures:** every jam with level 5 has speed 0 and `delay = -1`, and many were reported weeks earlier. These are long-term road closures, not regular jams, so we will analyse them separately.
- **First sample too large:** our first manual sample was 407 KB because `jq` saved it "pretty-printed". From the second sample on we used `jq -c`, and `collect.sh` also compresses each file with `gzip`. We did not change the first file, because `raw/` must not be edited.
- **Pushing to GitHub:** `git push` did not accept the regular GitHub password. We solved it by signing in with `gh auth login`.
- **Logging in to the course server:** our first `ssh` and `rsync` attempts failed with `Permission denied`, because we typed the password we received by email. According to the recitation instructions, the first password is the prefix of the Reichman email (the same as the username). After logging in we changed it with `passwd`. A KDE Wallet window also popped up during `rsync`; we cancelled it and used `SSH_ASKPASS_REQUIRE=never` so the password is asked in the terminal.
