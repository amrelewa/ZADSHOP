# EX2 Voice — Geely EX2 head unit (IHU629G, Android 9)

**Phase 1: READ-ONLY.** The app connects to `android.car`, shows live values, and never calls `setProperty`; the write code isn't in the app yet. (`CarProps.READ_ONLY = true`.)

## Layout

```
app/src/main/java/com/zad/ex2voice/
  car/CarProps.kt          ← ALL property IDs + areas (edit here)
  car/CarBridge.kt         ← Car / CarPropertyManager via reflection, whitelist, try/catch everywhere
  car/VehicleRepository.kt ← live values: change callbacks + 3 s polling fallback, background thread
  ui/MainActivity.kt       ← tiles + avatar placeholder + Diagnostics panel
tools/make_platform_keystore.sh
```

Why reflection: the public SDK has no `android.car` stub for API 28, and the API was renamed between
Android 9 (`registerListener`) and 10 (`registerCallback`). The app loads the head unit's own
`android.car.jar` through `<uses-library android:name="android.car">` and calls whichever method exists.

Safety: `CarBridge` rejects any ID not in `CarProps.ALLOWED_IDS`. It never lists or reads other
properties' values, so FACTORY_RESET / OTA / UPGRADE / ATE_ / ENGINE_FORBID / ANTITHEFT / MCU_BLE_* are never touched.

## 1. Platform key

Put the AOSP test keys in `keys/` (`platform.pk8`, `platform.x509.pem` from AOSP
`build/target/product/security/`) and run:

```bash
./tools/make_platform_keystore.sh
```

**Check that the car really uses the AOSP platform test key** (a `test-keys` build tag doesn't guarantee it):

```bash
adb shell pm dump android | grep -A2 "signatures"      # or:
adb pull /system/framework/framework-res.apk && apksigner verify --print-certs framework-res.apk
```

The SHA-256 must match the one the script prints. If it doesn't match, `adb install` fails with
`INSTALL_FAILED_SHARED_USER_INCOMPATIBLE`, and `android.uid.system` won't work.

## 2. Build & install

Open the `geely-ex2-voice` folder in Android Studio (it downloads SDK platform 28), or:

```bash
./gradlew assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell am start -n com.zad.ex2voice/.ui.MainActivity
adb logcat -s EX2Car
```

## 3. What to check & send back

Tap **Diagnostics**. For every property it shows:
- the area(s) that were requested and the areas the car reports in its config (+ min/max)
- the raw value per area, or the exact error
- which area actually worked, and whether the live listener registered

Compare the tiles with the car's own screen (battery %, range, outside temp, AC on/off, set temp,
fan, windows, lock). Send a screenshot of the Diagnostics panel. If an area is wrong, change it in `CarProps.kt`.

## Next phases (after you confirm the values)
2. Writes: climate + windows → parked-only door/trunk (gear/parking brake gate), TBOX_* fallback
3. Wi-Fi section · 4. Voice intents (Vosk Arabic / SpeechRecognizer) + Egyptian TTS · 5. Filament/SceneView avatar (GLB path in one constant)
