#!/usr/bin/env bash
# Featherflow unified dev runner
# Usage:  ./dev.sh
# Starts Django backend (background) + Flutter web (foreground)
# Hot-reload keys (r / R / q) still work because Flutter owns the terminal.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$SCRIPT_DIR/backend"
FLUTTER_DIR="$SCRIPT_DIR/Featherflow-main"
VENV="$BACKEND_DIR/venv_linux"
DJANGO_LOG="$SCRIPT_DIR/.django.log"

# ── colours ────────────────────────────────────────────────────────────────
GRN='\033[1;32m'; BLU='\033[1;34m'; YEL='\033[1;33m'
RED='\033[0;31m'; DIM='\033[2m'; RST='\033[0m'

DJANGO_PID=""
TAIL_PID=""

# ── cleanup: kill Django (and any stale instances) on exit ─────────────────
cleanup() {
    echo -e "\n${YEL}Stopping Featherflow dev stack...${RST}"
    [[ -n "$TAIL_PID"   ]] && kill "$TAIL_PID"   2>/dev/null || true
    [[ -n "$DJANGO_PID" ]] && kill "$DJANGO_PID" 2>/dev/null || true
    pkill -f "manage.py runserver" 2>/dev/null || true
    wait 2>/dev/null || true
    echo -e "${GRN}Done.${RST}"
}
trap cleanup EXIT INT TERM

# ── pre-flight ─────────────────────────────────────────────────────────────
if [[ ! -f "$VENV/bin/activate" ]]; then
    echo -e "${RED}ERROR: virtualenv not found → $VENV${RST}"
    echo "  Run: cd backend && python3 -m venv venv_linux && source venv_linux/bin/activate && pip install -r requirements.txt"
    exit 1
fi

if ! command -v flutter &>/dev/null; then
    echo -e "${RED}ERROR: flutter not found in PATH${RST}"
    exit 1
fi

# Kill any stale Django instances on port 8000 before starting fresh
pkill -f "manage.py runserver" 2>/dev/null || true
# Kill any stale Flutter web instances on port 9000
pkill -f "flutter_tools.snapshot.*--web-port=9000" 2>/dev/null || true
sleep 0.4

# ── banner ─────────────────────────────────────────────────────────────────
echo -e "${GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RST}"
echo -e "${GRN}  Featherflow Dev Stack${RST}"
echo -e "${GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RST}"
echo -e "  ${BLU}Backend${RST}   → http://127.0.0.1:8000  (Django)"
echo -e "  ${GRN}Frontend${RST}  → http://localhost:9000  (Flutter / Chrome)"
echo -e "  ${DIM}Django log → $DJANGO_LOG${RST}"
echo -e ""
echo -e "  Flutter keys: ${YEL}r${RST} hot-reload  ${YEL}R${RST} hot-restart  ${YEL}q${RST} quit all"
echo -e "${GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RST}"
echo ""

# ── 1. Start Django backend ────────────────────────────────────────────────
echo -e "${BLU}[1/2] Starting Django backend...${RST}"
: > "$DJANGO_LOG"   # truncate previous log

(
    cd "$BACKEND_DIR"
    # shellcheck disable=SC1091
    source "$VENV/bin/activate"
    export DJANGO_SETTINGS_MODULE=featherflow_backend.settings.local
    exec python manage.py runserver 127.0.0.1:8000
) >> "$DJANGO_LOG" 2>&1 &
DJANGO_PID=$!

# Tail Django log with prefix so it appears alongside Flutter output
tail -n0 -f "$DJANGO_LOG" 2>/dev/null \
    | awk '{printf "\033[1;34m[Django]\033[0m %s\n", $0; fflush()}' &
TAIL_PID=$!

# Wait until Django is ready (probe port 8000 with TCP connect)
echo -n "  Waiting for Django"
READY=false
for _ in {1..20}; do
    sleep 1
    echo -n "."
    # If the process died, stop waiting
    if ! kill -0 "$DJANGO_PID" 2>/dev/null; then
        echo -e "\n${RED}Django failed to start. Log:${RST}"
        tail -20 "$DJANGO_LOG"
        exit 1
    fi
    # Check if port 8000 is accepting connections
    if bash -c 'echo >/dev/tcp/127.0.0.1/8000' 2>/dev/null; then
        READY=true
        break
    fi
done

if $READY; then
    echo -e " ${GRN}ready${RST}"
else
    echo -e " ${YEL}(timed out — continuing anyway; check $DJANGO_LOG if API calls fail)${RST}"
fi
echo ""

# ── 2. Start Flutter web (foreground so hot-reload keys work) ──────────────
echo -e "${GRN}[2/2] Launching Flutter web on http://localhost:9000 ...${RST}"
echo ""
cd "$FLUTTER_DIR"
flutter run -d chrome --web-port=9000
