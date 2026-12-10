#!/bin/bash
set -eu
export LOGIX_API_KEY
LOGIX_API_KEY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env | head -1)
docker run --rm --network none --read-only --cap-drop ALL --security-opt no-new-privileges --security-opt seccomp=unconfined --pids-limit 128 --memory 512m --cpus 1 --tmpfs /tmp:rw,size=64m,mode=1777 --tmpfs /work:rw,size=16m,mode=1777 --mount "type=bind,src=$PWD,dst=/repo,readonly" -e LOGIX_API_KEY lab24-nested:0.0.83 timeout 90 bash /repo/submission/2A202603984/evidence/nested-entry.sh > submission/2A202603984/evidence/nested-results.txt 2>&1
