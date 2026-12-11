---
title: Audio Engineering & FAQ
layout: default
nav_order: 2
permalink: /architecture/
description: "Engineering notes and verified primary sources behind proper 0 dBFS line-level gain staging (Analog Devices MT-001), broadcast lip-sync math (ITU-R BT.1359-1), zero webOS config edits, 48 kHz rate testing, and troubleshooting."
---

# Audio Engineering, Sync & FAQ
{: .no_toc }

## On This Page
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Fixed 0 dBFS Line-Level Output & Gain Staging

People often ask why the TV remote doesn't control the USB DAC's volume here. In proper Hi-Fi and studio monitoring rigs, fixed full-scale digital output is actually the cleaner signal path.

Every **6.02 dB** of digital volume attenuation performed in software gives up **1 full bit of dynamic range** before the signal reaches your DAC, following the quantization SNR formula (`SNR = 6.02N + 1.76 dB`) documented in [Analog Devices MT-001](https://www.analog.com/media/en/training-seminars/tutorials/MT-001.pdf). Drop software volume way down at night and you push quiet movie dialogue straight toward the quantization noise floor.

Tapping `hw:0,13` before the TV's volume stage handles proper gain staging by feeding your external DAC or amplifier an unattenuated **fixed 0 dBFS (100%) digital line-level LPCM signal** at 48 kHz, free of lossy Bluetooth compression. Your external amp, active speaker knob, or DAC hardware volume stage controls listening level while preserving maximum signal-to-noise ratio (SNR) and full dynamic range. Routing directly through ALSA [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html) also gives you explicit 16-bit (`S16_LE`) or **24-bit padded (`S32_LE`)** raw PCM across both UAC1 and UAC2 devices without relying on LG's headset profile layer.

## Lip-Sync Math & Zero-Echo Dual Speakers

On paper, people sometimes assume piping ALSA audio will cause noticeable lip-sync lag or speaker echo. Both broadcast standards and physical TV testing put that to rest.

At 48 kHz, `--buffer-size=2048` holds **42.67 ms per side**. Under **[Recommendation ITU-R BT.1359-1](https://www.itu.int/rec/R-REC-BT.1359-1-199811-I/en)** (the International Telecommunication Union standard for broadcast sound and picture timing), human viewers do not detect audio lagging picture until roughly **125 ms** (`-125 ms` detectability, `-185 ms` acceptability). That keeps a `2048` buffer comfortably inside the undetectable window for movies, DRM streaming apps, and PS5 HDMI gameplay.

And why is there zero echo when internal TV speakers and external USB speakers play together? Modern 4K LG TVs already delay their own internal speakers (~30 to 50 ms) to line up with 4K video processing. Grabbing pre-DSP audio at `hw:0,13` with a `2048` buffer lands right alongside that built-in speaker delay. On physical hardware testing (including TV speaker volume at 22 with external tower speakers at 7), there is **zero echo**, creating a wider, more immersive soundstage with dialogue anchored to the screen.

## Why 48 kHz & Why `-t raw`

HDMI tone sweeps run on an LG OLED C6 (`o26`, [Issue #2](https://github.com/Quadry92/webos-usb-dac-audio/issues/2)) sent 20 kHz and 30 kHz test tones at 96 kHz into the TV. The capture aliased 30 kHz down to 18 kHz (`48 - 30`) and mirrored 20 kHz at 28 kHz (`48 - 20`), confirming the TV's internal audio pipeline runs natively at **48 kHz**. Bit inspection of `S32_LE` on `o26` also confirmed 24 active bits padded to 32. Capturing at `48000` Hz matches the TV's true internal rate cleanly.

Passing `-t raw` explicitly on both `arecord` and `aplay` fixes a real ALSA ceiling too. In upstream [`alsa-utils` (`aplay/aplay.c`)](https://github.com/alsa-project/alsa-utils/blob/master/aplay/aplay.c), standard WAV capture hard-caps at `2147483648LL` bytes (2 GiB, about 3 hours and 6 minutes at 16-bit 48 kHz stereo), forcing a brief restart mid-marathon. Raw mode moves that cap to `LLONG_MAX`, so playback runs nonstop.

## Why Staying Out of webOS System Configs Matters

LG's internal [`com.webos.service.config`](https://www.webosose.org/docs/reference/ls2-api/com-webos-service-config/) service manages product-specific hardware settings (documented by webOS Open Source Edition for factory test configuration), and LG's [`com.webos.service.audio`](https://www.webosose.org/docs/reference/ls2-api/com-webos-service-audio/) Sound Out layer routes USB audio exclusively to a single output while disabling LG sound modes and EQ (and only exists on newer webOS 22+ branches).

Staying strictly inside an isolated POSIX user-space script (`/home/root/auto-dac.sh` + `/var/lib/webosbrew/init.d/99-autodac`) skips all of those trade-offs. Zero system files touched. It never mutates `com.webos.service.config`, never patches `audiod`, and never modifies read-only firmware partitions, so firmware updates have zero modified config keys to clash with.

What does that tiny daemon actually cost in runtime resources? Almost nothing. When no USB DAC is plugged in, `arecord` and `aplay` don't run at all. The loop sleeps (`sleep 3`) at **~0.12 MB RAM and 0.0% CPU**. Once a DAC connects, the loop blocks synchronously on the pipe (zero polling wakeups during playback) using **~1.8 MB RAM** out of 1.5 GB+ (~0.1%). Only ~1 KB sits on disk for the two scripts, while live audio moves purely through two 8 KB ALSA ring buffers (16 KB each for `S32_LE`) and an in-RAM kernel pipe with zero ongoing flash writes. OpenLGTV / [`webosbrew`](https://github.com/webosbrew/webos-homebrew-channel) devs on Discord also looked over `auto-dac.sh` and the uninstall script to verify clean `init.d` startup and removal.

---

## Troubleshooting

### Checking if the daemon is active
Run `(ps -ef 2>/dev/null || ps) | grep -E "arecord|aplay|auto-dac" | grep -v grep` in SSH. When your DAC is plugged in, you should see 1 `auto-dac.sh`, 1 `arecord`, and 1 `aplay`.

### Applying edits to `auto-dac.conf` or `auto-dac.sh`
After changing any setting, always run `/var/lib/webosbrew/init.d/99-autodac` (or reboot the TV) so the new config loads.

### No sound after waking from Quick Start+ standby
Unplug the USB DAC for 4 seconds and plug it back in so the loop restarts cleanly. Turning **Quick Start+** off in TV Settings prevents standby resume glitches (just wait 60 seconds after booting before powering off so Homebrew Channel's Failsafe Mode isn't triggered).

### Audio pops, USB-to-Optical subdevices, and studio interface power
If you hear pops or see `underrun!!!`, bump `BUFFER_SIZE="4096"` in `/var/lib/webosbrew/auto-dac.conf` and restart `99-autodac`. If a USB-to-Optical combo adapter lists Optical as `device 1` in `aplay -l`, set `DAC_DEV="1"` in `auto-dac.conf`. And for power-hungry studio interfaces, remember [LG officially rates TV USB 2.0 ports at 5V / 500mA maximum](https://www.lg.com/us/support/help-library/lg-tv-how-to-view-content-on-a-usb-device--20153118824024), so use an external 5V adapter or an AC-powered USB hub.

### Headphones on a buttonless USB dongle
Check `amixer -c <CardID> scontrols` before putting sensitive IEMs on. Keep in mind USB hardware mixer levels reset on unplug or reboot unless you apply `amixer` inside `auto-dac.sh` before `arecord`.
