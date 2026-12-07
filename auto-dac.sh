#!/bin/sh
trap '' HUP

DAC_ID="auto"
DAC_DEV="0"
CAPTURE_DEV="hw:0,13"
BUFFER_SIZE="2048"
FORMAT="S16_LE"
STREAM_TYPE="raw"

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
    if [ "${STREAM_TYPE}" = "raw" ]; then
      arecord -q -D "${CAPTURE_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
        aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
    else
      arecord -q -D "${CAPTURE_DEV}" -t wav -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
        aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
    fi
    killall arecord aplay >/dev/null 2>&1
  fi
  sleep 3
done
