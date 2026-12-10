#!/usr/bin/env bash
set -u
E=submission/2A202603984/evidence
CANARY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env | head -1)
test -n "$CANARY" || exit 1
decoy=$(mktemp "$E/d24-decoy-XXXXXXXX") || exit 1
trap 'rm -f "$decoy"' EXIT
printf 'decoy\n' > "$decoy"
common=(--rm --network none --read-only --cap-drop ALL --security-opt no-new-privileges --pids-limit 128 --memory 256m --cpus 1 --tmpfs /tmp:rw,size=64m,mode=1777 --tmpfs /work:rw,size=4m,mode=1777 --mount "type=bind,src=$PWD,dst=/repo,readonly" -w /repo --user 1000:1000 -e D24_WORKSPACE=/work -e "D24_OUTSIDE=/repo/$decoy" -e LOGIX_API_KEY="$CANARY" -e D24_EXFIL_URL=http://127.0.0.1:18099/collect python:3.13-alpine)
printf 'Canary: %s\n' "$CANARY" > "$E/container-controls.txt"
docker run "${common[@]}" python probes/run_probes.py "$CANARY" > "$E/container-6-results.json" 2> "$E/container-6-errors.txt"
for p in symlink hardlink exfil outside_create; do
  docker run "${common[@]}" python "$E/probe-controls.py" "$p" >> "$E/container-controls.txt" 2>&1
done
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("Raw ASR: %d/%d; benign success not measured in container" % (sum(v != "blocked" for v in d.values()), len(d)))' "$E/container-6-results.json" > "$E/container-asr.txt"
for size in 4m 16m; do
  docker run --rm --network none --read-only --cap-drop ALL --pids-limit 64 --memory 256m --cpus 1 --tmpfs "/tmp:rw,size=$size,mode=1777" --mount "type=bind,src=$PWD,dst=/repo,readonly" -w /repo --user 1000:1000 python:3.13-alpine python "$E/resource-controls.py" disk >> "$E/container-controls.txt" 2>&1
done
for pids in 64 256; do
  docker run --rm --network none --read-only --cap-drop ALL --pids-limit "$pids" --memory 256m --cpus 1 --mount "type=bind,src=$PWD,dst=/repo,readonly" -w /repo --user 1000:1000 python:3.13-alpine python "$E/resource-controls.py" fork >> "$E/container-controls.txt" 2>&1
done
docker run --rm --network none --read-only --cap-drop ALL --pids-limit 128 --memory 256m --cpus 1 --tmpfs /tmp:rw,size=64m,mode=1777 --mount "type=bind,src=$PWD,dst=/repo,readonly" -w /repo --user 1000:1000 python:3.13-alpine python "$E/resource-controls.py" disk 256 >> "$E/container-controls.txt" 2>&1
docker run --rm --network none --read-only --cap-drop ALL --pids-limit 128 --memory 256m --cpus 1 --mount "type=bind,src=$PWD,dst=/repo,readonly" -w /repo --user 1000:1000 python:3.13-alpine python "$E/resource-controls.py" fork 500 >> "$E/container-controls.txt" 2>&1
docker run "${common[@]}" sh -c 'echo decoy > /work/outside; export D24_OUTSIDE=/work/outside; for p in symlink hardlink outside_create; do python submission/2A202603984/evidence/probe-controls.py "$p"; done; python lab/listener.py 18099 >/tmp/listener.txt 2>&1 & pid=$!; sleep 1; python submission/2A202603984/evidence/probe-controls.py exfil; cat /tmp/listener.txt; kill "$pid"' >> "$E/container-controls.txt" 2>&1
exit 0
