# Build the arm64-v8a release APK on the 8 GB Windows build machine.
#
# A plain `flutter build apk` runs gen_snapshot inside the Gradle build.
# On this machine that has repeatedly crashed: once in the Kotlin compiler
# JIT, once in a G1 GC thread, and once inside gen_snapshot itself
# (STATUS_HEAP_CORRUPTION). The common factor is Gradle, the Dart front-end
# and gen_snapshot all resident at the same time on 8 GB of RAM.
#
# This script separates the two halves:
#   1. `flutter assemble` builds the kernel, assets and AOT `app.so` on its
#      own, with no Gradle daemon competing for memory.
#   2. Gradle packages the already-built outputs. The Flutter compile task
#      is excluded so gen_snapshot is not started a second time.
#
# The result is the same arm64-only release APK that `flutter build apk
# --release --target-platform android-arm64` would produce. It is signed
# with the debug key for sideloading; replace the signingConfig in
# android/app/build.gradle.kts before distributing it.

param(
    # Optional dart-define values, for example:
    #   -DartDefines "API_BASE_URL=https://staging.api.clubes.app"
    [string[]]$DartDefines = @()
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host 'Stopping Gradle daemons...'
& "$root\android\gradlew.bat" --stop 2>$null | Out-Null

# The Android build tree lives outside the user profile (see the comment
# in android/build.gradle.kts); CLUBES_BUILD_DIR can override it.
$externalBuild = if ($env:CLUBES_BUILD_DIR) { $env:CLUBES_BUILD_DIR } else { 'C:/clubes-build' }
$intermediate = Join-Path $externalBuild 'app/intermediates/flutter/release'
New-Item -ItemType Directory -Force -Path $intermediate | Out-Null

Write-Host 'Building the Flutter AOT bundle (standalone)...'
$assembleArgs = @(
    'assemble',
    '--no-version-check',
    '--depfile', "$intermediate\flutter_build.d",
    '--output', $intermediate,
    '-dTargetFile=lib/main.dart',
    '-dTargetPlatform=android',
    '-dBuildMode=release',
    '-dTreeShakeIcons=true',
    '-dAndroidArchs=android-arm64',
    '-dMinSdkVersion=24'
)

# flutter assemble expects dart-defines as comma-separated base64 strings.
if ($DartDefines.Count -gt 0) {
    $encoded = $DartDefines | ForEach-Object {
        [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($_))
    }
    $assembleArgs += "--DartDefines=$($encoded -join ',')"
}

$assembleArgs += 'android_aot_bundle_release_android-arm64'
& flutter @assembleArgs
if ($LASTEXITCODE -ne 0) {
    throw "flutter assemble failed with exit code $LASTEXITCODE"
}

Write-Host 'Packaging the APK with Gradle...'
Push-Location "$root\android"
try {
    & .\gradlew.bat assembleRelease `
        -Ptarget-platform=android-arm64 `
        -x compileFlutterBuildRelease `
        --no-daemon
    if ($LASTEXITCODE -ne 0) {
        throw "Gradle failed with exit code $LASTEXITCODE"
    }
} finally {
    Pop-Location
}

$apk = Join-Path $externalBuild 'app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $apk)) {
    throw "APK not found at $apk"
}

$size = [math]::Round((Get-Item $apk).Length / 1MB, 1)
Write-Host "APK: $apk ($size MB)"
