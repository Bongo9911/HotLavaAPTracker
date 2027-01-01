<#
.SYNOPSIS
    Zips up the PopTracker pack for release.

.DESCRIPTION
    Reads package_uid and package_version from manifest.json and writes
    build/<package_uid>_<package_version>.zip containing only the files
    PopTracker needs. Entries use forward slashes so the zip works on every OS
    (Compress-Archive in Windows PowerShell 5.1 can write backslashes).

.EXAMPLE
    .\build_release.ps1
#>
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot

# Files and folders that go into the release, relative to the repo root.
$include = @(
    'manifest.json',
    'LICENSE',
    'README.md',
    'images',
    'items',
    'layouts',
    'locations',
    'maps',
    'scripts'
)

$manifest = Get-Content (Join-Path $root 'manifest.json') -Raw | ConvertFrom-Json
$name = ($manifest.package_uid -replace '[^A-Za-z0-9._-]', '_')
$version = $manifest.package_version

$outDir = Join-Path $root 'build'
New-Item -ItemType Directory -Force $outDir | Out-Null
$zipPath = Join-Path $outDir "${name}_${version}.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
$count = 0
try {
    foreach ($item in $include) {
        $path = Join-Path $root $item
        if (-not (Test-Path $path)) {
            Write-Warning "Skipping missing path: $item"
            continue
        }
        $files = if ((Get-Item $path).PSIsContainer) {
            Get-ChildItem $path -Recurse -File
        } else {
            Get-Item $path
        }
        foreach ($file in $files) {
            $entry = $file.FullName.Substring($root.Length).TrimStart('\', '/') -replace '\\', '/'
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $zip, $file.FullName, $entry, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
            $count++
        }
    }
} finally {
    $zip.Dispose()
}

Write-Host "Packed $count files into $zipPath"
