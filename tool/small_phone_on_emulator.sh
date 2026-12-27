#!/usr/bin/env bash
# Searches 10,000 images on a connected emulator with little memory. Says whether the phone
# ended the app, whether the search then went on from where it was, how much memory was used, when
# the first shelf was there and how smoothly a shelf scrolls meanwhile. Uses a release build of
# engine_lab that was made with `-P searchBehind=true`. It deletes the app's data, so it refuses
# to run on a real phone. Needs an emulator image that allows root, and Pillow for drawing.
# Usage: small_phone_on_emulator.sh <engine_lab.apk> open    with the app in front
#        small_phone_on_emulator.sh <engine_lab.apk> behind  behind three other apps
# TINY=1 adds images that are too small for the models. With two processors ML Kit needs 3 s to
# read an image instead of 0.15 s, and larger ones would take a whole day.
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
part="${2:?open or behind}"
app=app.shuddhify.engine_lab
data="/data/user/0/$app"
out="out/small"
log="$out/run.txt"
count="${COUNT:-10000}"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

ends() { grep -aE "lowmemorykiller|lmkd|am_kill|am_proc_died|am_low_memory|Killing .*engine_lab" "$1" | grep -a "$app\|lowmemory" || true; }
fail() {
  echo "::error::$1"
  adb logcat -b all -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/screen.png" || true
  ends "$out/logcat.txt" | tail -20 | cut -c1-250
  grep -aE "HARD_RUN|FATAL|F DEBUG|ANR in| E flutter" "$out/logcat.txt" | tail -40 | cut -c1-300 || true
  exit 1
}
wait_for() {
  local what="$1" end=$((SECONDS + $2))
  shift 2
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || fail "Waited in vain: $what."
    sleep 2
  done
}
# shellcheck source=tool/press.sh
source tool/press.sh

# What the app has said since it was last opened.
said() {
  adb logcat -d -s flutter 2>/dev/null | tr -d '\r' | sed -n 's/.*HARD_RUN //p' \
    | awk '/^start / { text = "" } { text = text $0 "\n" } END { printf "%s", text }' >"$log" || true
}
has_said() { said && grep -aqE "$1" "$log"; }
is_new_run() { said && grep -qE '^start ' "$log" && [ "$(head -1 "$log")" != "$last_run" ]; }
# Only once the app has made it: otherwise root would make an empty one that the app can't open.
db() { adb shell "[ -f $data/no_backup/scan.db ] && sqlite3 $data/no_backup/scan.db '$1'" 2>/dev/null | tr -d '\r'; }
# Asks again while the app is just writing.
count_now() {
  local now=""
  until [ -n "$now" ]; do now="$(db 'SELECT count(*) FROM images WHERE finished = 1' || true)"; done
  echo "$now"
}
pid_now() { adb shell pidof "$app" | tr -d '\r' || true; }
in_mb() { echo "$((${1:-0} / 1024))"; }
of_phone() { adb shell cat /proc/meminfo | tr -d '\r' | awk -v what="$1:" '$1 == what { print $2 }'; }
open_app() {
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  wait_for "the app to open" 120 is_new_run
  last_run="$(head -1 "$log")"
  pid="$(pid_now)"
}

adb install -r "$apk" >/dev/null
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
last_run=""
adb shell dumpsys battery unplug
echo "The phone: Android $(adb shell getprop ro.build.version.release | tr -d '\r')," \
  "$(in_mb "$(of_phone MemTotal)") MB, $(adb shell nproc | tr -d '\r') processors," \
  "low memory device: $(adb shell getprop ro.config.low_ram | tr -d '\r')"

drawn="$(($(wc -l <testdata/labels.csv) - 1))"
more="/sdcard/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
"${PYTHON:-python3}" - "$out/more.tar" $((count - drawn)) "${TINY:-0}" <<'PY'
import io, random, sys, tarfile
from PIL import Image
draw = random.Random(7)
side = (24, 18) if sys.argv[3] == "1" else (640, 480)
with tarfile.open(sys.argv[1], "w") as tar:
    for i in range(int(sys.argv[2])):
        # Soft colours without a word.
        small = Image.frombytes("RGB", (8, 6), draw.randbytes(144))
        data = io.BytesIO()
        small.resize(side, Image.BICUBIC).save(data, "JPEG", quality=60)
        file = tarfile.TarInfo(f"IMG-20200101-WA{i:05}.jpg")
        file.size, file.mode, file.uid, file.gid = data.tell(), 0o664, 1023, 1023
        data.seek(0)
        tar.addfile(file, data)
PY
copy() { adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1; }
listed() {
  local now
  now="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$now" -ge "$count" ]
}
wait_for "copying the images" 300 copy
adb shell mkdir -p "'$more'"
adb push "$out/more.tar" /data/local/tmp/more.tar | tail -1
rm "$out/more.tar"
adb shell "cd '${more/\/sdcard//data/media/0}' && tar -xf /data/local/tmp/more.tar && rm /data/local/tmp/more.tar && restorecon -R ."
list_images
wait_for "the phone to list them" 900 listed

owner="$(adb shell stat -c %u "$data" | tr -d '\r')"
adb shell "mkdir -p $data/files; echo behind shelf > $data/files/hard-run.txt; chown -R $owner:$owner $data/files; restorecon -R $data/files"
adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
  || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS 2>/dev/null || true

