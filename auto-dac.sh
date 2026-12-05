#!/bin/sh
trap '' HUP
DAC_ID="AudiocularAura"
DAC_DEV="0"
CAPTURE_DEV="hw:0,13"
BUFFER_SIZE="2048"
FORMAT="S16_LE"
STREAM_TYPE="raw"

DAC_ID=$(printf '%s' "${DAC_ID}" | tr -d ' \t\r\n')

while true; do
  if [ -n "${DAC_ID}" ] && [ -e "/proc/asound/${DAC_ID}" ]; then
    killall arecord aplay >/dev/null 2>&1
    if [ "${STREAM_TYPE}" = "raw" ]; then
      arecord -q -D "${CAPTURE_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
        aplay -q -D "plughw:${DAC_ID},${DAC_DEV}" -t raw -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
    else
      arecord -q -D "${CAPTURE_DEV}" -t wav -f "${FORMAT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
        aplay -q -D "plughw:${DAC_ID},${DAC_DEV}" --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1
    fi
    killall arecord aplay >/dev/null 2>&1
  fi
  sleep 3
done
