$ErrorActionPreference = 'Stop'

$root = Resolve-Path (Join-Path $PSScriptRoot '..')
$android = Join-Path $root 'android'
if (-not (Test-Path $android)) {
  throw "android folder not found. From the Flutter project root run: flutter create . --platforms=android --org lk.insuredrive"
}

$manifest = Join-Path $android 'app\src\main\AndroidManifest.xml'
if (-not (Test-Path $manifest)) { throw "AndroidManifest.xml not found: $manifest" }
$text = Get-Content $manifest -Raw

if ($text -notmatch 'android.permission.INTERNET') {
  $text = [regex]::Replace($text, '(<manifest[^>]*>)', '$1' + "`r`n    <uses-permission android:name=`"android.permission.INTERNET`" />", 1)
}
if ($text -notmatch 'android.permission.POST_NOTIFICATIONS') {
  $text = [regex]::Replace($text, '(<manifest[^>]*>)', '$1' + "`r`n    <uses-permission android:name=`"android.permission.POST_NOTIFICATIONS`" />", 1)
}
$text = $text -replace 'android:label="vehicle_insurance_manager"', 'android:label="InsureDrive"'
Set-Content $manifest $text -Encoding UTF8

$drawableDir = Join-Path $android 'app\src\main\res\drawable'
if (-not (Test-Path $drawableDir)) { New-Item -ItemType Directory -Path $drawableDir -Force | Out-Null }
$notificationIcon = Join-Path $drawableDir 'ic_stat_insuredrive.xml'
@'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:pathData="M12,22a2.5,2.5 0,0 0,2.45 -2h-4.9A2.5,2.5 0,0 0,12 22zM19,17v-6a7,7 0,0 0,-5.5 -6.84V3.5a1.5,1.5 0,0 0,-3 0v0.66A7,7 0,0 0,5 11v6l-2,2h18z" />
</vector>
'@ | Set-Content $notificationIcon -Encoding UTF8

# Keep the notification icon in release/R8 builds. The plugin references this
# drawable by resource name, so explicit retention avoids release-only icon loss.
$rawDir = Join-Path $android 'app\src\main\res\raw'
if (-not (Test-Path $rawDir)) { New-Item -ItemType Directory -Path $rawDir -Force | Out-Null }
$keepResources = Join-Path $rawDir 'keep.xml'
@'
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_stat_insuredrive" />
'@ | Set-Content $keepResources -Encoding UTF8

$properties = Join-Path $android 'gradle.properties'
if (-not (Test-Path $properties)) { New-Item -ItemType File -Path $properties | Out-Null }
$props = Get-Content $properties -Raw
if ($props -notmatch '(?m)^kotlin\.incremental=false\s*$') {
  Add-Content $properties "`r`nkotlin.incremental=false"
}
if ($props -notmatch '(?m)^org\.gradle\.caching=false\s*$') {
  Add-Content $properties "org.gradle.caching=false"
}

$kts = Join-Path $android 'app\build.gradle.kts'
$groovy = Join-Path $android 'app\build.gradle'
if (Test-Path $kts) {
  $g = Get-Content $kts -Raw
  if ($g -notmatch 'isCoreLibraryDesugaringEnabled\s*=\s*true') {
    $g = $g -replace 'compileOptions\s*\{', "compileOptions {`r`n        isCoreLibraryDesugaringEnabled = true"
  }
  if ($g -notmatch 'coreLibraryDesugaring\("com\.android\.tools:desugar_jdk_libs:2\.1\.4"\)') {
    if ($g -match '(?s)dependencies\s*\{') {
      $g = $g -replace 'dependencies\s*\{', "dependencies {`r`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")"
    } else {
      $g += "`r`n`r`ndependencies {`r`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")`r`n}`r`n"
    }
  }
  Set-Content $kts $g -Encoding UTF8
  Write-Host "Configured $kts"
} elseif (Test-Path $groovy) {
  $g = Get-Content $groovy -Raw
  if ($g -notmatch 'coreLibraryDesugaringEnabled\s+true') {
    $g = $g -replace 'compileOptions\s*\{', "compileOptions {`r`n        coreLibraryDesugaringEnabled true"
  }
  if ($g -notmatch "coreLibraryDesugaring 'com\.android\.tools:desugar_jdk_libs:2\.1\.4'") {
    if ($g -match '(?s)dependencies\s*\{') {
      $g = $g -replace 'dependencies\s*\{', "dependencies {`r`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"
    } else {
      $g += "`r`n`r`ndependencies {`r`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`r`n}`r`n"
    }
  }
  Set-Content $groovy $g -Encoding UTF8
  Write-Host "Configured $groovy"
} else {
  throw 'android/app/build.gradle.kts or build.gradle not found.'
}

Write-Host ''
Write-Host 'InsureDrive Android notification configuration complete.' -ForegroundColor Green
Write-Host 'Next: flutterfire configure'
Write-Host 'Then: flutter clean && flutter pub get && flutter analyze && flutter test && flutter build apk --release'
