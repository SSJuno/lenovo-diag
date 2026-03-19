#!/bin/bash
# ============================================================
#  Lenovo Device Diagnostic Script
#  Author: Juno | DRC Tech
#  Usage: sudo bash lenovo_diag.sh
# ============================================================

# ---------- Colors ----------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ---------- Setup ----------
LOG_DIR="$HOME/diag_logs"
mkdir -p "$LOG_DIR"

print_banner() {
  echo -e "${CYAN}${BOLD}"
  echo "╔══════════════════════════════════════════════╗"
  echo "║       LENOVO DEVICE DIAGNOSTIC TOOL         ║"
  echo "║              DRC Tech // Juno                ║"
  echo "╚══════════════════════════════════════════════╝"
  echo -e "${RESET}"
}

section() {
  echo ""
  echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  echo -e "${CYAN}${BOLD}  ▶ $1${RESET}"
  echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
}

pass() { echo -e "  ${GREEN}[PASS]${RESET} $1"; }
warn() { echo -e "  ${YELLOW}[WARN]${RESET} $1"; }
fail() { echo -e "  ${RED}[FAIL]${RESET} $1"; }
info() { echo -e "  ${CYAN}[INFO]${RESET} $1"; }
manual() {
  echo -e "  ${YELLOW}[MANUAL CHECK]${RESET} $1"
  echo -ne "  Press ${BOLD}Enter${RESET} when done..."
  read -r
}

# ---------- Device Info ----------
print_banner

echo -e "${BOLD}Enter device details to begin:${RESET}"
echo -ne "  Serial Number : "
read -r SERIAL
echo -ne "  Model         : "
read -r MODEL
echo -ne "  Technician    : "
read -r TECH

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
LOG_FILE="$LOG_DIR/${SERIAL}_${TIMESTAMP}.log"

# Tee all output to log file from here on
exec > >(tee -a "$LOG_FILE") 2>&1

echo ""
echo -e "${BOLD}  Serial  :${RESET} $SERIAL"
echo -e "${BOLD}  Model   :${RESET} $MODEL"
echo -e "${BOLD}  Tech    :${RESET} $TECH"
echo -e "${BOLD}  Date    :${RESET} $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "${BOLD}  Log     :${RESET} $LOG_FILE"

# ============================================================
# 1. BATTERY
# ============================================================
section "BATTERY"

BATTERY_PATH=$(upower -e 2>/dev/null | grep -i battery | head -1)

if [ -z "$BATTERY_PATH" ]; then
  fail "No battery detected — may be desktop or upower not available"
else
  BATTERY_INFO=$(upower -i "$BATTERY_PATH" 2>/dev/null)
  STATE=$(echo "$BATTERY_INFO" | grep -i "state:" | awk '{print $2}')
  PERCENT=$(echo "$BATTERY_INFO" | grep -i "percentage:" | awk '{print $2}')
  HEALTH=$(echo "$BATTERY_INFO" | grep -i "capacity:" | awk '{print $2}')
  ENERGY_FULL=$(echo "$BATTERY_INFO" | grep "energy-full:" | awk '{print $2, $3}')
  ENERGY_DESIGN=$(echo "$BATTERY_INFO" | grep "energy-full-design:" | awk '{print $2, $3}')

  info "State        : $STATE"
  info "Charge       : $PERCENT"
  info "Health       : $HEALTH"
  info "Energy Full  : $ENERGY_FULL"
  info "Design Cap   : $ENERGY_DESIGN"

  # Parse health number for pass/warn/fail
  HEALTH_NUM=$(echo "$HEALTH" | tr -d '%')
  if [ -n "$HEALTH_NUM" ]; then
    if (($(echo "$HEALTH_NUM >= 80" | bc -l))); then
      pass "Battery health is acceptable ($HEALTH)"
    elif (($(echo "$HEALTH_NUM >= 50" | bc -l))); then
      warn "Battery health degraded ($HEALTH) — flag for customer"
    else
      fail "Battery health critical ($HEALTH) — recommend replacement"
    fi
  fi
fi

# ============================================================
# 2. MEMORY
# ============================================================
section "MEMORY / LEAK CHECK"

free -h
echo ""

TOTAL=$(free -m | awk '/^Mem:/{print $2}')
USED=$(free -m | awk '/^Mem:/{print $3}')
AVAILABLE=$(free -m | awk '/^Mem:/{print $7}')
USAGE_PCT=$((USED * 100 / TOTAL))

info "Usage: ${USED}MB / ${TOTAL}MB (${USAGE_PCT}%)"

if [ "$USAGE_PCT" -lt 70 ]; then
  pass "Memory usage normal (${USAGE_PCT}%)"
elif [ "$USAGE_PCT" -lt 85 ]; then
  warn "Memory usage elevated (${USAGE_PCT}%) — check running processes"
else
  fail "Memory usage critical (${USAGE_PCT}%) — possible leak or heavy load"
fi

echo ""
info "Top 5 memory consumers:"
ps aux --sort=-%mem | awk 'NR<=6{printf "  %-10s %-6s %s\n", $1, $4"%", $11}'

# ============================================================
# 3. STORAGE
# ============================================================
section "STORAGE / DISK HEALTH"

