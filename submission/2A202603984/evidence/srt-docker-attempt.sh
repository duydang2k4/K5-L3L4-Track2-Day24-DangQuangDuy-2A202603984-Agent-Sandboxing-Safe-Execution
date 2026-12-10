#!/usr/bin/env bash
srt --settings lab/srt-allow.json -- docker version
rc=$?
printf 'exit-code=%s\n' "$rc"
exit "$rc"
