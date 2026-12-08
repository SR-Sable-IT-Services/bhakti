#!/usr/bin/env bash
# Runs the backend jar with nohup using bhakti-dev.env.
#   ./dev-run.sh start|stop|restart|status|logs|check
# Put the jar next to this script (or set JAR=/path/to/bhakti-backend-*.jar).
set -euo pipefail
cd "$(dirname "$0")"
ENVFILE="${ENVFILE:-bhakti-dev.env}"
JAR="${JAR:-$(ls -t bhakti-backend-*.jar bhakti.jar 2>/dev/null | head -1 || true)}"
PIDFILE=bhakti-dev.pid
LOG=bhakti-dev.log

running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }
port() { grep -E '^PORT=' "$ENVFILE" 2>/dev/null | cut -d= -f2 || echo 8787; }

case "${1:-status}" in
  start)
    [ -n "$JAR" ] && [ -f "$JAR" ] || { echo "No jar found next to this script (set JAR=...)"; exit 1; }
    [ -f "$ENVFILE" ] || { echo "Missing $ENVFILE (copy bhakti-dev.env.example)"; exit 1; }
    running && { echo "already running (pid $(cat "$PIDFILE"))"; exit 0; }
    set -a; . "./$ENVFILE"; set +a
    nohup java -Xmx768m -jar "$JAR" >>"$LOG" 2>&1 &
    echo $! >"$PIDFILE"
    echo "starting $JAR (pid $!), waiting for /healthz ..."
    for _ in $(seq 1 60); do
      curl -fs "http://127.0.0.1:$(port)/healthz" >/dev/null 2>&1 && { echo "up"; exit 0; }
      running || { echo "exited early; see $LOG"; tail -20 "$LOG"; exit 1; }
      sleep 2
    done
    echo "not healthy after 2 minutes; see $LOG"; exit 1 ;;
  stop)
    running || { echo "not running"; exit 0; }
    kill "$(cat "$PIDFILE")"; rm -f "$PIDFILE"; echo stopped ;;
  restart) "$0" stop; "$0" start ;;
  status) running && echo "running (pid $(cat "$PIDFILE"))" || echo "stopped" ;;
  logs) tail -n 100 -f "$LOG" ;;
  check)
    # Quick end-to-end check against the local port (add a token to also test the admin API).
    B="http://127.0.0.1:$(port)"; d="$(date +%F)"; tok="${2:-}"
    echo "healthz:  $(curl -s -o /dev/null -w %{http_code} "$B/healthz")"
    echo "bundle:   $(curl -s "$B/v1/bundle?date=$d&lang=mr&rashi=mesha&location=pune" | python3 -c 'import sys,json; print([c["type"] for c in json.load(sys.stdin)["cards"]])' 2>&1)"
    echo "admin w/o token (want 401): $(curl -s -o /dev/null -w %{http_code} "$B/admin/api/status")"
    [ -n "$tok" ] && echo "admin with token (want 200): $(curl -s -o /dev/null -w %{http_code} -H "Authorization: Bearer $tok" "$B/admin/api/status")" ;;
  *) echo "usage: $0 start|stop|restart|status|logs|check [token]"; exit 2 ;;
esac
