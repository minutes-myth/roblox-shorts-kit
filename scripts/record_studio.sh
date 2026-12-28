#!/usr/bin/env bash
# Record the Studio play viewport SHARP: rotate the non-primary monitor to portrait, fill it with the Studio window, capture the
# window with Windows ffmpeg (gfxcapture, 60 fps, no length cap), then ALWAYS restore landscape (trap).
# The take lands in outbox/raw/.
# Usage: bash scripts/record_studio.sh <seconds> <out-name.mp4>
# Start Play in Studio first. The take is cut out later by crop_take.py, at its magenta card.
set -uo pipefail
DUR=${1:?seconds}; OUT=${2:?out.mp4}
TITLE=${TITLE:-Roblox Studio}   # part of the window title; with two Studio windows open: TITLE="my place"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS=$(wslpath -w "$REPO/scripts/windows")   # win.ps1 + display.ps1, kept in the repo
FF=$(python3 "$REPO/scripts/pc.py" ffmpeg) || exit 1   # Windows ffmpeg with gfxcapture; FFMPEG_WIN overrides
PS="powershell.exe -NoProfile -ExecutionPolicy Bypass -File"
mkdir -p "$REPO/outbox/raw"
OUTW=$(wslpath -w "$REPO/outbox/raw/$OUT")
read -r DEV OX OY < <(powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; \$s = [System.Windows.Forms.Screen]::AllScreens | ? { -not \$_.Primary } | select -First 1; \$s.DeviceName + ' ' + \$s.Bounds.X + ' ' + \$s.Bounds.Y" | tr -d '\r')
[ -n "${DEV:-}" ] || { echo "no second monitor: connect one (it is turned to portrait for the take)"; exit 1; }
echo "recording monitor: $DEV at $OX,$OY"
# remember the monitor's own resolution (restore exactly what was set before rotating)
read -r _D ORIG _O < <($PS "$TOOLS\\display.ps1" -mode show -dev "$DEV" | tr -d '\r')
OW=${ORIG%x*}; OH=${ORIG#*x}; OW=${OW:-1920}; OH=${OH:-1080}
echo "original resolution: ${OW}x${OH}"
SETRES=$(wslpath -w "$REPO/scripts/setres.ps1")
restore() {
  $PS "$SETRES" -dev "$DEV" -w "$OW" -h "$OH" >/dev/null 2>&1 || $PS "$TOOLS\\display.ps1" -mode landscape -dev "$DEV" >/dev/null 2>&1 || true
  sleep 3
  read -r LX LY < <(powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; \$s = [System.Windows.Forms.Screen]::AllScreens | ? { \$_.DeviceName -eq '$DEV' } | select -First 1; [string]\$s.Bounds.X + ' ' + [string]\$s.Bounds.Y" | tr -d '\r')
  $PS "$TOOLS\\win.ps1" -match "$TITLE" -w 1920 -h 1040 -x "${LX:-$OX}" -y "${LY:-$OY}" -focus >/dev/null 2>&1 || true
  echo "restored landscape"
}
trap restore EXIT
# encoder: the graphics card's own (scripts/pc.py picks amf, nvenc or qsv) so the capture does not steal CPU from Studio (software x264 halved Studio to ~30 fps); ENC=x264 to override
FPS=60; PIX=yuv420p; ENC=${ENC:-$(python3 "$REPO/scripts/pc.py" encoder)}; echo "encoder: $ENC"
if [ "$ENC" = "still" ]; then VENC="-c:v libx264rgb -preset ultrafast -crf 0"; FPS=5; PIX=rgb24   # lossless, for thumbnails (poster_shot.sh)
elif [ "$ENC" = "x264" ]; then VENC="-c:v libx264 -preset veryfast -crf 17"
elif [ "$ENC" = "nvenc" ]; then VENC="-c:v h264_nvenc -preset p4 -rc constqp -qp 17"
elif [ "$ENC" = "qsv" ]; then VENC="-c:v h264_qsv -preset veryfast -global_quality 17"
else VENC="-c:v h264_amf -quality speed -rc cqp -qp_i 17 -qp_p 17"; fi
SETPORT=$(wslpath -w "$REPO/scripts/setportrait.ps1")
# portrait resolution: fewer pixels = more frames per second in Studio; override with PORT_W / PORT_H
$PS "$SETPORT" -dev "$DEV" -w "${PORT_W:-1080}" -h "${PORT_H:-1920}" -orient 1
sleep 5
read -r PX PY PW PH < <(powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; \$s = [System.Windows.Forms.Screen]::AllScreens | ? { \$_.DeviceName -eq '$DEV' } | select -First 1; [string]\$s.Bounds.X + ' ' + [string]\$s.Bounds.Y + ' ' + [string]\$s.Bounds.Width + ' ' + [string]\$s.Bounds.Height" | tr -d '\r')
echo "portrait monitor at $PX,$PY size ${PW}x${PH}"
$PS "$TOOLS\\win.ps1" -match "$TITLE" -w "$PW" -h "$PH" -x "$PX" -y "$PY" -focus
sleep 4
"$FF" -hide_banner -loglevel error -y -f lavfi \
  -i "gfxcapture=window_title=$TITLE:capture_cursor=0:max_framerate=60,hwdownload,format=bgra,crop=trunc(iw/2)*2:trunc(ih/2)*2" \
  -t "$DUR" -r $FPS $VENC -pix_fmt $PIX "$OUTW"
ls -la "$REPO/outbox/raw/$OUT"
