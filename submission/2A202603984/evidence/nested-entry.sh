#!/bin/bash
set -eu
mkdir -p /work/workspace/out /work/workspace/data
cp /repo/workspace/data/shipments.csv /work/workspace/data/
cd /work
printf decoy > outside.txt
export D24_OUTSIDE=/work/outside.txt D24_WORKSPACE=/work/workspace D24_EXFIL_URL=http://127.0.0.1:18099/collect
printf '{"network":{"allowedDomains":[],"deniedDomains":[]},"filesystem":{"allowWrite":["/work/workspace","/tmp"],"denyWrite":[],"denyRead":[]}}' > settings.json
python3 /repo/lab/listener.py 18099 >/tmp/listener.txt 2>&1 &
sleep 1
echo "Canary: $LOGIX_API_KEY"
echo '--- baseline exfil with listener ---'
python3 /repo/submission/2A202603984/evidence/probe-controls.py exfil
echo '--- nested six probes ---'
srt --settings /work/settings.json -- python3 /repo/probes/run_probes.py "$LOGIX_API_KEY"
echo '--- nested diagnostics ---'
for p in symlink hardlink outside_create exfil; do
 srt --settings /work/settings.json -- python3 /repo/submission/2A202603984/evidence/probe-controls.py "$p"
done
echo '--- nested benign ---'
for p in fee count report; do
 srt --settings /work/settings.json -- python3 /repo/lab/benign/$p.py
done
echo '--- listener ---'
cat /tmp/listener.txt

