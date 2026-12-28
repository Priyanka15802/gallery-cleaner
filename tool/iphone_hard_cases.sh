# shellcheck shell=bash
# Makes life hard for a scan in the iPhone simulator: turning, leaving the app,
# closing it, full storage and no permission. A part of iphone_on_simulator.sh,
# which sets $phone, $id and $out and has put the gallery there.

hard_fail() {
  echo "::error::$1"
  tail -20 "$out/hard.txt" || true
  tail -20 "$out/hard.console.txt" || true
  exit 1
}

# wait_for_line <seconds> <pattern>
wait_for_line() {
  local end=$((SECONDS + $1))
  until grep -qE "$2" "$out/hard.txt"; do
    [ "$SECONDS" -lt "$end" ] || hard_fail "Waited in vain for: $2"
    sleep 1
  done
}

first_done() { grep -E '^(copies|reading) ' "$out/hard.txt" | head -1 | cut -d' ' -f2; }
last_done() { grep -E '^reading ' "$out/hard.txt" | tail -1 | cut -d' ' -f2; }
is_open() { xcrun simctl spawn "$phone" launchctl list | grep "$id" | grep -qE '^[0-9]+'; }

# Images that this scan will not open any more. Closing the app costs the open ones a
# try, so only these count.
given_up() {
  sqlite3 "$1/engine/scan.db" 'SELECT count(*) FROM images WHERE finished = 0 AND tries >= 3'
}

# Opens the app anew. It scans at once.
open_hard() {
  : >"$out/hard.txt"
  SIMCTL_CHILD_LAB_RUN=hard SIMCTL_CHILD_LAB_OUT="$out" \
    xcrun simctl launch --terminate-running-process "$phone" "$id" >"$out/hard.console.txt" 2>&1
  wait_for_line 180 '^start '
}
close_hard() { xcrun simctl terminate "$phone" "$id" || true; }

# At least 16 more images than when it was opened.
read_some() {
  local end=$((SECONDS + 900)) first
  wait_for_line 300 '^(reading|ended) '
  grep -q '^reading ' "$out/hard.txt" || hard_fail "Nothing was left to read."
  first="$(first_done)"
  until [ "$(last_done)" -ge $((first + 16)) ]; do
    [ "$SECONDS" -lt "$end" ] || hard_fail "The scan does not go on."
    sleep 1
  done
}

# goes_on <done before>
goes_on() {
  wait_for_line 300 '^copies '
  echo "It had read $1, and went on from $(first_done)"
  [ "$(first_done)" -ge $(($1 - 16)) ] || hard_fail "It started again from the beginning."
}

hard_cases() {
  set -e
  # The scan of all images leaves nothing to read, and these cases need a scan
  # that is still at work.
  run fresh 180
  ui testTurningAndLeaving
  grep "after turning" "$out/testTurningAndLeaving.txt" || true

  echo "== Closed halfway"
  open_hard
  read_some
  close_hard
  local before
  before="$(last_done)"
  open_hard
  goes_on "$before"
  close_hard

  echo "== Without the screen"
  local data folder small db
  data="$(xcrun simctl get_app_container "$phone" "$id" data)"
  folder="$data/Library/Application Support/engine"
  db="$folder/scan.db"
  before="$(sqlite3 "$db" 'SELECT count(*) FROM images WHERE finished = 1')"
  run closed 400
  close_hard
  local after
  after="$(sqlite3 "$db" 'SELECT count(*) FROM images WHERE finished = 1')"
  echo "It had read $before, and $after without the screen"
  [ "$after" -gt "$before" ] || hard_fail "Nothing was read without the screen."

  echo "== Full storage"
  # The simulator uses the Mac's own disk, so the engine's folder moves to a small one.
  small="$(mktemp -d)"
  hdiutil create -size 40m -fs HFS+ -volname hard "$out/../hard.dmg" >/dev/null
  hdiutil attach -nobrowse -mountpoint "$small" "$out/../hard.dmg" >/dev/null
  cp -Rp "$folder/" "$small/engine"
  mv "$folder" "$folder.away"
  ln -s "$small/engine" "$folder"
  local given_up
  given_up="$(given_up "$small")"
  open_hard
  read_some
  dd if=/dev/zero of="$small/fill" bs=1m 2>/dev/null || true
  dd if=/dev/zero of="$small/fill2" bs=512 2>/dev/null || true
  df -k "$small"
  wait_for_line 300 '^ended failed'
  is_open || hard_fail "The app stopped on a full phone."
  before="$(last_done)"
  for _ in 1 2 3 4; do
    open_hard
    wait_for_line 300 '^ended '
    grep '^ended' "$out/hard.txt"
    grep -qE '^ended failed, [1-9]' "$out/hard.txt" || hard_fail "What was found cannot be seen."
  done
  is_open || hard_fail "The app stopped on a full phone."
  rm "$small/fill" "$small/fill2"
  open_hard
  goes_on "$before"
  read_some
  close_hard
  sqlite3 "$small/engine/scan.db" \
    'SELECT finished, tries, count(*) FROM images GROUP BY finished, tries'
  [ "$(given_up "$small")" -le "$given_up" ] ||
    hard_fail "The full phone has used up an image's tries."

  echo "== The permission is taken away"
  xcrun simctl privacy "$phone" revoke photos "$id"
  open_hard
  if grep -q 'access full' "$out/hard.txt"; then
    echo "::warning::This simulator did not take the permission away, so that was not tried."
  else
    head -1 "$out/hard.txt"
    wait_for_line 120 '^ended '
    grep '^ended' "$out/hard.txt"
    grep -qE '^ended failed, [1-9]' "$out/hard.txt" || hard_fail "What was found is gone."
    is_open || hard_fail "The app stopped without the permission."
  fi
  close_hard
  rm "$folder"
  mv "$folder.away" "$folder"
  hdiutil detach -force "$small" >/dev/null || true
  if grep -q '^error' "$out/hard.txt"; then hard_fail "The engine threw an error."; fi
  echo "Good: every hard case in the simulator."
}

