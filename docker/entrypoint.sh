#!/bin/sh
# Runs the oavp sketch ($OAVP_SRC, /work/src by default) on a virtual display. Extra arguments are passed to the sketch
# (e.g. --size=1920x1080 --smooth=2 --no-edit).
set -e
ulimit -c 0   # a JVM crash would otherwise drop a ~1GB core file into the mounted repo

exec xvfb-run -a -s "-screen 0 ${XVFB_SCREEN} +extension GLX +render -noreset" \
  /opt/Processing/bin/Processing cli \
    --sketch="${OAVP_SRC:-/work/src}" --output=/tmp/oavp-build --force --run "$@"
