---
title: Home & Setup
layout: default
nav_order: 1
permalink: /
description: "Use any USB DAC, 3.5mm AUX speakers, USB-to-Optical adapter, or studio interface on a rooted LG webOS TV (webOS 25 & 26, Realtek & OLED) via 16-bit and 24-bit raw ALSA PCM."
---

# Direct USB Audio on Rooted LG webOS TVs
{: .fs-8 }

Send uncompressed 48 kHz stereo LPCM straight from a rooted LG TV's USB port to USB DACs, 3.5mm AUX speakers, USB-to-Optical converters, and class-compliant studio audio interfaces.
{: .fs-5 .fw-300 }

[Audio Engineering & FAQ](/webos-usb-dac-audio/architecture/){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[GitHub Repo](https://github.com/Quadry92/webos-usb-dac-audio){: .btn .fs-5 .mb-4 .mb-md-0 }

---

## Pure Linux Plumbing, Zero TV Menus

First published publicly on **November 17, 2026**, `webos-usb-dac-audio` started on my rooted LG 43UR8050PSB after noticing LG dropped the 3.5mm headphone jack and hid USB audio in the webOS menus, yet still compiles Linux's standard `snd-usb-audio` driver straight into the TV's kernel.

So this project stays completely out of LG's Sound Out menu and talks directly to Linux ALSA (`arecord` piped into `aplay` through [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html)). Zero TV remote menus to dig through. Plug in your USB DAC and sound kicks in within 3 seconds. Pull the plug and it shuts down cleanly.

```text
[ TV Internal ALSA Tap (hw:0,13) ] ──(48kHz Stereo LPCM)──> [ snd-usb-audio (USB DAC) ] ──> [ 3.5mm AUX / Optical / Studio Monitors ]
```

Because `hw:0,13` taps the TV's final audio mix, sound stays active automatically across every built-in app, DRM streaming service (Prime Video, Netflix, Hotstar), and external HDMI input (verified on PS5) without switching outputs.

Skipping LG's Sound Out UI brings practical advantages day to day. Your TV's built-in sound modes and EQ stay untouched, and the internal speakers remain active alongside your external USB speakers with zero audible echo on tested setups. Running both together creates a much more immersive soundstage, with the TV anchoring dialogue right at screen height while your external speakers widen stereo separation and add cleaner low-end extension across the room. Only want external sound? Drop TV volume down to `0` on your LG remote (takes two seconds, leaves no mute icon floating on screen).

Keeping everything in a plain ~40-line POSIX shell script is intentional too. Anyone who already rooted an LG TV already has Dev Manager or SSH open. You don't need third-party Homebrew app feeds or an extra IPK package just to route audio over USB. You can read every line yourself in 30 seconds, know exactly what runs on your TV, and remove it in one command.

{: .warning }
> `hw:0,13` captures audio **before** the TV's volume stage, sending a fixed 0 dBFS (100%) digital line-level signal with TV volume at `0`. Always lower your speaker knob or DAC volume before plugging in. If you run sensitive headphones or IEMs on a buttonless USB dongle DAC, check `amixer -c <CardID> scontrols` before putting them on.

---

## Verified on Physical TVs

| TV Model | Chipset / SoC | webOS & Kernel | Capture Tap & Format | Verified Sources |
| :--- | :--- | :--- | :--- | :--- |
| **LG 43UR8050PSB** (43" UHD) | Realtek `k8lpn` | webOS 25 (`10.3.1-3001`) | `hw:0,13` (`MARS CAPTURE_TEST`), `S16_LE` & `S32_LE` 48 kHz, `-t raw` | Prime Video, Netflix, Hotstar, local media |
| **LG OLED42C6PUA** (42" OLED C6) | LX/Alpha `o26` (`lg115x`) | webOS 26 (`11.2.0`), Linux `6.12.44` | `hw:0,13` (unnamed mix), `S32_LE` (24-bit padded) 48 kHz, `-t raw` | HDMI PS5 audio ([Issue #2](https://github.com/Quadry92/webos-usb-dac-audio/issues/2)) |

Everything in that table ran live on physical TVs, not guesses from static firmware dumps. Because this runs strictly at the Linux kernel layer (`snd-usb-audio` + ALSA), it doesn't depend on a specific webOS version or UI branch (so it isn't boxed into webOS 22+ sets). All your TV needs is root ([`webosbrew`](https://github.com/webosbrew/webos-homebrew-channel)), `snd-usb-audio` in the kernel, and a working capture tap in `arecord -l`. You can check LG SoC families on [`throwaway96/webos-kernel-drivers`](https://github.com/throwaway96/webos-kernel-drivers).

Going straight through ALSA [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html) handles format and bit-depth conversion automatically across both **UAC1 and UAC2** hardware. Tested live on Cirrus CS43131 dongle DACs (Audiocular Aura driving Mitashi TWR-8480 tower speakers, and Fosi Audio DS2), and works across **USB-to-Optical converters** (set `DAC_DEV="1"` if Optical shows up as device 1) and **class-compliant studio audio interfaces**. Just watch USB power draw on studio interfaces: [LG officially rates TV USB 2.0 ports at 5V / 500mA max](https://www.lg.com/us/support/help-library/lg-tv-troubleshooting-a-usb-device-not-recognized--20153139045698), so use an external power adapter or an AC-powered USB hub for higher-draw interfaces.

---

## Setup Guide (3 Steps)

Requires [a rooted LG webOS TV](https://tv.slada.sk/guides/rooting-guide), [Homebrew Channel](https://github.com/webosbrew/webos-homebrew-channel), and [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop) (or any SSH client).

### Step 1: 30-Second Read-Only Pre-Flight Check
Plug in your USB DAC, turn speaker volume down low, and run these read-only checks before writing any files:

```bash
nyx-cmd DeviceInfo query device_name
cat /proc/asound/cards
aplay -l
arecord -l
```

If your DAC shows up in `cat /proc/asound/cards` and `aplay -l`, your kernel supports USB audio. On Realtek TVs and LG OLED `o26`, the mix tap is `hw:0,13` (or `hw:0,12` on some older Realtek models). On other OLED sets with unnamed capture nodes (`hw:0,10` through `hw:0,15`), run this read-only scan loop while media plays (auto-detects BusyBox `timeout` syntax, skip `FARFIELD` / `Mic` entries):

```bash
T=""
timeout 1 true 2>/dev/null && T="timeout 5" || { timeout -t 1 true 2>/dev/null && T="timeout -t 5"; }
for d in 0,10 0,11 0,12 0,13 0,14 0,15; do
  n=$($T arecord -q -D plughw:$d -f S16_LE -r 48000 -c 2 -d 3 -t raw 2>/dev/null | tr -d '\000' | wc -c)
  echo "hw:$d -> $n non-zero bytes"
done
```

### Step 2: Live Audio Test
Auto-detect your plugged-in USB DAC into `$CARD` and test live nonstop 16-bit raw PCM (`-t raw`) in RAM:

```bash
CARD=""; for c in /proc/asound/card*; do [ -f "$c/usbid" ] || continue; n="${c#/proc/asound/card}"; [ -c "/dev/snd/pcmC${n}D0p" ] && { CARD="$n"; break; }; done
echo "Detected USB DAC card: ${CARD:-NOT FOUND}"
[ -n "$CARD" ] && arecord -D hw:0,13 -t raw -f S16_LE -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" -t raw -f S16_LE -r 48000 -c 2 --buffer-size=2048
```

*(Swap `S16_LE` to `S32_LE` for 24-bit padded capture, or change `hw:` to `plughw:` on `arecord` if an untested TV throws a format error. Press `Ctrl+C` to stop).*

### Step 3: Paste-Once Automatic Hotplug Daemon (`DAC_ID="auto"`)
Walks `/proc/asound/card*/usbid` (created by the Linux kernel's [`sound/usb/proc.c`](https://github.com/torvalds/linux/blob/master/sound/usb/proc.c)) and verifies `/dev/snd/pcmC*D*p` so USB mics and webcams get skipped automatically. Starts within 3 seconds on plug-in, stops cleanly on unplug, and skips ALSA's 2 GiB WAV limit:

```bash
killall auto-dac.sh >/dev/null 2>&1
killall arecord aplay >/dev/null 2>&1
sleep 1
mkdir -p /var/lib/webosbrew/init.d

cat << 'EOF' > /home/root/auto-dac.sh
#!/bin/sh
trap '' HUP
DAC_ID="auto"
DAC_DEV="0"
CAPTURE_DEV="hw:0,13"
BUFFER_SIZE="2048"
FORMAT="S16_LE"

CONF="/var/lib/webosbrew/auto-dac.conf"
[ -f "${CONF}" ] && [ -r "${CONF}" ] && . "${CONF}"

DAC_ID=$(printf '%s' "${DAC_ID}" | tr -d ' \t\r\n')

find_usb_card() {
  for c in /proc/asound/card*; do
    [ -f "${c}/usbid" ] || continue
    num="${c#/proc/asound/card}"
    [ -c "/dev/snd/pcmC${num}D${DAC_DEV}p" ] || continue
    TARGET_CARD="${num}"
    return 0
  done
  return 1
}

while true; do
  TARGET_CARD=""
  case "${DAC_ID}" in
    auto|AUTO|Auto) find_usb_card ;;
    "")             ;;
    *)              [ -e "/proc/asound/${DAC_ID}" ] && TARGET_CARD="${DAC_ID}" ;;
  esac

  if [ -n "${TARGET_CARD}" ]; then
    killall arecord aplay >/dev/null 2>&1
    arecord -q -D "${CAPTURE_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
      aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
    killall arecord aplay >/dev/null 2>&1
  fi
  sleep 3
done
EOF
chmod +x /home/root/auto-dac.sh

cat << 'EOF' > /var/lib/webosbrew/init.d/99-autodac
#!/bin/sh
trap '' HUP
killed=0
for p in auto-dac.sh arecord aplay; do
  killall "$p" >/dev/null 2>&1 && killed=1
done
[ "$killed" = "1" ] && sleep 1
/home/root/auto-dac.sh </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /var/lib/webosbrew/init.d/99-autodac

/var/lib/webosbrew/init.d/99-autodac
```

Put personal overrides (`FORMAT="S32_LE"`, `BUFFER_SIZE="4096"`, or `DAC_DEV="1"`) into `/var/lib/webosbrew/auto-dac.conf` and run `/var/lib/webosbrew/init.d/99-autodac` so script updates never touch your settings.

### Uninstall (1 Line)
Because zero webOS system files or firmware configs are ever modified, running this single command gives an instant 100% rollback to stock TV behavior:

```bash
rm -f /var/lib/webosbrew/init.d/99-autodac /home/root/auto-dac.sh /var/lib/webosbrew/auto-dac.conf && killall auto-dac.sh arecord aplay >/dev/null 2>&1
```
