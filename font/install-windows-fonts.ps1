# Install every .ttf in -Path for the current Windows user (no admin rights needed).
#
# font/install.sh runs this from WSL. It also works on Windows by itself:
#   powershell -ExecutionPolicy Bypass -File install-windows-fonts.ps1 -Path C:\path\to\fonts
#
# This file is ASCII-only on purpose: Windows PowerShell 5.1 reads a .ps1 without a BOM
# in the ANSI code page, so UTF-8 Korean text would be garbled.
#
# Per-user install = copy into %LOCALAPPDATA%\Microsoft\Windows\Fonts and add a value under
# HKCU\...\Fonts. This is how Windows registered Ubuntu Sans Mono for the WSL profile.
# The registry entry keeps the font after sign-out; AddFontResource + WM_FONTCHANGE make it
# usable right away. Programs that are already running (Windows Terminal) need a restart.
param(
    [Parameter(Mandatory = $true)][string]$Path
)
$ErrorActionPreference = 'Stop'

$dest = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }

Add-Type -Namespace DotFile -Name FontApi -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern int AddFontResourceW(string file);
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern bool RemoveFontResourceW(string file);
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeoutW(IntPtr hWnd, uint msg, UIntPtr wParam, IntPtr lParam, uint flags, uint timeout, out UIntPtr result);
'@

$copied = 0
$unchanged = 0
foreach ($font in Get-ChildItem -LiteralPath $Path -Filter '*.ttf') {
    $target = Join-Path $dest $font.Name
    $same = (Test-Path -LiteralPath $target) -and
        ((Get-FileHash -LiteralPath $target).Hash -eq (Get-FileHash -LiteralPath $font.FullName).Hash)
    if ($same) {
        $unchanged++
    } else {
        if (Test-Path -LiteralPath $target) {
            # A loaded font file is locked. Unload it from this session before replacing it.
            [void][DotFile.FontApi]::RemoveFontResourceW($target)
        }
        Copy-Item -LiteralPath $font.FullName -Destination $target -Force
        $copied++
    }
    New-ItemProperty -Path $key -Name "$($font.BaseName) (TrueType)" -Value $target -PropertyType String -Force | Out-Null
    [void][DotFile.FontApi]::AddFontResourceW($target)
}

$HWND_BROADCAST = [IntPtr]0xffff
$WM_FONTCHANGE = 0x001D
$SMTO_ABORTIFHUNG = 0x0002
$result = [UIntPtr]::Zero
[void][DotFile.FontApi]::SendMessageTimeoutW($HWND_BROADCAST, $WM_FONTCHANGE, [UIntPtr]::Zero, [IntPtr]::Zero, $SMTO_ABORTIFHUNG, 1000, [ref]$result)

Write-Output "fonts: $copied copied, $unchanged unchanged -> $dest"