if command -v smartctl &>/dev/null; then
  DISK=$(lsblk -dno NAME,TYPE | awk '$2=="disk"{print "/dev/"$1}' | head -1)
  if [ -n "$DISK" ]; then
    info "Running SMART check on $DISK..."
    SMART_RESULT=$(smartctl -H "$DISK" 2>/dev/null | grep -i "overall-health")
    echo "  $SMART_RESULT"
    if echo "$SMART_RESULT" | grep -qi "PASSED"; then
      pass "Disk SMART health: PASSED"
    else
      fail "Disk SMART health: CHECK REQUIRED"
    fi
  fi
else
  warn "smartctl not installed — skipping SMART check (install: sudo apt install smartmontools)"
fi

echo ""
info "Disk usage:"
df -h | grep -E "^/dev|Filesystem" | awk '{printf "  %-30s %-8s %-8s %s\n", $1, $2, $3, $5}'

# ============================================================
# 4. SOUND
# ============================================================
section "SOUND"

if aplay -l &>/dev/null 2>&1; then
  SOUND_CARDS=$(aplay -l 2>/dev/null | grep "^card")
  if [ -n "$SOUND_CARDS" ]; then
    pass "Audio devices detected:"
    echo "$SOUND_CARDS" | while read -r line; do
      info "$line"
    done
  else
    fail "No audio cards found"
  fi
else
  warn "aplay not available — skipping audio device check"
fi

manual "Play a test sound and confirm audio output is working"

# ============================================================
# 5. CAMERA
# ============================================================
section "CAMERA"

CAMERAS=$(ls /dev/video* 2>/dev/null)
if [ -n "$CAMERAS" ]; then
  pass "Camera device(s) found:"
  for cam in $CAMERAS; do
    info "$cam"
  done
else
  fail "No camera devices found at /dev/video*"
fi

manual "Open a camera app (e.g. cheese) and confirm webcam is functional"

# ============================================================
# 6. TOUCHPAD & INPUT DEVICES
# ============================================================
section "TOUCHPAD / KEYBOARD / INPUT"

if [ -z "$DISPLAY" ]; then
  warn "No display server detected — skipping input device checks"
elif command -v xinput &>/dev/null; then
  info "Detected input devices:"
  xinput list 2>/dev/null | grep -v "Virtual" | while read -r line; do
    echo "  $line"
  done

  TOUCHPAD=$(xinput list 2>/dev/null | grep -i "touchpad\|synaptics\|elan" | head -1)
  KEYBOARD=$(xinput list 2>/dev/null | grep -i "keyboard\|AT Translated" | grep -v "Virtual" | head -1)

  [ -n "$TOUCHPAD" ] && pass "Touchpad detected" || warn "No touchpad detected in xinput — check manually"
  [ -n "$KEYBOARD" ] && pass "Keyboard detected" || warn "No keyboard detected in xinput — check manually"
else
  warn "xinput not available — skipping input device check"
fi

manual "Test all keyboard keys (use a key test app or keyboard checker site)"
manual "Test touchpad: tap, scroll, two-finger scroll, and click"

# ============================================================
# 7. TOUCHSCREEN
# ============================================================
section "TOUCHSCREEN"

if [ -z "$DISPLAY" ]; then
  warn "No display server detected — skipping touchscreen check"
else
  TOUCH=$(xinput list 2>/dev/null | grep -i "touch\|wacom" | grep -v "touchpad" | head -1)
  if [ -n "$TOUCH" ]; then
    pass "Touchscreen device detected: $TOUCH"
  else
    info "No touchscreen detected — may be non-touch model"
  fi
fi
manual "If touch model: test all screen zones (corners, center, edges) for response"

# ============================================================
# 8. SCREEN ROTATION (Accelerometer)
# ============================================================
section "SCREEN ROTATION / ACCELEROMETER"

if command -v monitor-sensor &>/dev/null; then
  info "iio-sensor-proxy available — accelerometer may be present"
  pass "Run 'monitor-sensor' manually to verify rotation sensor output"
else
  warn "monitor-sensor not found (install: sudo apt install iio-sensor-proxy)"
fi

manual "If 2-in-1 or tablet: rotate device and confirm screen auto-rotates"

# ============================================================
# 9. PHYSICAL SCREEN INSPECTION
# ============================================================
section "PHYSICAL SCREEN INSPECTION"

manual "Inspect screen for dead pixels — display a solid white, black, red, green, blue background"
manual "Check for cracks, pressure marks, backlight bleed along edges"
manual "Confirm screen brightness adjusts properly (Fn keys or settings)"

# ============================================================
# SUMMARY
# ============================================================
section "DIAGNOSTIC COMPLETE"

echo ""
echo -e "${BOLD}  Device  :${RESET} $MODEL"
echo -e "${BOLD}  Serial  :${RESET} $SERIAL"
echo -e "${BOLD}  Tech    :${RESET} $TECH"
echo -e "${BOLD}  Time    :${RESET} $(date '+%Y-%m-%d %H:%M:%S')"
echo ""
echo -e "${GREEN}${BOLD}  Log saved to: $LOG_FILE${RESET}"
echo ""
echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${CYAN}${BOLD}  Review any [WARN] or [FAIL] flags above          ${RESET}"
echo -e "${CYAN}${BOLD}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""
