# shellcheck shell=bash
# Sourced. A virtual Android phone that belongs to this run alone: own folder, name and port.
# Sets SERIAL. Nothing here touches an emulator or AVD it did not create.
ANDROID_API="${MTP_ANDROID_API:-34}"
SERIAL=""; EMULATOR_PID=""; DEVICE_DIR=""

android_device_stop() {
  if [ -n "$EMULATOR_PID" ]; then
    adb -s "$SERIAL" emu kill > /dev/null 2>&1 || true
    for _ in $(seq 1 20); do kill -0 "$EMULATOR_PID" 2> /dev/null || break; sleep 1; done
    kill -9 "$EMULATOR_PID" 2> /dev/null || true
    EMULATOR_PID=""
  fi
  if [ -n "$DEVICE_DIR" ]; then rm -rf "$DEVICE_DIR"; DEVICE_DIR=""; fi
}

android_device_start() {
  local abi image port tools name gpu booted=""
  PATH="$ANDROID_HOME/platform-tools:$PATH"; export PATH
  tools="$ANDROID_HOME/cmdline-tools/latest/bin"
  case "$(uname -m)" in arm64 | aarch64) abi=arm64-v8a ;; *) abi=x86_64 ;; esac
  image="system-images;android-$ANDROID_API;google_apis;$abi"
  if [ ! -d "$ANDROID_HOME/system-images/android-$ANDROID_API/google_apis/$abi" ] || [ ! -x "$ANDROID_HOME/emulator/emulator" ]; then
    say "installing the emulator and Android $ANDROID_API"
    yes 2> /dev/null | "$tools/sdkmanager" --install emulator platform-tools "$image" > /dev/null || true
    [ -d "$ANDROID_HOME/system-images/android-$ANDROID_API/google_apis/$abi" ] || fail "could not install $image"
  fi
  adb start-server > /dev/null 2>&1

  for port in $(seq 5640 2 5678) none; do
    [ "$port" != none ] || fail "no free emulator port between 5640 and 5678"
    if ! nc -z 127.0.0.1 "$port" 2> /dev/null && ! nc -z 127.0.0.1 $((port + 1)) 2> /dev/null; then break; fi
  done
  name="mtp-$port"; SERIAL="emulator-$port"
  mkdir -p "$PLATFORM_CACHE"
  DEVICE_DIR="$(mktemp -d "$PLATFORM_CACHE/device.XXXXXX")"
  export ANDROID_AVD_HOME="$DEVICE_DIR"
  echo no | "$tools/avdmanager" create avd -n "$name" -k "$image" -d pixel_6 > "$DEVICE_DIR/create.log" 2>&1 \
    || { cat "$DEVICE_DIR/create.log"; fail "could not create the virtual device"; }

  gpu=swiftshader_indirect; [ "$(uname)" != Darwin ] || gpu=auto
  say "starting $name (Android $ANDROID_API, $abi) as $SERIAL"
  "$ANDROID_HOME/emulator/emulator" -avd "$name" -port "$port" -memory 3072 -no-window -no-audio -no-snapshot \
    -no-boot-anim -camera-back none -gpu "$gpu" > "$DEVICE_DIR/emulator.log" 2>&1 &
  EMULATOR_PID=$!
  for _ in $(seq 1 150); do
    kill -0 "$EMULATOR_PID" 2> /dev/null || { tail -20 "$DEVICE_DIR/emulator.log"; fail "the emulator stopped while starting"; }
    booted="$(adb -s "$SERIAL" shell getprop sys.boot_completed 2> /dev/null | tr -d '[:space:]' || true)"
    [ "$booted" != 1 ] || break
    sleep 2
  done
  [ "$booted" = 1 ] || { tail -20 "$DEVICE_DIR/emulator.log"; fail "the emulator did not start within 5 minutes"; }
  for setting in window_animation_scale transition_animation_scale animator_duration_scale; do
    adb -s "$SERIAL" shell settings put global "$setting" 0
  done
  say "$SERIAL is ready"
}