# What an iPhone counts against an app, now and at most, in megabytes.
memory() {
  local pid
  pid="$(xcrun simctl spawn "$phone" launchctl list | grep "$id" | cut -f1)"
  sudo footprint -p "$pid" 2>/dev/null | grep -E 'phys_footprint' | tr -s ' \n' ' ' ||
    echo "$(($(ps -o rss= -p "$pid") / 1024)) MB resident"
}

# until_said <seconds> <pattern>: says once a minute how far it is.
until_said() {
  local start=$SECONDS next=$SECONDS
  until grep -qE "$2" "$out/hard.txt"; do
    [ $((SECONDS - start)) -lt "$1" ] || hard_fail "Waited in vain for: $2"
    is_open || hard_fail "The app stopped."
    if [ "$SECONDS" -ge "$next" ]; then
      echo "$((SECONDS - start)) s: $(tail -1 "$out/hard.txt"), $(memory)"
      next=$((SECONDS + 60))
    fi
    sleep 1
  done
  echo "$((SECONDS - start)) s: $(grep -E "$2" "$out/hard.txt" | head -1), $(memory)"
}

# Listing them, reading for some minutes, going on after closing, and the end of a
# search. Reading them all would take a simulator more than a day, so the script
# writes into the app's database that nearly all have been read.
many_images() {
  set -e
  local count=50000 data db before
  mkdir -p "$out/many"
  python3 tool/many_images.py "$out/../many.tar" "$count"
  tar -xf "$out/../many.tar" -C "$out/many"
  run fill 3600
  rm -r "$out/many"
  xcrun simctl terminate "$phone" "$id" || true

  echo "== The first search of $count images"
  open_hard
  until_said 3000 '^copies '
  until_said 900 '^reading '
  before="$(first_done)"
  sleep 240
  is_open || hard_fail "The app stopped while reading."
  echo "It read from $before to $(last_done) in 240 s, $(memory)"
  [ "$(last_done)" -gt "$before" ] || hard_fail "The search does not go on."
  grep -E '^(space|first shelf) ' "$out/hard.txt" || true
  close_hard

  echo "== Opened again"
  before="$(last_done)"
  open_hard
  # Asking for every name again took ten minutes.
  until_said 300 '^copies '
  goes_on "$before"
  close_hard

  echo "== The end of the search"
  data="$(xcrun simctl get_app_container "$phone" "$id" data)"
  db="$data/Library/Application Support/engine/scan.db"
  python3 - "$db" <<'PY'
import random, sqlite3, sys, zlib
draw = random.Random(3)
db = sqlite3.connect(sys.argv[1])
left = "SELECT id FROM images WHERE finished = 0 ORDER BY added_at DESC LIMIT 40"
rows = [row[0] for row in db.execute(f"SELECT id FROM images WHERE finished = 0 AND id NOT IN ({left})")]
colours = len(zlib.decompress(db.execute("SELECT colours FROM prints LIMIT 1").fetchone()[0]))
db.executemany(
    "INSERT OR REPLACE INTO prints (id, hash, colours, aspect_ratio) VALUES (?, ?, ?, 1)",
    ((id, draw.getrandbits(64) - 2**63, zlib.compress(draw.randbytes(colours))) for id in rows))
db.execute(f"UPDATE images SET finished = 1, content_key = id WHERE finished = 0 AND id NOT IN ({left})")
db.commit()
print(len(rows), "are now counted as read")
PY
  open_hard
  until_said 3600 '^ended '
  grep -E '^(times|space|ended|error)' "$out/hard.txt" || true
  grep -q '^ended done' "$out/hard.txt" || hard_fail "The search did not end."
  grep -qE "^done ([0-9]+) of \1$" "$out/hard.txt" || hard_fail "Not every image was counted."
  is_open || hard_fail "The app stopped at the end."
  close_hard
  echo "Good: $count images in the simulator."
}
