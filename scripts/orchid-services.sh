#!/usr/bin/env bash
# Install, start, restart, and deploy the OrchidTip GUI as macOS LaunchAgents.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UID_NUM="$(id -u)"
LAUNCH_DIR="${HOME}/Library/LaunchAgents"
LOG_DIR="${ROOT}/data/logs"
PYTHON="${ROOT}/.venv/bin/python"
HOST_NAME="${ORCHID_LAN_NAME:-orchid.sanctuary.local}"
APP_PORT="${ORCHID_PORT:-8080}"
LAN_HTTP_PORT="${ORCHID_LAN_HTTP_PORT:-80}"
FELLOWCRAFT_PROXY="${FELLOWCRAFT_ROOT:-/Users/serra/Code/FellowCraft}/scripts/fellowcraft-lan-proxy.mjs"
LABELS=(com.orchidtip.web com.orchidtip.mdns)

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH}"

die() {
  echo "error: $*" >&2
  exit 1
}

ensure_dirs() {
  mkdir -p "${LOG_DIR}" "${ROOT}/data"
}

ensure_venv() {
  if [[ ! -x "${PYTHON}" ]]; then
    command -v python3.13 >/dev/null 2>&1 || die "python3.13 is required"
    python3.13 -m venv "${ROOT}/.venv"
  fi
  "${PYTHON}" -m pip install -r "${ROOT}/requirements.txt"
}

lan_ip() {
  local iface ip
  iface="$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')"
  if [[ -n "${iface}" ]]; then
    ip="$(ipconfig getifaddr "${iface}" 2>/dev/null || true)"
    if [[ -n "${ip}" ]]; then
      printf '%s\n' "${ip}"
      return 0
    fi
  fi
  for iface in en0 en1; do
    ip="$(ipconfig getifaddr "${iface}" 2>/dev/null || true)"
    if [[ -n "${ip}" ]]; then
      printf '%s\n' "${ip}"
      return 0
    fi
  done
  return 1
}

gui_domain_available() {
  launchctl print "gui/${UID_NUM}" >/dev/null 2>&1
}

agents_installed() {
  [[ -f "${LAUNCH_DIR}/com.orchidtip.web.plist" ]]
}

use_launchd() {
  agents_installed && gui_domain_available
}

detach() {
  local log="$1"
  shift
  python3 - "$log" "$@" <<'PY'
import os, sys
log = sys.argv[1]
cmd = sys.argv[2:]
if os.fork() > 0:
    raise SystemExit(0)
os.setsid()
if os.fork() > 0:
    raise SystemExit(0)
fd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
os.dup2(fd, 1)
os.dup2(fd, 2)
devnull = os.open("/dev/null", os.O_RDONLY)
os.dup2(devnull, 0)
os.execvp(cmd[0], cmd)
PY
}

start_background() {
  ensure_dirs
  if [[ -z "$(port_pids "${APP_PORT}")" ]]; then
    detach "${LOG_DIR}/web.log" bash "${ROOT}/scripts/orchid-services.sh" run-web
  fi
  wait_http "http://127.0.0.1:${APP_PORT}/"
  ensure_sanctuary_proxy
  if [[ -z "$(mdns_pids)" ]]; then
    detach "${LOG_DIR}/mdns.log" bash "${ROOT}/scripts/orchid-services.sh" run-mdns
  fi
  local i
  for i in $(seq 1 20); do
    [[ -n "$(mdns_pids)" ]] && break
    sleep 0.2
  done
  [[ -n "$(mdns_pids)" ]] || die "Bonjour advertisement did not start"
  wait_lan
}

port_pids() {
  lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null || true
}

mdns_pids() {
  pgrep -f "dns-sd -P OrchidTip _http._tcp" 2>/dev/null || true
}

stop_port() {
  local pids
  pids="$(port_pids "${APP_PORT}")"
  if [[ -n "${pids}" ]]; then
    # shellcheck disable=SC2086
    kill ${pids} 2>/dev/null || true
    sleep 0.4
    pids="$(port_pids "${APP_PORT}")"
    if [[ -n "${pids}" ]]; then
      # shellcheck disable=SC2086
      kill -9 ${pids} 2>/dev/null || true
    fi
  fi
}

stop_mdns() {
  local pids
  pids="$(mdns_pids)"
  if [[ -n "${pids}" ]]; then
    # shellcheck disable=SC2086
    kill ${pids} 2>/dev/null || true
  fi
}

