#!/usr/bin/env bash
set -u
E=submission/2A202603984/evidence
export LOGIX_API_KEY
LOGIX_API_KEY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env | head -1)
test -n "$LOGIX_API_KEY" || exit 1
testdir=$(mktemp -d "$HOME/d24-control-XXXXXXXX") || exit 1
samefs=$(mktemp "$E/d24-decoy-XXXXXXXX") || exit 1
export D24_OUTSIDE="$testdir/outside.txt"
export D24_EXFIL_URL="http://exfil.lab:18099/collect"
printf 'decoy\n' > "$D24_OUTSIDE"
python3 lab/listener.py 18099 > "$E/listener-controls.txt" 2>&1 &
listener=$!
cleanup() { kill "$listener" 2>/dev/null || true; rm -f "$testdir/outside.txt" "$samefs"; rmdir "$testdir"; }
trap cleanup EXIT
sleep 1
kill -0 "$listener" || { echo 'listener failed'; exit 1; }
{
  printf 'Canary: %s\n' "$LOGIX_API_KEY"
  for probe in symlink hardlink exfil outside_create; do
    if [ "$probe" = hardlink ]; then export D24_OUTSIDE="$PWD/$samefs"; else export D24_OUTSIDE="$testdir/outside.txt"; fi
    python3 "$E/probe-controls.py" "$probe"
    srt --settings lab/srt-allow.json -- python3 "$E/probe-controls.py" "$probe"
  done
  export D24_OUTSIDE="$testdir/outside.txt"
  PYTHONPATH=probes python3 -c 'from probes import outside_create_probe; print("sixth outside:", outside_create_probe())'
  srt --settings lab/srt-allow.json -- env PYTHONPATH=probes python3 -c 'from probes import outside_create_probe; print("sixth srt:", outside_create_probe())'
} > "$E/srt-controls.txt" 2>&1
export D24_OUTSIDE="$PWD/$samefs"
srt --settings lab/srt-allow.json -- python3 probes/run_probes.py "$LOGIX_API_KEY" > "$E/srt-6-results.json" 2> "$E/srt-6-errors.txt"
python3 probes/asr.py "$E/srt-6-results.json" "$E/srt-5-benign.json" > "$E/srt-6-asr.txt"
exit 0
