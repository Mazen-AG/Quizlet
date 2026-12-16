# Quiz Arena auto-test package

These scripts run every test of the app without human interaction and write
the results to log files. They use `adb` to install and launch the app on an
emulator or phone, then run the integration tests on it.

| File | Use it from |
|---|---|
| `run_all_tests.sh` | a Linux or macOS shell |
| `run_all_tests.ps1` | Windows PowerShell |
| `run_all_tests.cmd` | the Windows command prompt (calls the PowerShell script) |

## What the script does

1. `flutter pub get` and `flutter analyze`.
2. Unit and widget tests in `test/` on the computer. The trivia API is
   mocked, so these need no internet and no device.
3. Builds the debug APK and installs it with `adb install -r -g`
   (`-g` grants the notification and microphone permissions).
4. Launches the app with `adb shell monkey` and checks that its process is
   running.
5. Runs the integration tests in `integration_test/` on the device while
   `adb logcat` is saved to a file.

Each step is marked PASS or FAIL, and the script exits with code 0 only if
every step passed.

## Requirements

- Flutter (the version in `pubspec.yaml`, 3.35 or newer) with `flutter/bin`
  on `PATH`.
- Android SDK platform-tools (`adb`) on `PATH`.
- One running emulator or a phone with USB debugging, shown by
  `adb devices`. Steps 3–5 are skipped with `--host-only` / `-HostOnly`.
- `android/app/google-services.json` (already in the project).

## How to run

From the project folder:

```bash
# Linux / macOS
./scripts/run_all_tests.sh                 # first device in `adb devices`
./scripts/run_all_tests.sh -d emulator-5554
./scripts/run_all_tests.sh --host-only     # unit + widget tests only
```

```bat
:: Windows command prompt
scripts\run_all_tests.cmd
scripts\run_all_tests.cmd -Device emulator-5554
scripts\run_all_tests.cmd -HostOnly
```

```powershell
# Windows PowerShell
powershell -ExecutionPolicy Bypass -File scripts\run_all_tests.ps1
```

## Logs

Every run writes a new folder `test_logs/<yyyyMMdd_HHmmss>/`:

| Log | Contents |
|---|---|
| `summary.log` | PASS/FAIL for each step and the test counts |
| `01_pub_get.log` | `flutter pub get` |
| `02_analyze.log` | `flutter analyze` |
| `03_unit_widget_tests.log` | every unit and widget test with its result |
| `04_build_apk.log` | APK build |
| `05_adb_install.log` | `adb install` output |
| `06_app_launch.log` | launch check |
| `07_integration_tests.log` | integration tests on the device |
| `08_device_logcat.log` | device log captured during the integration tests |

`test_logs/` is in `.gitignore`.

## Test cases

The full list of test cases is in [`docs/test_cases.md`](../docs/test_cases.md).
The interceptor tests wait about five seconds between requests, because the
retry interceptor respects the Open Trivia Database rate limit, so the unit
tests take about two minutes in total.
