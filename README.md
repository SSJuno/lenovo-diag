# lenovo-diag

A bash diagnostic script built to automate the device inspection process for Lenovo ThinkPads and ThinkBooks in a repair center environment.

---

## Why I Built This

As a repair technician processing 35–45 units a day, I found myself manually running the same commands repeatedly across every device — battery health, memory usage, input devices, storage, camera, sound. It worked, but it didn't scale.

I started with a personal notebook of commands I'd collected over time. This script is that notebook, automated.

I used **Claude (Anthropic)** as a collaborator to help take my initial script and bring it up to an industry standard — adding structured output, color-coded pass/warn/fail logic, timestamped log files, and clean function architecture. The goal was to understand every line, not just run it — and I do.

---

## What It Does

Runs a full device diagnostic and outputs a clean, color-coded report to the terminal. Every session is automatically saved as a timestamped log file.

**Automated checks:**
- Battery health via `upower` — pass/warn/fail thresholds
- Memory usage via `free -h` — flags potential leaks, lists top consumers
- Disk health via `smartctl`
- Audio devices via `aplay`
- Camera detection via `/dev/video*`
- Input devices (keyboard, touchpad, touchscreen) via `xinput`

**Guided manual checks:**
- Audio playback confirmation
- Camera live test
- Full keyboard and touchpad test
- Touchscreen zone coverage
- Screen rotation (2-in-1 models)
- Physical screen inspection (dead pixels, cracks, backlight bleed)

---

## Usage

```bash
chmod +x lenovo_diag.sh
sudo bash lenovo_diag.sh
```

The script will prompt for a serial number, model, and technician name before running. Logs are saved to `~/diag_logs/SERIAL_TIMESTAMP.log`.

---

## Environment

Designed for Ubuntu live session environments. Tested on ThinkPad and ThinkBook hardware. Some checks require optional tools:

```bash
sudo apt install smartmontools iio-sensor-proxy
```

---

## Part of a Larger Project

This script is one piece of a broader **IT Triage Dashboard** project — a web-based tool designed to centralize device diagnostics, ticket management, and repair logging. The long-term goal is a Claude API-powered diagnosis layer that interprets log output and suggests repair actions automatically.

---

*Built by Juno — Dev // 2026*  
*AI collaboration: Claude (Anthropic) — used for code review, industry-standard structuring, and learning.*
