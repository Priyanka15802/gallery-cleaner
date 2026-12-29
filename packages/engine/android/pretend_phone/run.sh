#!/usr/bin/env bash
# Runs PretendPhoneTest.kt with the engine's own Kotlin on a pretend phone, on any computer
# with Java 17 or later and Flutter. No Android SDK, no emulator, about a minute.
# The libraries come from Maven Central and stay in a folder outside the repository.
#
#   bash packages/engine/android/pretend_phone/run.sh
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
engine="$here/../src/main/kotlin/app/shuddhify/engine"
jars="${PRETEND_PHONE_JARS:-$HOME/.cache/pretend_phone}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
mkdir -p "$jars"

get() {
  local file="$jars/$(basename "$1")"
  [ -s "$file" ] && return
  # Maven Central refuses a machine that asks for many files, so Google's copy of it comes first.
  for source in https://maven-central.storage-download.googleapis.com/maven2 https://repo1.maven.org/maven2; do
    if curl -sSfL --retry 4 --retry-delay 5 -o "$file.part" "$source/$1"; then
      mv "$file.part" "$file"
      return
    fi
  done
  echo "Could not fetch $1." >&2
  return 1
}
kotlin=2.2.0
coroutines=1.10.2
for name in kotlin-compiler-embeddable kotlin-stdlib kotlin-script-runtime kotlin-daemon-embeddable; do
  get "org/jetbrains/kotlin/$name/$kotlin/$name-$kotlin.jar"
done
get org/jetbrains/kotlin/kotlin-reflect/1.6.10/kotlin-reflect-1.6.10.jar
get org/jetbrains/intellij/deps/trove4j/1.0.20200330/trove4j-1.0.20200330.jar
get org/jetbrains/annotations/23.0.0/annotations-23.0.0.jar
for name in core test; do
  get "org/jetbrains/kotlinx/kotlinx-coroutines-$name-jvm/$coroutines/kotlinx-coroutines-$name-jvm-$coroutines.jar"
done
get junit/junit/4.13.2/junit-4.13.2.jar
get org/hamcrest/hamcrest-core/1.3/hamcrest-core-1.3.jar
# Android 15 itself, as Robolectric uses it.
get org/robolectric/android-all/15-robolectric-12650502/android-all-15-robolectric-12650502.jar

sdk="$(cd "$(dirname "$(readlink -f "$(command -v flutter)")")/.." && pwd)"
flutter="$(find "$sdk/bin/cache/artifacts/engine" -name flutter.jar | head -1)"
[ -n "$flutter" ] || { echo "Run 'flutter precache --android' first." >&2; exit 1; }

# The pretend parts come first, so that they take the place of the real ones.
libraries="$flutter:$(printf '%s:' "$jars"/*.jar)"
find "$here/pretend" -name '*.java' -print0 |
  xargs -0 javac -nowarn -d "$out/pretend" -cp "$libraries"
# The part of the engine that needs no screen.
files=(PeopleModel ImageOpener Models TextReader SafetyReader TextMessages.g SafetyMessages.g ClosedSearch LaterSearch FinishSearchService SearchBehind
  SearchBehindService Reminders FestivalCheckService Messages.g LaterSearchMessages.g ReminderMessages.g BehindMessages.g)
sources=("${files[@]/%/.kt}")
sources=("${sources[@]/#/$engine/}")
java -cp "$(printf '%s:' "$jars"/*.jar)" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler \
  -Xnullability-annotations=@android.annotation:ignore \
  -nowarn -no-stdlib -no-reflect -jvm-target 17 -d "$out/engine" \
  -cp "$out/pretend:$libraries" "${sources[@]}" "$here/PretendPhoneTest.kt" 2>"$out/errors" ||
  { cat "$out/errors" >&2; exit 1; }
java -cp "$out/engine:$out/pretend:$libraries" org.junit.runner.JUnitCore \
  app.shuddhify.engine.PretendPhoneTest | grep -v '^	at '
