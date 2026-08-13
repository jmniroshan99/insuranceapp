$manifest = Join-Path $PSScriptRoot '..\android\app\src\main\AndroidManifest.xml'
$manifest = [System.IO.Path]::GetFullPath($manifest)

if (-not (Test-Path $manifest)) {
  exit 0
}

$content = Get-Content -Raw -Path $manifest
if ($content -match 'android.permission.INTERNET') {
  exit 0
}

$replacement = '$1' + "`r`n    " + '<uses-permission android:name="android.permission.INTERNET" />'
$content = [regex]::Replace(
  $content,
  '(<manifest[^>]*>)',
  $replacement,
  1
)

Set-Content -Path $manifest -Value $content -Encoding UTF8
Write-Host 'Android INTERNET permission added.'
