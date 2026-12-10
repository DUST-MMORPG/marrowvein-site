<#  build-og-image.ps1 -- rebuild assets/og-image.jpg (the 1200x630 social card, og:image / twitter:image).
    Windows PowerShell 5.1, ASCII only. Needs Microsoft Edge or Google Chrome (headless) and System.Drawing (both ship with
    a normal Windows install); nothing else is installed or downloaded.

    How it works: tools/og-image.html is rendered by headless Edge/Chrome at exactly 1200x630 with a throwaway browser
    profile. The page pulls in the live site files (assets/style.css with the embedded Marrowvein Rune / Book fonts,
    assets/logo/marrowvein-wordmark.svg, assets/treeline.svg), so the card is made only from our own original assets.
    The PNG screenshot is then saved as a JPEG (quality 90) with System.Drawing.

    Usage:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-og-image.ps1 [-Out <file.jpg>] [-Work <folder>] [-Quality 90] [-Browser <exe>]
    Default output: assets\og-image.jpg (overwritten). Default work folder: a new folder under %TEMP% (removed when done).
    Exit codes: 0 ok, 2 no browser found, 3 browser produced no screenshot, 4 wrong image size.                          #>
param(
  [string]$Out, [string]$Work, [int]$Quality = 90, [string]$Browser
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$repo = Split-Path -Parent $here
$page = Join-Path $here 'og-image.html'
if (-not $Out) { $Out = Join-Path $repo 'assets\og-image.jpg' }
if (-not (Test-Path -LiteralPath $page)) { Write-Output ('missing template: ' + $page); exit 3 }

if (-not $Browser) {
  $cands = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'),
    (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe')
  )
  foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { $Browser = $c; break } }
}
if (-not $Browser -or -not (Test-Path -LiteralPath $Browser)) { Write-Output 'no Edge or Chrome found; pass -Browser <exe>'; exit 2 }

$ownWork = $false
if (-not $Work) { $Work = Join-Path ([IO.Path]::GetTempPath()) ('og-build-' + [guid]::NewGuid().ToString('N')); $ownWork = $true }
[void](New-Item -ItemType Directory -Path $Work -Force)
$prof = Join-Path $Work 'profile'
$png = Join-Path $Work ('og-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.png')   # unique name: never reuse an old file

$url = ([System.Uri]$page).AbsoluteUri
$argv = @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', '--window-size=1200,630',
          '--default-background-color=0c0b10ff', '--virtual-time-budget=4000', '--no-first-run', '--no-default-browser-check',
          ('--user-data-dir="' + $prof + '"'), ('--screenshot="' + $png + '"'), ('"' + $url + '"'))
$p = Start-Process -FilePath $Browser -ArgumentList ($argv -join ' ') -WindowStyle Hidden -PassThru
if (-not $p.WaitForExit(90000)) { Write-Output 'browser did not finish in 90 s'; try { $p.Kill() } catch { } }
for ($i = 0; $i -lt 20 -and -not (Test-Path -LiteralPath $png); $i++) { Start-Sleep -Milliseconds 250 }
if (-not (Test-Path -LiteralPath $png)) { Write-Output 'browser produced no screenshot'; exit 3 }

Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap($png)
try {
  if ($bmp.Width -ne 1200 -or $bmp.Height -ne 630) { Write-Output ('wrong size: ' + $bmp.Width + 'x' + $bmp.Height); exit 4 }
  $jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
  $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]$Quality)
  $outDir = Split-Path -Parent $Out
  if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { [void](New-Item -ItemType Directory -Path $outDir -Force) }
  $bmp.Save($Out, $jpegCodec, $ep)
} finally { $bmp.Dispose() }

$len = (Get-Item -LiteralPath $Out).Length
Write-Output ('OK ' + $Out + ' 1200x630 ' + $len + ' bytes (browser: ' + (Split-Path -Leaf $Browser) + ', quality ' + $Quality + ')')
if ($ownWork) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
exit 0