# Large ones that a person has too. Which of them there are depends on the emulator's image.
others=()
for one in com.android.chrome com.google.android.youtube com.google.android.apps.maps \
  com.google.android.apps.photos com.google.android.googlequicksearchbox com.android.settings \
  com.google.android.gm; do
  if [ "${#others[@]}" -lt 3 ] && adb shell pm path "$one" >/dev/null 2>&1; then others+=("$one"); fi
done
turn=0
next_app() {
  adb shell monkey -p "${others[$((turn++ % 3))]}" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
  sleep 4
  adb shell input swipe 300 900 300 300 300 || true
}
has_shelf() { has_said '^first shelf'; }

echo "== $count images, $part"
start=$SECONDS
open_app
wait_for "the first shelf" 900 has_shelf
grep -a '^first shelf' "$log"
if [ "$part" = behind ]; then
  echo "In front of it: ${others[*]}"
  next_app
fi
ended=0 by_hand=0 most=0 most_pss=0 least=99999999 next=$SECONDS before="$(count_now)" moved=$SECONDS scrolled=0 told=0
while ! has_said '^ended '; do
  now="$(count_now)"
  if [ "$now" != "$before" ]; then moved=$SECONDS; fi
  [ "$now" -ge "$before" ] || fail "Images were forgotten: $before, now $now."
  before="$now"
  [ $((SECONDS - moved)) -lt 420 ] || fail "The search stands still at $now of $count."
  [ $((SECONDS - start)) -lt "${LIMIT:-8400}" ] || fail "The search did not end: $now of $count."
  if [ "$by_hand" = 0 ] && [ "$now" -ge 400 ]; then
    # As a phone without memory does it. The app hears nothing before.
    adb shell kill -9 "$pid"
    by_hand=1 ended=-1
    echo "$((SECONDS - start)) s: this test ends the app at $now of $count"
    sleep 3
  fi
  if [ "$(pid_now)" != "$pid" ]; then
    ended=$((ended + 1))
    [ "$ended" = 0 ] || echo "$((SECONDS - start)) s: THE PHONE HAS ENDED THE APP at $now of $count"
    adb logcat -b all -d >"$out/ended-$ended.txt"
    ends "$out/ended-$ended.txt" | tail -8 | cut -c1-250
    adb shell dumpsys activity exit-info "$app" | grep -m3 -E "reason=|description=" || true
    if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/ended-$ended.txt" | grep -aq "$app"; then
      fail "The app crashed."
    fi
    [ "$ended" -lt 30 ] || fail "The phone ends the app again and again."
    # The person opens it again.
    open_app
    again="$(count_now)"
    [ "$again" -ge "$now" ] || fail "It did not go on from where it was."
    echo "Opened again, it goes on at $again"
    told=0
    if [ "$part" = behind ]; then next_app; fi
  fi
  if [ "$SECONDS" -ge "$next" ]; then
    # Anonymous memory and swap, as Google Play counts it, then all of it as Android does.
    used="$(adb shell cat "/proc/$pid/status" 2>/dev/null | tr -d '\r' | awk '/^(RssAnon|VmSwap):/ { sum += $2 } END { print sum + 0 }')"
    pss="$(adb shell dumpsys meminfo "$app" | grep -oE 'TOTAL PSS: +[0-9]+' | grep -oE '[0-9]+' || echo 0)"
    free="$(of_phone MemAvailable)"
    [ "$used" -le "$most" ] || most="$used"
    [ "$pss" -le "$most_pss" ] || most_pss="$pss"
    [ "$free" -ge "$least" ] || least="$free"
    echo "$((SECONDS - start)) s: $now of $count, $(in_mb "$used") MB, PSS $(in_mb "$pss") MB, free $(in_mb "$free") MB"
    next=$((SECONDS + 120))
    said
    grep -aE '^(shelf|times)' "$log" | tail -n +$((told + 1)) || true
    told="$(grep -acE '^(shelf|times)' "$log" || true)"
    if [ "$part" = open ]; then
      # Some while words are read, some later.
      if [ "$scrolled" -lt 4 ]; then adb shell input tap 300 60 && scrolled=$((scrolled + 1)); fi
    fi
  fi
  if [ "$part" = behind ]; then next_app; fi
  sleep 10
done
took=$((SECONDS - start))
said
grep -aE '^(shelf|times|ended)' "$log" | tail -n +$((told + 1))
has_said '^ended done' || fail "The search did not end as done."
[ "$(count_now)" = "$count" ] || fail "Not every image was read: $(count_now) of $count."
[ "$(db 'SELECT count(*) FROM images')" = "$count" ] || fail "Not every image is on the list."
adb logcat -b all -d >"$out/logcat.txt"
if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat.txt" | grep -aq "$app"; then
  fail "The app crashed."
fi
echo "EMULATOR, NOT A PHONE. All $count read in $took s, $((count * 60 / took)) a minute." \
  "The phone ended the app $ended times. At most $(in_mb "$most") MB in use and swapped," \
  "PSS $(in_mb "$most_pss") MB. The phone had at least $(in_mb "$least") MB left."