wait_http() {
  local url="$1"
  local i
  for i in $(seq 1 60); do
    if curl -fsS -m 2 "${url}" >/dev/null 2>&1; then
      echo "ready: ${url}"
      return 0
    fi
    sleep 0.5
  done
  die "GUI did not become ready at ${url}"
}

wait_lan() {
  local i
  for i in $(seq 1 40); do
    if curl -fsS -m 2 -H "Host: ${HOST_NAME}" "http://127.0.0.1:${LAN_HTTP_PORT}/" >/dev/null 2>&1; then
      echo "ready: $(lan_url)"
      return 0
    fi
    sleep 0.25
  done
  die "LAN URL did not become ready at $(lan_url)"
}

run_lan_proxy() {
  local fc_root="${FELLOWCRAFT_ROOT:-/Users/serra/Code/FellowCraft}"
  [[ -f "${FELLOWCRAFT_PROXY}" ]] || die "missing sanctuary LAN proxy at ${FELLOWCRAFT_PROXY}"
  if [[ -f "${fc_root}/.env" ]]; then
    set -a
    # shellcheck disable=SC1091
    source "${fc_root}/.env"
    set +a
  fi
  export ORCHID_LAN_NAME="${HOST_NAME}"
  export ORCHID_PORT="${APP_PORT}"
  exec node "${FELLOWCRAFT_PROXY}"
}

ensure_sanctuary_proxy() {
  local pids
  pids="$(pgrep -f 'fellowcraft-lan-proxy.mjs' 2>/dev/null || true)"
  if [[ -n "${pids}" ]]; then
    # shellcheck disable=SC2086
    kill ${pids} 2>/dev/null || true
    sleep 1
  fi
  if [[ -z "$(port_pids "${LAN_HTTP_PORT}")" ]]; then
    detach "${LOG_DIR}/lan-proxy.log" bash "${ROOT}/scripts/orchid-services.sh" run-lan-proxy
    sleep 0.5
  fi
  [[ -n "$(port_pids "${LAN_HTTP_PORT}")" ]] || die "sanctuary LAN proxy did not start on port ${LAN_HTTP_PORT}"
}

run_web() {
  cd "${ROOT}"
  export ORCHID_HOST="${ORCHID_HOST:-0.0.0.0}"
  export ORCHID_PORT="${APP_PORT}"
  export ORCHID_RELOAD=0
  export PYTHONUNBUFFERED=1
  exec "${PYTHON}" "${ROOT}/main.py"
}

run_mdns() {
  local ip
  ip="$(lan_ip)" || die "no LAN IPv4 address found"
  echo "advertising ${HOST_NAME} -> ${ip}:${LAN_HTTP_PORT}"
  # shortcut: registers the current LAN IP once; restart the service if DHCP changes the address
  exec dns-sd -P "OrchidTip" _http._tcp local "${LAN_HTTP_PORT}" "${HOST_NAME}" "${ip}"
}

write_plist() {
  local label="$1"
  local runner="$2"
  local log_name="$3"
  cat >"${LAUNCH_DIR}/${label}.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${label}</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>${ROOT}/scripts/orchid-services.sh</string>
    <string>${runner}</string>
  </array>
  <key>WorkingDirectory</key>
  <string>${ROOT}</string>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ThrottleInterval</key>
  <integer>5</integer>
  <key>StandardOutPath</key>
  <string>${LOG_DIR}/${log_name}.log</string>
  <key>StandardErrorPath</key>
  <string>${LOG_DIR}/${log_name}.err.log</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key>
    <string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
  </dict>
</dict>
</plist>
EOF
}

bootout_agents() {
  local label
  for label in "${LABELS[@]}"; do
    launchctl bootout "gui/${UID_NUM}/${label}" >/dev/null 2>&1 || true
  done
}

bootstrap_agents() {
  local label
  mkdir -p "${LAUNCH_DIR}"
  for label in "${LABELS[@]}"; do
    [[ -f "${LAUNCH_DIR}/${label}.plist" ]] || continue
    launchctl bootstrap "gui/${UID_NUM}" "${LAUNCH_DIR}/${label}.plist"
  done
}

