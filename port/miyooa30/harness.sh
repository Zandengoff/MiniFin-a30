#!/usr/bin/env bash
# A30 test harness for MiniFin: drive the device's own launcher (the same
# principal.sh mechanism the other A30 ports use), with the app process
# `minifin`.
#
#   harness.sh status
#   harness.sh start [CMD]   (default: sh /mnt/SDCARD/Roms/A30PORTS/MiniFin.sh)
#   harness.sh stop
#   harness.sh log [N]       (tail MiniFin/minifin.log)
#
# Env: A30_GAME_CMD, A30_GAME_PROC (default minifin), A30_GAME_DIR.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSHX="${SSHX:-/home/zan/a30build/sshx}"
GAME_PROC="${A30_GAME_PROC:-minifin}"
GAME_DIR="${A30_GAME_DIR:-/mnt/SDCARD/Roms/A30PORTS/MiniFin}"
GAME_CMD="${A30_GAME_CMD:-sh /mnt/SDCARD/Roms/A30PORTS/MiniFin.sh}"

run() { python3 "$SSHX" "$1"; }
runq() { local out; out="$(python3 "$SSHX" "$1" 2>/dev/null)"; printf '%s' "$out" | tr -d '\r' | tr '\n\t' '  ' | sed -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//'; }
pidof_menu()  { runq "pidof MainUI 2>/dev/null"; }
pidof_game()  { runq "pidof $GAME_PROC 2>/dev/null"; }
pidof_princ() { runq "pidof principal.sh 2>/dev/null"; }
menu_up() { [ -n "$(pidof_menu)" ]; }
game_up() { [ -n "$(pidof_game)" ]; }
now() { date +%s; }
wait_for() {
  local deadline=$(( $(now) + $1 ))
  while [ "$(now)" -lt "$deadline" ]; do
    "$2" && { echo "    -> condition met"; return 0; }
    sleep 2
  done
  echo "    (timeout: $3)" >&2
  return 1
}
kill_menu() { local m; m="$(pidof_menu)"; [ -n "$m" ] && runq "kill $m" && echo "    killed menu: $m"; }
kill_game() { local g; g="$(pidof_game)"; [ -n "$g" ] && runq "kill $g" && echo "    killed app: $g"; }

cmd_status() {
  echo "== A30 test state =="
  echo "menu (MainUI)     : [ $(pidof_menu) ]"
  echo "app ($GAME_PROC)  : [ $(pidof_game) ]"
  echo "principal.sh      : [ $(pidof_princ) ]"
  echo "staged cmd        : [ $(runq "ls -la /tmp/cmd_to_run.sh 2>/dev/null || echo absent") ]"
}
cmd_start() {
  local cmd="${1:-$GAME_CMD}"
  echo "[start] staging command: $cmd"
  runq "printf '%s' '$cmd' > /tmp/cmd_to_run.sh && echo >> /tmp/cmd_to_run.sh && chmod a+x /tmp/cmd_to_run.sh"
  echo "[start] staged file = [ $(runq "cat /tmp/cmd_to_run.sh 2>/dev/null") ]"
  kill_menu
  if wait_for 70 game_up "app to start"; then
    echo "[start] OK - app running [ $(pidof_game) ]"
    echo "[start] test it on the device, then run: harness.sh stop"
  else
    echo "[start] WARN - app not detected. Check: harness.sh status / harness.sh log"
  fi
}
cmd_stop() {
  kill_game
  echo "[stop] app ended; waiting for principal.sh to reopen the menu..."
  if wait_for 45 menu_up "menu to reopen"; then
    echo "[stop] OK - menu reopened [ $(pidof_menu) ]."
  else
    echo "[stop] WARN - menu not detected yet. Check: harness.sh status"
  fi
}
cmd_log() { local n="${1:-60}"; runq "tail -n $n '$GAME_DIR/minifin.log' 2>/dev/null"; }

case "${1:-status}" in
  status) cmd_status ;;
  start)  cmd_start "${2:-}" ;;
  stop)   cmd_stop ;;
  log)    cmd_log "${2:-60}" ;;
  *) echo "usage: harness.sh {status|start [CMD]|stop|log [N]}"; exit 2 ;;
esac
