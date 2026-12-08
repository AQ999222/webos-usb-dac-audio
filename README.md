# webos-usb-dac-audio

![Platform](https://img.shields.io/badge/platform-LG%20webOS%20%28Rooted%29-crimson)
![Tested](https://img.shields.io/badge/tested-k8lpn%20%28webOS%2025%29%20%7C%20o26%20%28webOS%2026%29-blue)
![Audio](https://img.shields.io/badge/audio-ALSA%20USB%20DAC-orange)
![License](https://img.shields.io/badge/license-MIT-green)

Send direct, uncompressed (lossless) stereo PCM audio from a rooted LG webOS TV through a USB DAC to external 3.5mm AUX speakers, with automatic start and stop when you plug or unplug the DAC.
It'll also work for other USB audio devices.

[Tested TVs](#what-was-actually-tested-and-what-was-not) · [Setup Guide](#step-by-step-setup) · [Auto Start Scripts](#step-3-make-it-automatic-no-terminal-needed) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall) · [Credits](#credits)

---

## Table of Contents

* [Why I Made This](#why-i-made-this)
* [What Was Actually Tested (And What Was Not)](#what-was-actually-tested-and-what-was-not)
* [What You Need](#what-you-need)
* [Step by Step Setup](#step-by-step-setup)
  * [Step 1: Check Your TV First (Takes 30 Seconds)](#step-1-check-your-tv-first-takes-30-seconds)
  * [Step 2: Test Live Sound and Buffer Size](#step-2-test-live-sound-and-buffer-size)
  * [Step 3: Make It Automatic (No Terminal Needed)](#step-3-make-it-automatic-no-terminal-needed)
    * [Option 1: 16 bit WAV (Legacy, Realtek and LX Semicon)](#option-1-16-bit-wav-legacy-realtek-and-lx-semicon)
    * [Option 2: 16 bit Raw (Nonstop Playback, Realtek and LX Semicon) (Recommended)](#option-2-16-bit-raw-nonstop-playback-realtek-and-lx-semicon-recommended)
* [Does This Affect TV Storage or RAM?](#does-this-affect-tv-storage-or-ram)
* [Troubleshooting](#troubleshooting)
* [Uninstall](#uninstall)
* [Credits](#credits)

<details>
<summary><strong>Quick Start Summary (Click to expand)</strong></summary>

1. Open [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop), select your [rooted TV](https://tv.slada.sk/guides/rooting-guide), and open the **Terminal** tab.
2. Plug in your USB DAC, turn your speaker volume down low, and run [Step 1](#step-1-check-your-tv-first-takes-30-seconds) to confirm your TV detects your USB DAC.
3. Verify sound works in [Step 2](#step-2-test-live-sound-and-buffer-size) (`hw:0,13` works on confirmed Realtek and `o26` TVs).
4. Copy [Option 2](#option-2-16-bit-raw-nonstop-playback-realtek-and-lx-semicon-recommended) (Recommended, nonstop) or [Option 1](#option-1-16-bit-wav-legacy-realtek-and-lx-semicon) in [Step 3](#step-3-make-it-automatic-no-terminal-needed), paste it straight into the Terminal, and press Enter (`DAC_ID="auto"` detects your USB DAC automatically; only edit if you have multiple USB audio devices or your capture device isn't `hw:0,13`).
5. Audio starts within 3 seconds, then close the Terminal. Your TV remote controls the TV speakers, and your speaker knob or DAC controls the external speakers.

</details>

---

## Why I Made This

Many newer LG TVs do not have a 3.5mm AUX port anymore, leaving only Optical, HDMI ARC, and Bluetooth. If you already own wired AUX speakers without an Optical port (or with an older Bluetooth chip that makes audio sound flat), you cannot plug them straight into the TV. And if you plug a USB DAC into the TV's USB port, webOS ignores it in the Sound Settings menu.

However, LG left the `snd-usb-audio` driver compiled inside the TV's Linux kernel on many models.

By reading the TV's internal ALSA audio stream with `arecord` and sending it straight to `aplay` on the USB DAC, you get uncompressed 48kHz 16 bit stereo PCM audio directly from the USB port to your 3.5mm AUX speakers, including DRM streaming apps {tested on Prime Video, Netflix, Hotstar (regional alternative to Disney Plus)} and HDMI inputs (tested on PS5).

Using a `2048` buffer size keeps the sound matched with the TV's internal speakers so there is no echo on tested setups, and you do not need to change any TV sound settings or mute the TV. Both the TV speakers and your external speakers can play together, each with its own volume control (TV remote for TV speakers, speaker knob or remote for AUX speakers).

> [!WARNING]
> `hw:0,13` captures audio **before** the TV's volume control, so it plays at full 100% digital level even if your TV volume is set to `0` or muted. Always lower your speaker knob or DAC volume before plugging in speakers or headphones, because the TV remote will not control the DAC's volume. If you use headphones or IEMs on a USB dongle DAC that has no physical volume buttons, do not put them on right away; check if your DAC has a hardware mixer (`amixer -c <CardID> scontrols`) that you can lower with `amixer` (note: USB DAC mixer levels reset on unplug or reboot unless you re-apply `amixer` inside `auto-dac.sh` before `arecord`), otherwise it will play locked at 100%.

```text
[ TV Internal Audio (hw:0,13) ] ──(48kHz Stereo PCM)──> [ USB DAC (snd-usb-audio) ] ──> [ 3.5mm AUX Speakers ]
```

---

## What Was Actually Tested (And What Was Not)

| Part | My Tested Setup | Community Tested Setup ([`@shanewastaken` #2](https://github.com/Quadry92/webos-usb-dac-audio/issues/2)) |
| :--- | :--- | :--- |
| **TV Model** | LG 43UR8050PSB (43" 4K UHD Smart TV) | LG OLED42C6PUA (42" OLED C6) |
| **SoC / OS** | Realtek `k8lpn`, LG `webOS 25` (`webOS 10.3.1-3001`, Rooted) | LX/Alpha `o26` (`lg115x`), LG `webOS 26` (`11.2.0`, Rooted) |
| **USB DAC** | Audiocular Aura (CS43131 + SGM8262) with a USB-A to USB-C OTG Adapter | Fosi Audio DS2 (Cirrus CS43131) |
| **Audio / Output** | `hw:0,13` (`MARS CAPTURE_TEST`), `S16_LE` & `S32_LE` 48kHz, `-t raw` → Mitashi TWR-8480 | `hw:0,13` (unnamed mix), `S32_LE` (24 bit padded) 48kHz, `-t raw`, HDMI PS5 audio |

**Compatibility notes:**
* **Confirmed working:** Realtek `k8lpn` (`webOS 25`) and LX/Alpha `o26` (`lg115x`, `webOS 26`).
* **Expected / may work (not personally tested):** Other rooted Realtek LG TVs (`k6hp`, `k7lp`, `k8lp`, `k8hp`, `k8hpp`, etc., check your TV chip on [throwaway96/webos-kernel-drivers](https://github.com/throwaway96/webos-kernel-drivers)), other LX Semicon / Alpha OLED chips (`O18`, `O20`, `O22`, `O24`, `M16P`, `M23`) if they expose an unnamed capture tap in `arecord -l` like `o26` does, and other standard plug and play USB DACs, USB to Optical converters, or class compliant USB audio interfaces as long as your TV kernel includes `snd-usb-audio`.
* **Untested (I'm not sure):** MStar (`LM18A`, `LM21A`) and MediaTek (`A5LR`) chips. [Step 1](#step-1-check-your-tv-first-takes-30-seconds) lets you check and scan your TV in 30 seconds so you do not waste your time.
* **Sample rate note:** Keep capture at `48000` Hz. Tone testing on `o26` showed its internal audio pipeline runs at 48 kHz (resampling higher rates with heavy aliasing), so capturing above 48 kHz adds no real detail.

---

## What You Need

1. [A rooted LG webOS TV](https://tv.slada.sk/guides/rooting-guide) with [webOS Homebrew Channel (`webosbrew`)](https://github.com/webosbrew/webos-homebrew-channel) installed and Root SSH enabled.
2. [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop) (on PC or Android) or any SSH app (such as Termius or PuTTY).
3. A USB DAC (or USB to 3.5mm audio adapter) and external 3.5mm AUX speakers or headphones.

---

## Step by Step Setup

### Step 1: Check Your TV First (Takes 30 Seconds)
Plug your USB DAC into the TV's USB port, connect your speakers, and run these read only commands in your SSH terminal (the first line prints your TV's exact chip name, such as `k8lpn` or `o26`):

```bash
nyx-cmd DeviceInfo query device_name
cat /proc/asound/cards
aplay -l
arecord -l
```

#### 1. Check `cat /proc/asound/cards` and `aplay -l` for your USB DAC:
* **If your USB DAC shows up:** Your TV kernel supports USB audio. [Step 2](#step-2-test-live-sound-and-buffer-size) and [Step 3](#step-3-make-it-automatic-no-terminal-needed) auto-detect your USB DAC, so you only need the **Card ID** if you have multiple USB audio devices plugged in or check `amixer`. If needed, read the **Card ID** from `cat /proc/asound/cards` inside the `[ ]` brackets (**without trailing spaces**, do **not** copy the name inside `[ ]` from `aplay -l`, where the Card ID is the word *before* `[ ]`):
  ```text
  2 [AudiocularAura ]: USB-Audio - Audiocular-Aura
                       TTGK Technology Audiocular-Aura at usb-18050000.xhci_top-1, high speed
  ```
  *(In my case, the card number is `2` and the Card ID is `AudiocularAura`).*
* **If your USB DAC does NOT show up at all:** Stop here so you do not waste your time. Your TV model's kernel was compiled without `snd-usb-audio`. Instead, look at [nickvsnetworking/webos-audiostream-remote](https://github.com/nickvsnetworking/webos-audiostream-remote), which streams `hw:0,13` over Wi-Fi to a phone or PC where you can plug in your DAC.

#### 2. Check `arecord -l` for your TV's internal audio capture device (`hw:X,Y`):
In `arecord -l`, `card X, device Y` becomes `hw:X,Y`:
```text
card 0: Mars [Mars], device 12: MARS DSNOOP [MARS DSNOOP]
card 0: Mars [Mars], device 13: MARS CAPTURE_TEST [MARS CAPTURE_TEST]
```
* **Realtek LG TVs:** Use `hw:0,13` (`MARS CAPTURE_TEST`) on newer models, or `hw:0,12` (`MARS DSNOOP`) on some older models if `hw:0,13` is missing.

* **LG OLED / LX Semicon TVs (like `o26` / `lg115x`):** `MARS CAPTURE_TEST` will not exist by name, and `card 0` may list unnamed capture devices (`hw:0,10` through `hw:0,15`). On `o26`, `hw:0,13` is already confirmed as the final audio mix, so try `hw:0,13` in [Step 2](#step-2-test-live-sound-and-buffer-size) first. On other OLED models, if `hw:0,13` is missing or silent, run this read-only scan loop while a video is playing to find active taps (auto-detects BusyBox `timeout` syntax; adjust the `card,device` list to match your `arecord -l`, skipping any `Mic`/`FARFIELD` entries):
  ```bash
  T=""
  timeout 1 true 2>/dev/null && T="timeout 5" || { timeout -t 1 true 2>/dev/null && T="timeout -t 5"; }
  for d in 0,10 0,11 0,12 0,13 0,14 0,15; do
    n=$($T arecord -q -D plughw:$d -f S16_LE -r 48000 -c 2 -d 3 -t raw 2>/dev/null | tr -d '\000' | wc -c)
    echo "hw:$d -> $n non-zero bytes"
  done
  ```
  *(Note: non-zero bytes just means the tap is active; some taps carry raw static, so test any non-zero device in [Step 2](#step-2-test-live-sound-and-buffer-size), trying `hw:0,13` first).*
* **Other LG TVs:** Do **not** use `FARFIELD` or `Mic` entries, as those are voice microphones. If no capture device produces clean audio, your TV chip does not expose an ALSA capture tap for this method. *(Note: webOS also runs PulseAudio, which can be checked with `pactl list short sources`, though hardware decoded movies and HDMI audio on OLED TVs typically bypass PulseAudio).*

---

### Step 2: Test Live Sound and Buffer Size
Lower your speaker or DAC volume first, play any video or music on your TV, then run this command to auto-detect your plugged in USB DAC into `$CARD`:

```bash
CARD=""; for c in /proc/asound/card*; do [ -f "$c/usbid" ] || continue; n="${c#/proc/asound/card}"; [ -c "/dev/snd/pcmC${n}D0p" ] && { CARD="$n"; break; }; done
echo "Detected USB DAC card: ${CARD:-NOT FOUND}"
```

*(If it prints `NOT FOUND`, check [Step 1](#step-1-check-your-tv-first-takes-30-seconds). If you have multiple USB audio devices plugged in, manually set `CARD="YourCardID"` instead; if a USB-to-Optical adapter uses device `1`, swap `,0` to `,1` below.)*

Now test live nonstop **raw mode (`-t raw`)** with `--buffer-size=2048` (replace `hw:0,13` if your capture device in Step 1 was different; if an untested TV gives a format or channel error on `hw:`, swap `hw:` to `plughw:` on the `arecord` side):

```bash
arecord -D hw:0,13 -t raw -f S16_LE -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" -t raw -f S16_LE -r 48000 -c 2 --buffer-size=2048
```

* **Optional 24 bit test (`S32_LE`):** Completely optional (sounds virtually identical to 16 bit on most speakers), confirmed working on both `k8lpn` and `o26` (where `o26` exposes a 24 bit internal bus padded to 32 bit):
  ```bash
  arecord -D hw:0,13 -t raw -f S32_LE -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" -t raw -f S32_LE -r 48000 -c 2 --buffer-size=2048
  ```
* **Legacy WAV test (optional):** Standard WAV mode hits ALSA's 2 GiB (~3 hour 6 minute) limit unless `-t raw` is used above:
  ```bash
  arecord -D hw:0,13 -f S16_LE -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" --buffer-size=2048
  ```
* **Why `2048`?** On my TV, smaller buffers (`512` and `1024`) caused `underrun!!!` errors and audio pops. A `2048` buffer (~42.7ms buffer per side) played cleanly with no underruns and stayed matched with the TV's internal speakers. *(If your TV still prints `underrun!!!` lines at `2048`, try `4096`).*
* Press `Ctrl+C` to stop the manual test.

---

### Step 3: Make It Automatic (No Terminal Needed)

Pick **one** of the two options below and paste it once into your terminal to start audio automatically when the TV turns on, and to start or stop automatically whenever you plug or unplug your DAC.

> [!IMPORTANT]
> `DAC_ID="auto"` automatically detects any plugged-in USB DAC with playback support, so you can paste this directly with zero editing. Only change `"auto"` to your DAC's Card ID from [Step 1](#step-1-check-your-tv-first-takes-30-seconds) if you have multiple USB audio devices plugged in, and change `hw:0,13` if your capture device in `arecord -l` was different.

#### Option 1: 16 bit WAV (Legacy, Realtek and LX Semicon)
*Standard WAV mode. Works on both Realtek and LX Semicon TVs. Hits ALSA's 2 GiB WAV limit after 3 hours 6 minutes, pauses for 3 seconds, and restarts automatically.*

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
    arecord -q -D "${CAPTURE_DEV}" -t wav -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
      aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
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

#### Option 2: 16 bit Raw (Nonstop Playback, Realtek and LX Semicon) (Recommended)
*Uses `-t raw` explicitly on both sides so it never hits the 2 GiB WAV restart limit and runs nonstop. Works on both Realtek and LX Semicon TVs.*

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

* **Optional 24 bit mode (`S32_LE`):** Completely optional (sounds virtually identical to 16 bit on most speakers), confirmed working on both Realtek `k8lpn` and LX Semicon `o26`. If it worked in [Step 2](#step-2-test-live-sound-and-buffer-size), set `FORMAT="S32_LE"` in `/var/lib/webosbrew/auto-dac.conf` (or directly in Option 2 above).
* **Optional external config (`/var/lib/webosbrew/auto-dac.conf`):** Put only the settings you want to override in `/var/lib/webosbrew/auto-dac.conf` so script updates never wipe your preferences, then restart with `99-autodac`:
  ```bash
  cat << 'EOF' > /var/lib/webosbrew/auto-dac.conf
  FORMAT="S32_LE"
  BUFFER_SIZE="2048"
  EOF
  /var/lib/webosbrew/init.d/99-autodac
  ```
  

Audio starts within 3 seconds, then you can close your terminal and Dev Manager. You can plug and unplug your DAC anytime.

[↑ Back to top](#webos-usb-dac-audio)

---

## Does This Affect TV Storage or RAM?

* **No ongoing TV storage used:** Only ~1 KB is used for the two script files. Even though the command is named `arecord`, the pipe (`|`) passes audio through two 8 KB ALSA ring buffers (16 KB each for `S32_LE`) and a RAM pipe directly to `aplay`. Zero audio files or log files (`>/dev/null 2>&1`) are written to your TV's storage during playback.
* **Very small RAM usage:** Uses roughly 1.8 MB of RAM while the DAC is plugged in, and drops to roughly 0.12 MB (0.0% CPU) when unplugged.
* **No leftover processes:** The loop waits for the current audio stream to close before looping again and runs `killall` on unplug, so duplicate processes do not stack up.

---

## Troubleshooting

<details>
<summary><strong>Click to view common fixes and checks</strong></summary>

* **Verify the background script is running:**
  Run `(ps -ef 2>/dev/null || ps) | grep -E "arecord|aplay|auto-dac" | grep -v grep` in SSH. When the DAC is plugged in, you should see 1 `auto-dac.sh`, 1 `arecord`, and 1 `aplay` process.
* **After editing `/home/root/auto-dac.sh` or `/var/lib/webosbrew/auto-dac.conf`:**
  Always run `/var/lib/webosbrew/init.d/99-autodac` (or reboot the TV) so your edits take effect.
* **No sound after waking TV from Quick Start+ standby:**
  Unplug the USB DAC for 4 seconds and plug it back in so the loop restarts cleanly. Turning Quick Start+ off in TV Settings prevents standby resume issues (wait 60 seconds after turning the TV on before powering it off again so you do not trigger Homebrew Channel's Failsafe Mode).
* **Hearing pops, clicks, or seeing `underrun!!!` errors:**
  Increase `BUFFER_SIZE="2048"` to `BUFFER_SIZE="4096"` in `/var/lib/webosbrew/auto-dac.conf` (or change it in `/home/root/auto-dac.sh`) and re-run `/var/lib/webosbrew/init.d/99-autodac`.
* **Studio USB audio interface flickers or disconnects:**
  LG TV USB 2.0 ports are rated for `5V / 500mA` maximum. If a power hungry studio interface draws more than 500mA, plug in its external power adapter or connect it through a powered USB hub. Or <sub>*(If you're courageous enough, solder USB ports)*</sub>
* **Want only external speakers with zero TV speaker sound:**
  Lower the TV remote volume to `0` (avoids the on screen mute icon), or switch TV Sound Out to Optical Out Device (with Digital Sound Output set to PCM, not Pass Through). Because `hw:0,13` is tapped before TV volume control, your external speakers will keep playing normally.
* **USB to Optical combo adapter plays from 3.5mm instead of Optical:**
  Check `aplay -l`. If the optical output is listed as `device 1` instead of `device 0`, change `DAC_DEV="0"` to `DAC_DEV="1"` in `/var/lib/webosbrew/auto-dac.conf` (or change it in `/home/root/auto-dac.sh`) and re-run `/var/lib/webosbrew/init.d/99-autodac`.

</details>

---

## [Uninstall](https://youtu.be/xMHJGd3wwZk)

To stop playback and delete the startup script completely, run:

```bash
rm -f /var/lib/webosbrew/init.d/99-autodac /home/root/auto-dac.sh /var/lib/webosbrew/auto-dac.conf && killall auto-dac.sh arecord aplay >/dev/null 2>&1
```

[↑ Back to top](#webos-usb-dac-audio)

---

## Credits

* **[nickvsnetworking/webos-audiostream-remote](https://github.com/nickvsnetworking/webos-audiostream-remote)** for documenting the `hw:0,13` (`MARS CAPTURE_TEST`) internal ALSA audio capture device on LG webOS TVs.
* **[`@shanewastaken` (Issue #2)](https://github.com/Quadry92/webos-usb-dac-audio/issues/2)** for testing and confirming LG OLED C6 (`o26` / `lg115x`) support, checking 24 bit (`S32_LE`) capture, and sharing the capture device scan loop.
* **[webosbrew / OpenLGTV Community](https://github.com/webosbrew/webos-homebrew-channel)** for the Homebrew Channel, `init.d` startup hooks, and [Dev Manager](https://github.com/webosbrew/dev-manager-desktop).
* **[throwaway96/webos-kernel-drivers](https://github.com/throwaway96/webos-kernel-drivers)** for LG webOS SoC and `init.d` documentation.
* **[Slada](https://tv.slada.sk/guides/rooting-guide)** for the webOS rooting guide.
* **AI Assistance** for help with hotplug script structure and documentation formatting (Argon 4 High / Gemini).