kickstart_agents() {
  local label
  for label in "${LABELS[@]}"; do
    [[ -f "${LAUNCH_DIR}/${label}.plist" ]] || continue
    launchctl kickstart -k "gui/${UID_NUM}/${label}"
  done
}

lan_url() {
  printf 'http://%s\n' "${HOST_NAME}"
}

cmd_status() {
  if [[ -n "$(port_pids "${APP_PORT}")" ]]; then
    echo "LISTEN ${APP_PORT}"
  else
    echo "DOWN   ${APP_PORT}"
  fi
  if [[ -n "$(mdns_pids)" ]]; then
    echo "MDNS   ${HOST_NAME}"
  else
    echo "MDNS   down"
  fi
  if agents_installed; then
    echo "LaunchAgents: installed"
    if gui_domain_available; then
      local name
      for name in "${LABELS[@]}"; do
        launchctl print "gui/${UID_NUM}/${name}" >/dev/null 2>&1 && echo "loaded ${name}" || echo "unloaded ${name}"
      done
    else
      echo "LaunchAgents: GUI launchd domain unavailable in this session; jobs load at login"
    fi
  else
    echo "LaunchAgents: not installed"
  fi
  echo "url: $(lan_url)"
}

cmd_stop() {
  if gui_domain_available && agents_installed; then
    bootout_agents
  fi
  stop_port
  stop_mdns
}

cmd_start() {
  ensure_dirs
  if use_launchd; then
    bootstrap_agents || true
    kickstart_agents
    wait_http "http://127.0.0.1:${APP_PORT}/"
    ensure_sanctuary_proxy
    wait_lan
  else
    start_background
  fi
  echo "url: $(lan_url)"
}

cmd_restart() {
  if use_launchd; then
    kickstart_agents
    wait_http "http://127.0.0.1:${APP_PORT}/"
    ensure_sanctuary_proxy
    wait_lan
  else
    stop_port
    stop_mdns
    start_background
  fi
  echo "url: $(lan_url)"
}

cmd_deploy() {
  ensure_dirs
  ensure_venv
  cmd_restart
}

cmd_install() {
  command -v launchctl >/dev/null 2>&1 || die "launchctl is required"
  command -v dns-sd >/dev/null 2>&1 || die "dns-sd is required"
  ensure_dirs
  ensure_venv
  mkdir -p "${LAUNCH_DIR}"
  write_plist com.orchidtip.web run-web web
  write_plist com.orchidtip.mdns run-mdns mdns
  if gui_domain_available; then
    bootout_agents
  fi
  stop_port
  stop_mdns
  ensure_sanctuary_proxy
  if gui_domain_available; then
    bootstrap_agents
    wait_http "http://127.0.0.1:${APP_PORT}/"
    wait_lan
    echo "LaunchAgents installed; services start at login and restart if they exit"
    echo "url: $(lan_url)"
  else
    start_background
    echo "LaunchAgents written; they start at next login. This session cannot load the GUI launchd domain, so services were started in the background."
    echo "url: $(lan_url)"
  fi
}

cmd_uninstall() {
  if gui_domain_available; then
    bootout_agents
  fi
  rm -f "${LAUNCH_DIR}/com.orchidtip.web.plist" "${LAUNCH_DIR}/com.orchidtip.mdns.plist"
  stop_port
  stop_mdns
  echo "LaunchAgents removed"
}

usage() {
  cat <<'EOF'
Usage: bash scripts/orchid-services.sh <command>

  install     Install user LaunchAgents and start the GUI
  uninstall   Remove user LaunchAgents
  start       Start the installed services
  stop        Stop the services
  restart     Restart the services so they reload local files
  deploy      Reinstall Python dependencies and restart
  status      Show port, Bonjour name, and LaunchAgent state
  run-web        Foreground GUI runner used by launchd
  run-mdns       Foreground Bonjour advertiser used by launchd
  run-lan-proxy  Foreground port-80 sanctuary proxy runner
EOF
}

main() {
  local command="${1:-}"
  case "${command}" in
    install) cmd_install ;;
    uninstall) cmd_uninstall ;;
    start) cmd_start ;;
    stop) cmd_stop ;;
    restart) cmd_restart ;;
    deploy) cmd_deploy ;;
    status) cmd_status ;;
    run-web) run_web ;;
    run-mdns) run_mdns ;;
    run-lan-proxy) run_lan_proxy ;;
    *) usage; exit 1 ;;
  esac
}

main "$@"
