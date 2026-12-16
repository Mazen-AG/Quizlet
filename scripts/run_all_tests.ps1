<#
.SYNOPSIS
  Quiz Arena auto-test script (Windows PowerShell).

.DESCRIPTION
  Runs every test without human interaction and writes the results to log
  files under test_logs\<date_time>\:
    1. flutter pub get and flutter analyze
    2. unit and widget tests on this computer (API mocked, no internet needed)
    3. builds the debug APK and installs it with adb
    4. launches the app with adb and checks that it starts
    5. runs the integration tests on the device while capturing logcat

  From the Windows command prompt:
    powershell -ExecutionPolicy Bypass -File scripts\run_all_tests.ps1
  or simply:
    scripts\run_all_tests.cmd

.PARAMETER Device
  adb serial of the emulator or phone (default: the first device).

.PARAMETER HostOnly
  Run only steps 1-2 (no device needed).
#>
param(
  [string]$Device = $env:ANDROID_SERIAL,
  [switch]$HostOnly
)

$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

$Package = 'com.example.quizlet'
$Apk = Join-Path $Root 'build\app\outputs\flutter-apk\app-debug.apk'
$Defines = '--dart-define=TRIVIA_ENV=dev'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogDir = Join-Path $Root "test_logs\$Stamp"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Summary = Join-Path $LogDir 'summary.log'
$script:Failed = $false
$script:Results = @()

function Write-Log([string]$Message) {
  $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Message
  Write-Host $line
  Add-Content -Path $Summary -Value $line
}

# Runs a command line through cmd.exe, saves its output to the log file and
# records PASS or FAIL.
function Invoke-Step([string]$Name, [string]$LogFile, [string]$CommandLine) {
  Write-Log "START  $Name  (log: $(Split-Path -Leaf $LogFile))"
  cmd /c "$CommandLine > `"$LogFile`" 2>&1"
  $code = $LASTEXITCODE
  if ($code -eq 0) {
    $script:Results += "PASS  $Name"
    Write-Log "PASS   $Name"
  } else {
    $script:Results += "FAIL  $Name (exit $code)"
    $script:Failed = $true
    Write-Log "FAIL   $Name (exit $code) - last lines:"
    Get-Content $LogFile -Tail 15 | ForEach-Object { Write-Log "         $_" }
  }
  return ($code -eq 0)
}

# The final "+passed -failed" line that flutter test prints.
function Write-TestCounts([string]$LogFile) {
  $last = Select-String -Path $LogFile -Pattern '\d{2}:\d{2} \+\d+' |
    Select-Object -Last 1
  if ($last) { Write-Log ("         " + $last.Line.Trim()) }
}

function Assert-Tool([string]$Tool, [string]$Hint) {
  if (-not (Get-Command $Tool -ErrorAction SilentlyContinue)) {
    Write-Log "ERROR  '$Tool' was not found on PATH. $Hint"
    exit 1
  }
}

Write-Log "Quiz Arena auto-test - logs in test_logs\$Stamp"
Assert-Tool 'flutter' 'Install Flutter and add flutter\bin to PATH.'
cmd /c "flutter --version > `"$LogDir\flutter_version.log`" 2>&1"

# 1. Dependencies and static analysis.
if (-not (Invoke-Step 'flutter pub get' "$LogDir\01_pub_get.log" 'flutter pub get')) {
  Write-Log 'Cannot continue without packages.'
  exit 1
}
Invoke-Step 'flutter analyze' "$LogDir\02_analyze.log" 'flutter analyze --no-fatal-infos' | Out-Null

# 2. Unit and widget tests on this computer.
Invoke-Step 'unit and widget tests' "$LogDir\03_unit_widget_tests.log" `
  "flutter test test --reporter expanded $Defines" | Out-Null
Write-TestCounts "$LogDir\03_unit_widget_tests.log"

if (-not $HostOnly) {
  Assert-Tool 'adb' 'Install the Android SDK platform-tools and add them to PATH.'
  adb start-server | Out-Null

  if (-not $Device) {
    $Device = adb devices | Select-Object -Skip 1 |
      Where-Object { $_ -match '^(\S+)\s+device$' } |
      ForEach-Object { $Matches[1] } | Select-Object -First 1
  }

  if (-not $Device) {
    Write-Log 'FAIL   no Android device or emulator found (adb devices).'
    $script:Results += 'FAIL  device tests (no device)'
    $script:Failed = $true
  } else {
    $model = (adb -s $Device shell getprop ro.product.model).Trim()
    $release = (adb -s $Device shell getprop ro.build.version.release).Trim()
    Write-Log "Device ${Device}: $model, Android $release"
    for ($i = 0; $i -lt 60; $i++) {
      if ((adb -s $Device shell getprop sys.boot_completed).Trim() -eq '1') { break }
      Start-Sleep -Seconds 2
    }
    adb -s $Device shell input keyevent 82 | Out-Null  # unlock screen

    # 3. Build and install the app with adb.
    Invoke-Step 'build debug APK' "$LogDir\04_build_apk.log" `
      "flutter build apk --debug $Defines" | Out-Null
    if (Test-Path $Apk) {
      Invoke-Step 'adb install' "$LogDir\05_adb_install.log" `
        "adb -s $Device install -r -g `"$Apk`"" | Out-Null
    }

    # 4. Launch the app and check that its process is running.
    $launchLog = "$LogDir\06_app_launch.log"
    Write-Log 'START  app launches on device'
    adb -s $Device shell am force-stop $Package | Out-Null
    adb -s $Device shell monkey -p $Package -c android.intent.category.LAUNCHER 1 *>> $launchLog
    Start-Sleep -Seconds 8
    $appPid = (adb -s $Device shell pidof $Package | Out-String).Trim()
    Add-Content $launchLog "pid: $appPid"
    if ($appPid) {
      $script:Results += 'PASS  app launches on device'
      Write-Log 'PASS   app launches on device'
    } else {
      $script:Results += 'FAIL  app launches on device'
      $script:Failed = $true
      Write-Log 'FAIL   app launches on device (no process found)'
    }

    # 5. Integration tests, with the device log captured alongside.
    adb -s $Device logcat -c
    $logcat = Start-Process -FilePath 'adb' `
      -ArgumentList "-s $Device logcat -v time" `
      -RedirectStandardOutput "$LogDir\08_device_logcat.log" `
      -NoNewWindow -PassThru
    Invoke-Step 'integration tests' "$LogDir\07_integration_tests.log" `
      "flutter test integration_test -d $Device --reporter expanded $Defines" | Out-Null
    Write-TestCounts "$LogDir\07_integration_tests.log"
    if ($logcat -and -not $logcat.HasExited) { Stop-Process -Id $logcat.Id -Force }
  }
}

Write-Log '---------------- SUMMARY ----------------'
$script:Results | ForEach-Object { Write-Log $_ }
if ($script:Failed) {
  Write-Log 'SOME STEPS FAILED - see the logs above'
  exit 1
}
Write-Log 'ALL STEPS PASSED'
exit 0
