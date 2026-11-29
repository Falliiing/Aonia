param(
  [string]$BundlePath
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $BundlePath) {
  $BundlePath = Join-Path $projectRoot 'build/windows/x64/runner/Release'
}
$bundle = (Resolve-Path -LiteralPath $BundlePath).Path
foreach ($required in @('aonia.exe', 'flutter_windows.dll', 'data/app.so', 'data/flutter_assets')) {
  if (-not (Test-Path -LiteralPath (Join-Path $bundle $required))) {
    throw "Windows build is missing $required in $bundle"
  }
}

$versionLine = Select-String -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+(?:-[A-Za-z0-9.-]+)?)(?:\+[A-Za-z0-9.-]+)?\s*$' | Select-Object -First 1
if (-not $versionLine) { throw 'Missing app version in pubspec.yaml' }
$version = $versionLine.Matches[0].Groups[1].Value
$outputDirectory = Join-Path $projectRoot 'build/releases'
$archive = Join-Path $outputDirectory "Aonia-$version-Windows-x64.zip"
[IO.Directory]::CreateDirectory($outputDirectory) | Out-Null
if (Test-Path -LiteralPath $archive) { throw "Archive already exists: $archive" }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$temporaryArchive = Join-Path $outputDirectory ([guid]::NewGuid().ToString('N') + '.tmp')
try {
  $zip = [IO.Compression.ZipFile]::Open($temporaryArchive, [IO.Compression.ZipArchiveMode]::Create)
  try {
    $bundlePrefix = $bundle.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $entryNames = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($file in Get-ChildItem -LiteralPath $bundle -Recurse -File) {
      $entryName = $file.FullName.Substring($bundlePrefix.Length).Replace('\', '/')
      [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entryName) | Out-Null
      $entryNames.Add($entryName) | Out-Null
    }
    foreach ($notice in @('LICENSE', 'THIRD_PARTY_NOTICES.md')) {
      if (-not $entryNames.Contains($notice)) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $projectRoot $notice), $notice) | Out-Null
      }
    }
  } finally {
    $zip.Dispose()
  }
  [IO.File]::Move($temporaryArchive, $archive)
  Get-Item -LiteralPath $archive
} finally {
  if (Test-Path -LiteralPath $temporaryArchive) { Remove-Item -LiteralPath $temporaryArchive }
}
